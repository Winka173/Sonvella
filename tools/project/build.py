"""Build Sonvella with the asset checks shared by Web, Android and iOS."""
import argparse
import os
from pathlib import Path
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[2]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("target", choices=("web", "apk", "appbundle", "ios", "macos", "windows"))
    parser.add_argument("--development", action="store_true")
    parser.add_argument("--flutter", default="flutter")
    parser.add_argument("--store-plan", type=Path)
    ios = parser.add_mutually_exclusive_group()
    ios.add_argument("--simulator", action="store_true")
    ios.add_argument("--no-codesign", action="store_true")
    args = parser.parse_args()

    if (args.simulator or args.no_codesign) and (args.target != "ios" or not args.development):
        parser.error("iOS Simulator and unsigned builds require ios --development")
    if args.target in ("ios", "macos") and sys.platform != "darwin":
        parser.error("Apple builds require a macOS host with Xcode")
    if args.store_plan and args.target not in ("appbundle", "ios", "macos"):
        parser.error("Store packs require an Android App Bundle or Apple build")

    if args.target == "windows" and not args.development and not (ROOT / "windows/content/source.txt").is_file():
        parser.error("Windows collections require windows/content/source.txt (docs/CONTENT_DELIVERY_ARCHITECTURE.md)")

    def python(path, *flags):
        subprocess.run([sys.executable, path, *flags], cwd=ROOT, check=True)

    python("tools/audio/validate.py", "--credits")
    python("tools/research/dependency_audit.py", "--check")
    if not args.development:
        python("tools/audio/validate.py", "--release")
        if args.target in {"apk", "appbundle"} and not (ROOT / "android/key.properties").is_file():
            parser.error("Android release signing requires android/key.properties")

    environment = os.environ.copy()
    environment.pop("SONVELLA_STORE_PLAN", None)
    if args.store_plan:
        plan = args.store_plan.resolve()
        flags = ["--verify-development"] if args.development else []
        python("tools/audio/content_release.py", "--verify", str(plan), *flags)
        if args.target == "appbundle":
            environment["SONVELLA_STORE_PLAN"] = str(plan)
        else:
            installed = ROOT / args.target / "StoreHosted/store-catalog.json"
            if not installed.is_file() or installed.read_bytes() != (plan / "apple/base/store-catalog.json").read_bytes():
                parser.error("Configure the Apple project with tools/project/configure_apple_store.rb for this pack plan")

    debug = args.simulator or (args.development and (args.target == "apk" or args.store_plan is not None))
    command = [args.flutter, "build", args.target, "--debug" if debug else "--release"]
    if args.simulator:
        command.append("--simulator")
    if args.no_codesign:
        command.append("--no-codesign")
    if args.target == "web":
        command.append("--no-web-resources-cdn")
    subprocess.run(command, cwd=ROOT, env=environment, check=True)
    if args.target == "web":
        python("tools/research/dependency_audit.py", "--check", "--web-bundle", "build/web")
        python("tools/project/offline.py")


if __name__ == "__main__":
    try:
        main()
    except subprocess.CalledProcessError as error:
        raise SystemExit(error.returncode)
