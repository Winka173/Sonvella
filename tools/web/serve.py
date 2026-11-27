"""Serve the offline build with SoLoud's AudioWorklet backend enabled."""
import argparse
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


class BuildHandler(SimpleHTTPRequestHandler):
    def __init__(self, *args, directory=ROOT / "build/web"):
        super().__init__(*args, directory=str(directory))

    def end_headers(self):
        self.send_header("Cross-Origin-Opener-Policy", "same-origin")
        self.send_header("Cross-Origin-Embedder-Policy", "require-corp")
        super().end_headers()


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--port", type=int, default=8786)
    parser.add_argument("--directory", type=Path, default=ROOT / "build/web")
    args = parser.parse_args()
    def handler(*request):
        return BuildHandler(*request, directory=str(args.directory.resolve()))
    with ThreadingHTTPServer(("127.0.0.1", args.port), handler) as server:
        print(f"Sonvella preview at http://127.0.0.1:{args.port}/", flush=True)
        server.serve_forever()
