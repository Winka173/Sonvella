"""Runs the timeline and media transport tests in the project itself.

py tools/project/test_timeline.py [--flutter PATH]
"""
import argparse
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
TESTS = ["test/rituals_test.dart", "test/media_transport_test.dart"]

def run(flutter):
    return subprocess.run([flutter, "test", "--reporter", "expanded", *TESTS], cwd=ROOT).returncode

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--flutter", default="flutter")
    raise SystemExit(run(parser.parse_args().flutter))
