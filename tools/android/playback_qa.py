"""Exercise the Flutter app and Android media session on a local emulator."""
import argparse
import json
import re
import subprocess
import time
from pathlib import Path
from xml.etree import ElementTree

ROOT = Path(__file__).resolve().parents[2]
PACKAGE = "studio.sonvella.sonvella"


def test(args):
    if not re.fullmatch(r"emulator-\d+", args.serial):
        raise ValueError("Use an isolated emulator for this offline and lock-screen probe")

    def adb(*command):
        process = subprocess.run([args.adb, "-s", args.serial, *command], check=True,
                                 capture_output=True, text=True, encoding="utf-8", timeout=90)
        return process.stdout.strip()

    def eventually(poll, label, timeout=55):
        deadline = time.monotonic() + timeout
        while time.monotonic() < deadline:
            if result := poll():
                return result
            time.sleep(0.75)
        raise TimeoutError(label)

    def element(*labels):
        path = "/sdcard/sonvella-audio-qa.xml"
        try:
            output = adb("shell", "uiautomator", "dump", path)
            if "dumped to" not in output:
                return None
            root = ElementTree.fromstring(adb("shell", "cat", path))
        except (subprocess.CalledProcessError, ElementTree.ParseError):
            return None
        for node in root.iter("node"):
            if set(labels).intersection([node.get("text"), *node.get("content-desc", "").splitlines()]):
                x1, y1, x2, y2 = map(int, re.findall(r"\d+", node.get("bounds", "")))
                return str((x1 + x2) // 2), str((y1 + y2) // 2)
        return None

    def tap(*labels):
        x, y = eventually(lambda: element(*labels), f"Missing Android control {labels}")
        adb("shell", "input", "tap", x, y)

    def media_state(expected):
        dump = adb("shell", "dumpsys", "media_session")
        match = re.search(rf"package={re.escape(PACKAGE)}\s.*?state=PlaybackState\s*\{{state=(?:[A-Z_]+\()?(\d+)",
                          dump, re.S)
        return dump if match and int(match.group(1)) == expected else None

    def capture(name):
        dump = adb("shell", "dumpsys", "media.audio_flinger")
        data = ROOT / "build/qa" / name
        data.parent.mkdir(parents=True, exist_ok=True)
        data.write_text(dump + "\n", encoding="utf-8")
        return dump

    def active_track(dump, pid):
        for line in dump.splitlines():
            fields = line.split()
            if "yes" not in fields:
                continue
            client = fields.index("yes") + 1
            if len(fields) <= client + 22 or fields[client] != f"{pid}/":
                continue
            return {"sampleRate": int(fields[client + 8]),
                    "serverFrames": int(fields[client + 18], 16),
                    "underruns": int(fields[client + 22])}
        return None

    def screenshot(name):
        image = ROOT / "docs/evidence/screenshots" / name
        image.parent.mkdir(parents=True, exist_ok=True)
        with image.open("wb") as stream:
            subprocess.run([args.adb, "-s", args.serial, "exec-out", "screencap", "-p"],
                           stdout=stream, check=True, timeout=25)

    assert adb("shell", "getprop", "ro.kernel.qemu") == "1"
    assert adb("shell", "getprop", "sys.boot_completed") == "1"
    adb("install", "-r", str(args.apk.resolve()))
    adb("shell", "am", "force-stop", PACKAGE)
    airplane = adb("shell", "settings", "get", "global", "airplane_mode_on")
    wifi = adb("shell", "settings", "get", "global", "wifi_on")
    report = {"serial": args.serial, "api": adb("shell", "getprop", "ro.build.version.sdk"), "checks": []}
    try:
        adb("shell", "cmd", "connectivity", "airplane-mode", "enable")
        adb("shell", "svc", "wifi", "disable")
        assert adb("shell", "settings", "get", "global", "airplane_mode_on") == "1"
        assert adb("shell", "settings", "get", "global", "wifi_on") == "0"
        adb("shell", "input", "keyevent", "KEYCODE_WAKEUP")
        adb("shell", "wm", "dismiss-keyguard")
        adb("shell", "am", "start", "-W", "-n", f"{PACKAGE}/.MainActivity")
        tap("Studio")
        tap("Window")
        eventually(lambda: element("Rain against a windowpane · alxl"), "Window edition was not selected")
        screenshot("android-rain-studio.png")
        tap("Listen now", "Resume")
        start = eventually(lambda: media_state(3), "Android did not report playing media", 90)
        pid = adb("shell", "pidof", PACKAGE)
        playing = eventually(lambda: active_track(capture("android-audio-playing.txt"), pid),
                             "No active AudioFlinger track for Sonvella")
        report["checks"].append("Selected window rain and rendered through AudioFlinger in airplane mode")
        report["trackPlaying"] = playing

        adb("shell", "input", "keyevent", "KEYCODE_SLEEP")
        time.sleep(2)
        assert media_state(3), "Playback stopped when the screen turned off"
        screen_off = active_track(capture("android-audio-screen-off.txt"), pid)
        assert screen_off and screen_off["serverFrames"] > playing["serverFrames"]
        report["trackScreenOff"] = screen_off
        report["checks"].append("Sonvella's AudioFlinger output advanced after screen-off")

        adb("shell", "cmd", "media_session", "dispatch", "pause")
        eventually(lambda: media_state(2), "Android media pause did not reach Flutter")
        assert active_track(capture("android-audio-paused.txt"), pid) is None
        report["checks"].append("Android system media pause released Sonvella's output track")

        adb("shell", "input", "keyevent", "KEYCODE_WAKEUP")
        adb("shell", "wm", "dismiss-keyguard")
        adb("shell", "cmd", "media_session", "dispatch", "play")
        eventually(lambda: media_state(3), "Android media play did not resume Flutter")
        report["checks"].append("System media play resumed the session after waking")
        if args.sleep_timer:
            tap("Sleep timer")
            tap("Minutes", "30")
            adb("shell", "input", "keyevent", "KEYCODE_MOVE_END", "KEYCODE_DEL", "KEYCODE_DEL")
            adb("shell", "input", "text", "1")
            eventually(lambda: element("1"), "Timer requires the one-minute value")
            ime = adb("shell", "dumpsys", "input_method")
            if re.search(r"\bm(?:InputShown|ShowRequested)=true\b", ime):
                adb("shell", "input", "keyevent", "KEYCODE_BACK")
            x, y = eventually(lambda: element("Set timer"), "Sleep timer button is unavailable")
            screenshot("android-sleep-timer.png")
            start_timer = time.monotonic()
            adb("shell", "input", "tap", x, y)
            eventually(lambda: element("Studio"), "Timer dialog remained open", 12)
            adb("shell", "input", "keyevent", "KEYCODE_SLEEP")
            eventually(lambda: media_state(2), "Sleep timer did not pause Android audio", 80)
            elapsed = round(time.monotonic() - start_timer, 2)
            assert 58 <= elapsed <= 72, f"One-minute timer paused after {elapsed} seconds"
            assert active_track(capture("android-audio-sleep-expired.txt"), pid) is None
            report["sleepTimerSeconds"] = elapsed
            report["checks"].append("One-minute sleep timer released the audio track with the screen off")
            adb("shell", "input", "keyevent", "KEYCODE_WAKEUP")
            adb("shell", "wm", "dismiss-keyguard")
        else:
            adb("shell", "cmd", "media_session", "dispatch", "pause")
            eventually(lambda: media_state(2), "Final media pause did not settle")
        report["initialPlaybackState"] = next(line.strip() for line in start.splitlines()
                                               if re.search(r"state=PlaybackState.*state=(?:PLAYING\()?3\b", line))
    finally:
        if airplane != "1":
            adb("shell", "cmd", "connectivity", "airplane-mode", "disable")
        if wifi == "1":
            adb("shell", "svc", "wifi", "enable")
        args.report.parent.mkdir(parents=True, exist_ok=True)
        args.report.write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
    print(json.dumps(report))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--adb", default="adb")
    parser.add_argument("--serial", required=True)
    parser.add_argument("--apk", type=Path, default=ROOT / "build/app/outputs/flutter-apk/app-debug.apk")
    parser.add_argument("--report", type=Path, default=ROOT / "docs/evidence/android-playback.json")
    parser.add_argument("--sleep-timer", action="store_true")
    test(parser.parse_args())
