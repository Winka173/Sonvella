# /// script
# requires-python = ">=3.12"
# dependencies = ["ziglang==0.14.1"]
# ///
"""Run an isolated native miniaudio feasibility test on Windows."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import platform
import subprocess
import sys
from urllib.request import urlopen


ROOT = Path(__file__).resolve().parents[2]
VERSION = "0.11.26"
HEADER_HASH = "6b376c7fbb1352ba1e0e432ab66069b335ea9405e45cb6c30b97ef0f3c9c3e0e"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", action="store_true", help="Also play a quiet 2.2-second native device test")
    parser.add_argument("--report", type=Path, help="Optional path to save the JSON result")
    args = parser.parse_args()
    if platform.system() != "Windows":
        sys.exit("This probe uses Windows high-resolution timers and a desktop playback endpoint")
    cache = Path(os.environ["LOCALAPPDATA"]) / "Sonvella/audio-probe" / VERSION
    cache.mkdir(parents=True, exist_ok=True)
    header = cache / "miniaudio.h"
    if not header.exists():
        url = f"https://raw.githubusercontent.com/mackron/miniaudio/{VERSION}/miniaudio.h"
        with urlopen(url, timeout=90) as response:
            header.write_bytes(response.read())
    if hashlib.sha256(header.read_bytes()).hexdigest() != HEADER_HASH:
        sys.exit("miniaudio.h digest differs from the reviewed release")
    source = Path(__file__).with_suffix(".c").resolve()
    exe = cache / f"probe-{hashlib.sha256(source.read_bytes()).hexdigest()[:16]}.exe"
    if not exe.exists():
        subprocess.run([sys.executable, "-m", "ziglang", "cc", "-O2", "-I", str(cache),
                        str(source), "-o", str(exe)], cwd=cache, check=True)
    def run(options):
        body = subprocess.check_output([str(exe), *options], cwd=ROOT, text=True)
        return [json.loads(line) for line in body.splitlines() if line.startswith("{")]
    result = {"os": platform.platform(), "processor": platform.processor(), "miniaudio": VERSION,
              "offline": run([])}
    if args.output:
        try:
            result["device"] = run(["--output"])[0]
        except (subprocess.CalledProcessError, IndexError):
            result["device"] = {"status": "Could not open or advance the native playback endpoint"}
    data = json.dumps(result, indent=2) + "\n"
    if args.report:
        args.report.parent.mkdir(parents=True, exist_ok=True)
        args.report.write_text(data, encoding="utf8")
    print(data)


if __name__ == "__main__":
    main()
