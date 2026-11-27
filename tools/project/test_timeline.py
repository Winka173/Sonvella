"""Test the app session and media controls without linking the native mixer."""
from pathlib import Path
import shutil
import subprocess
import tempfile
import argparse

ROOT = Path(__file__).resolve().parents[2]

def test(flutter):
    with tempfile.TemporaryDirectory(prefix="sonvella-timeline-") as tmp:
        target=Path(tmp)
        (target/"pubspec.yaml").write_text(
            "name: sonvella\nenvironment:\n  sdk: '>=3.14.0 <4.0.0'\n"
            "dependencies:\n  flutter:\n    sdk: flutter\n  audio_service: 0.18.19\n"
            "  shared_preferences: ^2.5.6\ndev_dependencies:\n  flutter_test:\n    sdk: flutter\n",
            encoding="utf-8")
        for relative in ("lib/rituals/timeline.dart", "lib/mix_code.dart", "lib/rain_edition.dart",
                         "lib/audio_transport.dart", "lib/media_transport.dart", "lib/session.dart",
                         "lib/strings.dart", "test/rituals_test.dart", "test/mix_code_test.dart",
                         "test/media_transport_test.dart"):
            path=target/relative
            path.parent.mkdir(parents=True,exist_ok=True)
            shutil.copyfile(ROOT/relative,path)
        return subprocess.run([flutter,"test","--reporter","expanded"],cwd=target).returncode

if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--flutter",default="flutter")
    raise SystemExit(test(parser.parse_args().flutter))
