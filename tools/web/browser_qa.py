"""Real Chromium playback, offline reload and responsive checks. Use uv run --with playwright."""
import argparse
import base64
import json
import re
import threading
from time import perf_counter
from http.server import ThreadingHTTPServer
from pathlib import Path
from playwright.sync_api import expect, sync_playwright
from serve import BuildHandler

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "docs/evidence/screenshots"

class Handler(BuildHandler):
    def log_message(self, *args):
        pass

METER = """
(() => {
  if (typeof AudioNode === 'undefined') return;
  const connect = AudioNode.prototype.connect;
  window.sonvellaMeters = [];
  window.sonvellaPeak = () => Math.max(0, ...window.sonvellaMeters.map(m => {
    const a = new Float32Array(m.fftSize);
    m.getFloatTimeDomainData(a);
    return a.reduce((peak, v) => Math.max(peak, Math.abs(v)), 0);
  }));
  AudioNode.prototype.connect = function(target, ...rest) {
    if (target instanceof AudioDestinationNode && this.context.createAnalyser) {
      const meter = this.context.createAnalyser();
      meter.fftSize = 2048;
      connect.call(this, meter);
      window.sonvellaMeters.push(meter);
    }
    return connect.call(this, target, ...rest);
  };
})();
"""

def enable_semantics(page):
    page.wait_for_selector("flutter-view", state="attached", timeout=60000)
    page.keyboard.press("Tab")
    page.wait_for_timeout(250)
    placeholder = page.locator("flt-semantics-placeholder")
    if placeholder.count():
        placeholder.first.evaluate("(e) => e.click()")
    page.wait_for_selector("flt-semantics", state="attached", timeout=15000)

def run(args):
    OUT.mkdir(parents=True, exist_ok=True)
    httpd=ThreadingHTTPServer(("127.0.0.1",0),Handler)
    threading.Thread(target=httpd.serve_forever,daemon=True).start()
    origin=f"http://127.0.0.1:{httpd.server_port}/"
    evidence={"checks":[],"runtimeErrors":[],"externalRequests":[]}
    try:
        with sync_playwright() as pw:
            browser=pw.chromium.launch(channel="chrome",headless=True)
            context=browser.new_context(viewport={"width":1320,"height":880},device_scale_factor=1,locale="en-US")
            context.add_init_script(METER)
            page=context.new_page()
            page.set_default_timeout(8000)
            page.on("pageerror",lambda err:evidence["runtimeErrors"].append(str(err)))
            page.on("request",lambda r:evidence["externalRequests"].append(r.url) if r.url.startswith(("http:", "https:")) and not r.url.startswith(origin) else None)
            page.goto(origin)
            enable_semantics(page)
            page.screenshot(path=OUT/"desktop-home.png")
            if args.inspect:
                print(page.locator('body').aria_snapshot()[:3500])
                print(evidence)
                return
            home_play=page.get_by_role("button",name="Listen now",exact=True)
            started=perf_counter()
            home_play.first.press("Enter")
            page.wait_for_function("window.sonvellaPeak() > .0001",timeout=60000)
            evidence["audioBackend"] = page.evaluate("window.flutter_soloud_build")
            if evidence["audioBackend"] != "mt":
                raise RuntimeError("The local preview should use SoLoud's AudioWorklet backend")
            evidence["firstAudioMsIncludingHarness"]=round(1000*(perf_counter()-started))
            evidence["firstAudioPeak"]=page.evaluate("window.sonvellaPeak()")
            evidence["checks"].append("User transport produced nonzero Web Audio output")
            page.wait_for_function("navigator.serviceWorker.controller?.scriptURL.endsWith('/sonvella-sw.js')", timeout=120000)
            evidence["cachedResources"]=page.evaluate("caches.keys().then(async keys=>(await (await caches.open(keys.find(k=>k.startsWith('sonvella-starter:')))).keys()).length)")
            context.set_offline(True)
            page.reload(wait_until="load")
            enable_semantics(page)
            page.get_by_role("button",name="Resume",exact=True).or_(page.get_by_role("button",name="Listen now",exact=True)).first.press("Enter")
            page.wait_for_function("window.sonvellaPeak() > .0001",timeout=60000)
            if page.evaluate("window.flutter_soloud_build") != "mt":
                raise RuntimeError("The offline reload should retain the AudioWorklet backend")
            evidence["checks"].append("Offline reload and fresh playback from the starter cache")
            byte_range = page.evaluate("""async () => {
              const response = await fetch('assets/assets/audio/rain_glass.wav',
                {headers: {Range: 'bytes=0-15'}});
              return [response.status, (await response.arrayBuffer()).byteLength];
            }""")
            if byte_range != [206,16]:
                raise RuntimeError(f"Offline byte range failed: {byte_range}")
            evidence["checks"].append("Offline asset range request returned exactly the requested bytes")
            if args.soak_seconds:
                samples=page.evaluate("""seconds => new Promise(resolve => {
                  const peaks = [];
                  const timer = setInterval(() => {
                    peaks.push(window.sonvellaPeak());
                    if (peaks.length === seconds * 2) {
                      clearInterval(timer);
                      resolve(peaks);
                    }
                  }, 500);
                })""", args.soak_seconds)
                evidence["soak"]={"seconds":args.soak_seconds,"samples":len(samples),
                    "minimumPeak":min(samples),"maximumPeak":max(samples),
                    "nearSilentSamples":sum(p < .0001 for p in samples)}
                if evidence["soak"]["nearSilentSamples"]:
                    raise RuntimeError("Offline soak contained sampled silence. Inspect the signal report.")
            try:
                extra_checks(page,evidence)
                if args.rain_editions:
                    check_rain_editions(page, evidence)
            except Exception:
                page.screenshot(path=OUT/"latest-failure.png")
                print(page.locator("body").aria_snapshot()[:2200],flush=True)
                raise
            page.get_by_role("button",name="Home",exact=True).press("Enter")
            if args.sleep_timer:
                check_sleep_timer(page,evidence)
            page.set_viewport_size({"width":390,"height":844})
            page.wait_for_timeout(400)
            page.screenshot(path=OUT/"phone-home.png")
            vi=browser.new_context(viewport={"width":390,"height":844},device_scale_factor=1,locale="vi-VN",reduced_motion="reduce")
            compact=vi.new_page()
            compact.on("pageerror",lambda err:evidence["runtimeErrors"].append(str(err)))
            compact.goto(origin)
            enable_semantics(compact)
            compact.get_by_text("Aria", exact=True).first.wait_for()
            compact.screenshot(path=OUT/"phone-vi.png")
            compact.get_by_role("button", name="Mở trình phát", exact=True).first.press("Enter")
            compact.get_by_text("4:59", exact=True).first.wait_for(timeout=30000)
            evidence["checks"].append("Compact Vietnamese player opens directly from a fresh session")
            if args.rain_editions:
                compact.get_by_role('button', name='Về bản phối của bạn', exact=True).evaluate('(node) => node.click()')
                compact.get_by_role('heading', name='Phòng phối', exact=True).wait_for()
                window = compact.get_by_role('checkbox', name='Mưa cửa sổ', exact=True)
                window.evaluate('(node) => node.click()')
                expect(window).to_be_checked()
                compact.screenshot(path=OUT/'phone-vi-rain-studio.png')
                evidence['checks'].append('Compact Vietnamese Studio exposes the rain recording picker')
            vi.close()
            evidence["checks"].append("Captured 1320x880 and 390x844 layouts in English and a compact Vietnamese layout")
            evidence["browser"]=browser.version
            browser.close()
    finally:
        httpd.shutdown()
        if not args.inspect:
            args.report.write_text(json.dumps(evidence,indent=2)+"\n",encoding="utf-8")
    print(json.dumps(evidence))
    if evidence["runtimeErrors"] or evidence["externalRequests"]:
        raise SystemExit("Unexpected browser errors or external requests. Inspect evidence.")

def extra_checks(page,evidence):
    def press(label, role="button"):
        target = page.get_by_role(role,name=label,exact=True).first
        target.press("Enter")

    press("Open player")
    page.get_by_text("4:59", exact=True).first.wait_for()
    page.wait_for_timeout(300)
    page.screenshot(path=OUT/"desktop-player-aria.png")
    slider = page.get_by_role("slider").first
    slider.press("ArrowRight")
    page.get_by_text(re.compile(r"^[0-4]:[0-5]\d$")).filter(
        has_not_text=re.compile(r"^(0:0\d|4:59)$")
    ).first.wait_for()
    press("Restart track")
    page.get_by_text(re.compile(r"^0:0[0-2]$")).first.wait_for()

    clip = {"x":1140, "y":125, "width":150, "height":120}
    animated = page.screenshot(clip=clip)
    page.wait_for_timeout(850)
    if page.screenshot(clip=clip) == animated:
        raise RuntimeError("Playing the Aria should move its background")
    page.emulate_media(reduced_motion="reduce")
    page.wait_for_timeout(400)
    static = page.screenshot(clip=clip)
    page.wait_for_timeout(850)
    if page.screenshot(clip=clip) != static:
        raise RuntimeError("Reduced motion should freeze the background")
    page.set_viewport_size({"width":390, "height":844})
    page.wait_for_timeout(250)
    page.screenshot(path=OUT/"phone-player-aria.png")
    page.set_viewport_size({"width":1320, "height":880})
    press("Save to favorites")
    press("Return to your mix")
    page.get_by_text("Rainfall",exact=True).first.wait_for()
    press("Home")
    evidence["checks"].append("Track player exposes duration, restart and seek, animates and respects reduced motion, and returns to the scene mixer")

    press("Save to favorites")
    page.get_by_role("button",name="Remove from favorites",exact=True).first.wait_for()
    press("Studio")
    page.get_by_text("Rainfall",exact=True).first.wait_for()
    page.get_by_text("Goldberg Variations · Aria",exact=True).first.wait_for()
    open_air = page.get_by_role("checkbox", name="Open air", exact=True)
    open_air.press("Enter")
    expect(open_air).to_be_checked()
    page.screenshot(path=OUT/"desktop-studio.png")
    press("Mix code")
    field = page.get_by_label("Paste a mix code",exact=True).first
    field.press("Enter")
    page.keyboard.insert_text("SV2.invalid")
    page.wait_for_timeout(300)
    press("Apply mix")
    page.get_by_text("This mix code is invalid or uses unavailable layers.").wait_for()
    field.press("Enter")
    page.keyboard.press("Control+A")
    payload = json.dumps({"world":"rain-observatory","gains":{"rain_glass":.61,"mountain_air":.47,"sidereal_hours":.66}})
    page.keyboard.insert_text("SV1."+base64.urlsafe_b64encode(payload.encode()).decode().rstrip("="))
    press("Apply mix")
    page.get_by_text("61%",exact=True).first.wait_for()
    evidence["checks"].append("Invalid mix code rejected and valid offline import changed mixer levels")
    press("Library")
    page.get_by_text("Favorites",exact=True).first.wait_for()
    page.get_by_role("button",name="Rain Observatory Recorded rain, wind and optional piano",exact=True).first.wait_for()
    aria_entry = page.get_by_role("button", name=re.compile(r"^Goldberg Variations.*Piano by Kimiko Ishizaka$"))
    aria_entry.first.wait_for()
    press("Explore")
    press("Music", "checkbox")
    search = page.get_by_role("textbox",name="Search the collection",exact=True)
    search.press("Enter")
    page.keyboard.insert_text("Ishizaka")
    aria_entry.first.wait_for()
    if page.get_by_role("button", name=re.compile(r"^Rainfall.*Field recording$")).first.is_visible():
        raise RuntimeError("Music filter exposed a field recording")
    evidence["checks"].append("Music discovery filters the catalog and finds a recording by performer")
    press("Rituals")
    press("Start focus")
    press("Log a distraction")
    page.get_by_text("Distractions · 1",exact=True).wait_for()
    page.wait_for_timeout(1100)
    press("End session")
    page.get_by_text("Recent focus sessions",exact=True).wait_for()
    press("Breathe","checkbox")
    press("Begin breathing")
    page.get_by_text("Breathe in",exact=True).first.wait_for()
    press("End session")
    page.get_by_role("button", name="Begin breathing", exact=True).wait_for()
    press("Journey","checkbox")
    press("Begin journey")
    page.get_by_text("The approach",exact=True).first.wait_for()
    page.wait_for_timeout(2300)
    page.screenshot(path=OUT/"desktop-journey.png")
    press("Studio")
    page.get_by_text("82%",exact=True).first.wait_for(timeout=12000)
    press("Rituals")
    press("End journey")
    press("Studio")
    page.get_by_text("61%",exact=True).first.wait_for()
    evidence["checks"].append("Favorites, Studio, focus history, breathing cues and authored journey exercised offline")

def check_sleep_timer(page,evidence):
    page.get_by_role("button",name="Sleep timer",exact=True).first.press("Enter")
    field = page.get_by_role("textbox",name="Minutes",exact=True).first
    field.press("Control+A")
    page.keyboard.insert_text("1")
    begin=perf_counter()
    page.get_by_role("button",name="Set timer",exact=True).press("Enter")
    page.get_by_role("button",name="Resume",exact=True).first.wait_for(timeout=70000)
    elapsed=round(perf_counter()-begin,2)
    page.wait_for_function("window.sonvellaPeak() < .0001",timeout=5000)
    if not 58 <= elapsed <= 65:
        raise RuntimeError(f"One-minute sleep timer stopped after {elapsed} seconds")
    evidence["sleepTimer"]={"requestedSeconds":60,"observedSeconds":elapsed,"signalSilent":True}
    evidence["checks"].append("One-minute offline sleep timer paused actual audio on schedule")


def check_rain_editions(page, evidence):
    def choice(label):
        return page.get_by_role('checkbox', name=label, exact=True)

    def press(label):
        page.get_by_role('button', name=label, exact=True).first.press('Enter')

    press('Reset levels')
    press('Mute · Field wind')
    page.screenshot(path=OUT/'desktop-rain-studio.png')
    choices = ['Terrace', 'Window', 'Roof', 'Close gutter', 'Roof and gutter', 'Outdoor rain']
    transitions = []
    for label in choices:
        page.evaluate("""() => {
          window.variantPeaks = [];
          window.variantTimer = setInterval(() => window.variantPeaks.push(window.sonvellaPeak()), 20);
        }""")
        item = choice(label)
        item.press('Enter')
        expect(item).to_be_checked(timeout=20000)
        page.wait_for_function('window.variantPeaks.length >= 20', timeout=10000)
        peaks = page.evaluate('() => {clearInterval(window.variantTimer); return window.variantPeaks;}')
        measurement = {'edition': label, 'samples': len(peaks), 'minimumPeak': min(peaks), 'maximumPeak': max(peaks)}
        transitions.append(measurement)
        if measurement['minimumPeak'] < .0001 or measurement['maximumPeak'] >= .999:
            raise RuntimeError(f'Unexpected samples during rain-only switch: {measurement}')
    evidence['rainTransitions'] = transitions

    choice('Roof').press('Enter')
    expect(choice('Roof')).to_be_checked(timeout=20000)
    press('Save mix')
    page.get_by_role('textbox', name='Mix name', exact=True).click()
    page.keyboard.type('Roof test')
    press('Save')
    page.get_by_text('Mix saved', exact=True).first.wait_for()
    choice('Roof and gutter').press('Enter')
    expect(choice('Roof and gutter')).to_be_checked(timeout=20000)
    choice('Under shelter').press('Enter')
    expect(choice('Under shelter')).to_be_checked()
    page.wait_for_function("""Object.values(localStorage).some(value => {
      try {
        const data = JSON.parse(value);
        const settings = typeof data === 'string' ? JSON.parse(data) : data;
        return settings?.rain === 'roof_gutter' && settings.sheltered === true;
      } catch {
        return false;
      }
    })""")
    page.reload(wait_until='load')
    enable_semantics(page)
    press('Studio')
    expect(choice('Roof and gutter')).to_be_checked()
    expect(choice('Under shelter')).to_be_checked()
    press('Resume')
    page.wait_for_function('window.sonvellaPeak() > .0001', timeout=30000)
    press('Library')
    page.get_by_role('button', name='Roof test Load mix', exact=True).evaluate('(node) => node.click()')
    expect(choice('Roof')).to_be_checked(timeout=20000)
    expect(choice('Open air')).to_be_checked()

    choice('Under shelter').press('Enter')
    expect(choice('Under shelter')).to_be_checked()
    press('Mix code')
    field = page.get_by_label('Paste a mix code', exact=True).first
    field.press('Enter')
    payload = json.dumps({'world':'rain-observatory','gains':{'rain_glass':.7,'mountain_air':0,'sidereal_hours':0},
                          'rain':'rain_window','sheltered':False})
    page.keyboard.insert_text('SV1.'+base64.urlsafe_b64encode(payload.encode()).decode().rstrip('='))
    press('Apply mix')
    expect(choice('Window')).to_be_checked(timeout=20000)
    expect(choice('Open air')).to_be_checked()
    evidence['checks'].append('Six rain recordings switched offline with monitored rain output; reload, saved mix and share code restored the selected edition')

if __name__=="__main__":
    parser=argparse.ArgumentParser()
    parser.add_argument("--inspect",action="store_true")
    parser.add_argument("--soak-seconds",type=int,default=0)
    parser.add_argument("--sleep-timer",action="store_true")
    parser.add_argument("--rain-editions",action="store_true")
    parser.add_argument("--report",type=Path,default=ROOT/"docs/evidence/browser.json")
    run(parser.parse_args())
