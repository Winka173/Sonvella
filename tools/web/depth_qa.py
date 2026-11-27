"""Capture stereo PCM from the final browser audio node for listening QA."""
import argparse
from array import array
import base64
from contextlib import closing
import json
import wave

from playwright.sync_api import sync_playwright

from browser_qa import METER, ROOT, enable_semantics

OUTPUT = ROOT / "build/qa/depth-captures"
CAPTURE = r"""
(() => {
  const connect = AudioNode.prototype.connect;
  let output;
  let destination;
  let installed;
  AudioNode.prototype.connect = function(target, ...ports) {
    if (target instanceof AudioDestinationNode && !output) {
      output = this;
      destination = target;
    }
    return connect.call(this, target, ...ports);
  };

  window.captureStereo = async (seconds) => {
    const context = output.context;
    if (!installed) {
      const workletSource = [
        "class OutputCapture extends AudioWorkletProcessor {",
        "  constructor(options) {",
        "    super();",
        "    this.frames = options.processorOptions.frames;",
        "    this.position = 0;",
        "    this.samples = new Float32Array(this.frames * 2);",
        "  }",
        "  process(inputs) {",
        "    const input = inputs[0];",
        "    if (input.length !== 2) { this.port.postMessage({invalid: input.length}); return false; }",
        "    const length = Math.min(input[0].length, this.frames - this.position);",
        "    for (let i = 0; i < length; i++) {",
        "      this.samples[2 * (this.position + i)] = input[0][i];",
        "      this.samples[2 * (this.position + i) + 1] = input[1][i];",
        "    }",
        "    this.position += length;",
        "    if (this.position < this.frames) return true;",
        "    this.port.postMessage({samples: this.samples.buffer}, [this.samples.buffer]);",
        "    return false;",
        "  }",
        "}",
        "registerProcessor('output-capture', OutputCapture);"
      ].join('\n');
      const url = URL.createObjectURL(new Blob([workletSource], {type: 'text/javascript'}));
      try { await context.audioWorklet.addModule(url); }
      finally { URL.revokeObjectURL(url); }
      installed = true;
    }
    const tap = new AudioWorkletNode(context, 'output-capture', {
      channelCount: 2,
      channelCountMode: 'explicit',
      processorOptions: {frames: Math.round(seconds * context.sampleRate)}
    });
    let timeout;
    try {
      const captured = new Promise((resolve, reject) => {
        timeout = setTimeout(() => reject(new Error('Capture timed out')), 1000 * (seconds + 7));
        tap.port.onmessage = ({data}) => {
          if (data.samples) resolve(data.samples);
          else reject(new Error('Expected stereo input, found ' + data.invalid));
        };
      });
      connect.call(output, tap);
      connect.call(tap, destination);  // The worklet output remains silent.
      const bytes = new Uint8Array(await captured);
      let binary = '';
      for (let i = 0; i < bytes.length; i += 8192) {
        binary += String.fromCharCode(...bytes.subarray(i, i + 8192));
      }
      return {rate: context.sampleRate, payload: btoa(binary)};
    } finally {
      clearTimeout(timeout);
      output.disconnect(tap);
      tap.disconnect();
    }
  };
})();
"""


def capture(browser, url, mode, seconds):
    with closing(browser.new_context(viewport={"width": 1320, "height": 880}, locale="en-US")) as context:
        context.add_init_script(METER)
        context.add_init_script(CAPTURE)
        page = context.new_page()
        errors = []
        page.on("pageerror", lambda error: errors.append(str(error)))
        page.on("console", lambda message: errors.append(message.text)
                if message.text.startswith("Sonvella audio transport failed:") else None)
        page.goto(url)
        enable_semantics(page)
        if mode != "Aria":
            page.get_by_role("button", name="Studio", exact=True).press("Enter")
            perspective = page.get_by_role("checkbox", name=mode, exact=True)
            perspective.press("Enter")
        page.get_by_role("button", name="Listen now", exact=True).first.press("Enter")
        try:
            page.wait_for_function("window.sonvellaPeak() > .001", timeout=20000)
        except Exception:
            print(json.dumps(errors), flush=True)
            raise
        page.wait_for_timeout(500)
        data = page.evaluate("seconds => window.captureStereo(seconds)", seconds)
        backend = page.evaluate("window.flutter_soloud_build")
        switching = None
        if mode == "Under shelter":
            page.evaluate("() => { window.switchCapture = window.captureStereo(3); }")
            page.wait_for_timeout(300)
            page.get_by_role("checkbox", name="Open air", exact=True).press("Enter")
            switched = page.evaluate("() => window.switchCapture")
            chunk = array("f")
            chunk.frombytes(base64.b64decode(switched["payload"]))
            sample_count = switched["rate"] * 2 // 50
            peaks = [
                max(map(abs, chunk[i:i + sample_count]))
                for i in range(0, len(chunk), sample_count)
            ]
            if min(peaks) < .001 or max(peaks) >= .999:
                raise ValueError("Perspective change produced a silent or clipped 20 ms window")
            switching = {"windowMs": 20, "windows": len(peaks), "minimumPeak": min(peaks), "maximumPeak": max(peaks)}
        if errors:
            raise RuntimeError(errors)
    raw = array("f")
    raw.frombytes(base64.b64decode(data["payload"]))
    if len(raw) != seconds * data["rate"] * 2:
        raise ValueError("Unexpected recorded frame count")
    peak = max(map(abs, raw))
    if not .001 < peak < 1:
        raise ValueError(f"Unexpected output peak for {mode}: {peak}")
    pcm = array("h", (round(value * 32767) for value in raw))
    filename = OUTPUT / {"Open air": "open.wav", "Under shelter": "sheltered.wav", "Aria": "aria.wav"}[mode]
    with wave.open(str(filename), "wb") as stream:
        stream.setnchannels(2)
        stream.setsampwidth(2)
        stream.setframerate(data["rate"])
        stream.writeframes(pcm.tobytes())
    return {"mode": mode, "file": filename.relative_to(ROOT).as_posix(), "seconds": seconds,
            "audioBackend": backend, "peak": peak, "liveSwitch": switching}


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--url", default="http://127.0.0.1:8786/")
    parser.add_argument("--seconds", type=int, default=16, choices=range(5, 31))
    parser.add_argument("--music", action="store_true", help="Capture the solo piano player")
    args = parser.parse_args()
    OUTPUT.mkdir(parents=True, exist_ok=True)
    with sync_playwright() as pw:
        browser = pw.chromium.launch(channel="chrome", headless=True)
        modes = ("Aria",) if args.music else ("Open air", "Under shelter")
        result = [capture(browser, args.url, mode, args.seconds) for mode in modes]
        browser.close()
    report = "music-capture.json" if args.music else "captures.json"
    (OUTPUT / report).write_text(json.dumps(result, indent=2) + "\n", encoding="utf-8")
    print(json.dumps(result))
