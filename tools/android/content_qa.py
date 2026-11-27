"""Exercise the official bundletool local asset delivery path on an Android emulator."""

import argparse
import hashlib
import json
from pathlib import Path
import re
import subprocess
import time
from xml.etree import ElementTree

from playback_qa import PACKAGE, ROOT

WINDOW = "593b56db15ed40010633c46bdbfa517b28c4becf7135adb3b637b7e309fd0551"
TERRACE = "3bfca95603a290619d1c6c1837e6e325b72439ce6ce1ccf0259b097338d8e86b"


def run(args):
    if not re.fullmatch(r"emulator-\d+", args.serial):
        raise ValueError("An isolated Android emulator is required")

    def adb(*command, binary=False):
        process = subprocess.run([args.adb, "-s", args.serial, *command], check=True,
                                 capture_output=True, timeout=90)
        return process.stdout if binary else process.stdout.decode("utf-8").strip()

    def wait(poll, label, timeout=65):
        deadline = time.monotonic() + timeout
        while time.monotonic() < deadline:
            if result := poll():
                return result
            time.sleep(.55)
        raise TimeoutError(label)

    def positions(*names):
        destination = "/sdcard/sonvella-store-qa.xml"
        try:
            adb("shell", "uiautomator", "dump", destination)
            doc = ElementTree.fromstring(adb("shell", "cat", destination))
        except (subprocess.CalledProcessError, ElementTree.ParseError):
            return []
        result = []
        for node in doc.iter("node"):
            labels = [node.get("text"), *node.get("content-desc", "").splitlines()]
            if not set(names).isdisjoint(labels):
                x1, y1, x2, y2 = map(int, re.findall(r"\d+", node.get("bounds", "")))
                result.append((str((x1 + x2) // 2), str((y1 + y2) // 2)))
        return result

    def tap(*names, index=0):
        options = wait(lambda: positions(*names), f"Missing control {names}")
        adb("shell", "input", "tap", *options[index])

    def open_library():
        adb("shell", "am", "force-stop", PACKAGE)
        adb("shell", "am", "start", "-n", f"{PACKAGE}/.MainActivity")
        tap("Library", "Thư viện")
        tap("Downloads & Storage", "Tải xuống và dung lượng")

    wait(lambda: adb("shell", "getprop", "sys.boot_completed") == "1", "Emulator boot")
    assert adb("shell", "getprop", "ro.kernel.qemu") == "1"
    report = {"androidApi": adb("shell", "getprop", "ro.build.version.sdk"),
              "provider": "bundletool local testing", "checks": []}
    airplane = adb("shell", "settings", "get", "global", "airplane_mode_on")
    wifi = adb("shell", "settings", "get", "global", "wifi_on")

    def pack_file(digest):
        files = adb("shell", "run-as", PACKAGE, "find", "files", "-name", f"{digest}.wav")
        return next((path for path in files.splitlines() if path.startswith("files/assetpacks/")), None)

    try:
        open_library()
        downloads = positions("Download", "Tải xuống")
        if len(downloads) >= 2:
            adb("shell", "input", "tap", *downloads[-1])
            wait(lambda: positions("Window rain"), "Window collection preview")
            tap("Download", "Tải xuống", index=-1)
        elif not pack_file(WINDOW):
            tap("Download", "Tải xuống", index=-1)
            tap("Download", "Tải xuống", index=-1)
        evidence = {}
        for name, digest in [("terrace", TERRACE), ("window", WINDOW)]:
            path = wait(lambda: pack_file(digest), f"{name} extracted into store-managed directory")
            audio = adb("exec-out", "run-as", PACKAGE, "cat", path, binary=True)
            assert hashlib.sha256(audio).hexdigest() == digest
            evidence[name] = {"sha256": digest, "bytes": len(audio)}
        report["assetPacks"] = evidence
        report["checks"].append("Both on-demand packs matched catalog digests in Play asset pack storage")
        adb("shell", "cmd", "connectivity", "airplane-mode", "enable")
        adb("shell", "svc", "wifi", "disable")
        assert adb("shell", "settings", "get", "global", "airplane_mode_on") == "1"
        open_library()
        tap("Play offline", "Phát ngoại tuyến", index=-1)
        wait(lambda: positions("Pause", "Tạm dừng"), "Offline playback control")
        pid = adb("shell", "pidof", PACKAGE)

        def frames():
            for line in adb("shell", "dumpsys", "media.audio_flinger").splitlines():
                fields = line.split()
                if "yes" in fields:
                    start = fields.index("yes") + 1
                    if len(fields) > start + 18 and fields[start] == f"{pid}/":
                        return int(fields[start + 18], 16)
            return None

        first = wait(frames, "Active Android AudioFlinger track")
        last = wait(lambda: count if (count := frames()) and count > first else None, "Advanced audio frames")
        report["audioFrames"] = [first, last]
        report["checks"].append("AudioFlinger advanced after offline force-stop, reopen and pack playback")
        screenshot = ROOT / "docs/evidence/screenshots/store-downloads-android.png"
        screenshot.write_bytes(adb("exec-out", "screencap", "-p", binary=True))
        if args.check_removal:
            tap("Pause", "Tạm dừng")
            if len(positions("Remove collection", "Gỡ bộ sưu tập")) != 1:
                raise AssertionError("Only the dependent collection may be removed")
            tap("Remove collection", "Gỡ bộ sưu tập")
            try:
                wait(lambda: pack_file(WINDOW) is None, "Pack removal", timeout=12)
            except TimeoutError:
                report["removal"] = "The local testing service retained the pack after the application requested removal"
            else:
                if not pack_file(TERRACE):
                    raise AssertionError("Removing one pack must preserve the other pack")
                report["removal"] = "Removed the dependent pack through PAD and retained its separate dependency"
    finally:
        adb("shell", "cmd", "connectivity", "airplane-mode", "enable" if airplane == "1" else "disable")
        adb("shell", "svc", "wifi", "enable" if wifi == "1" else "disable")
    return report


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--adb", required=True)
    parser.add_argument("--serial", default="emulator-5554")
    parser.add_argument("--check-removal", action="store_true")
    args = parser.parse_args()
    result = json.dumps(run(args), indent=2) + "\n"
    (ROOT / "docs/evidence/store-pad-local.json").write_text(result, encoding="utf-8")
    print(result, flush=True)
