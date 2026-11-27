"""Serialize producers and recover an interrupted multi-file render by rolling forward."""
from contextlib import contextmanager
import hashlib
import json
from pathlib import Path
import sqlite3
import tempfile


def digest(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def recover(root, pending):
    if not pending.exists():
        return
    intent = json.loads(pending.read_text(encoding="utf8"))
    staging = (pending.parent / intent["directory"]).resolve()
    if staging.parent != pending.parent.resolve():
        raise ValueError("Invalid publication staging directory")
    # The registry is the final entry. An interrupted run may already have
    # promoted some files. Verify those before resuming the remaining work.
    for item in intent["files"]:
        relative = Path(item["file"])
        if relative.is_absolute() or ".." in relative.parts or relative.drive:
            raise ValueError("Invalid publication path")
        src, dest = staging / relative, root / relative
        retained = src if src.is_file() else dest
        if digest(retained) != item["sha256"]:
            raise ValueError(f"Cannot recover modified render {relative}")
        if src.is_file():
            dest.parent.mkdir(parents=True, exist_ok=True)
            src.replace(dest)
    pending.unlink()
    if staging.exists():
        # Only empty directories belonging to this generated stage remain.
        for directory in sorted((p for p in staging.rglob("*") if p.is_dir()), reverse=True):
            directory.rmdir()
        staging.rmdir()


@contextmanager
def production_lock(root):
    cache = root / "build/audio-production"
    cache.mkdir(parents=True, exist_ok=True)
    db = sqlite3.connect(cache / "producer.lock.sqlite", timeout=60)
    try:
        db.execute("BEGIN IMMEDIATE")
        recover(root, cache / "pending.json")
        yield cache
    finally:
        db.close()


@contextmanager
def stage(root, cache):
    directory = Path(tempfile.mkdtemp(prefix="render-", dir=cache))
    pending = cache / "pending.json"
    try:
        yield directory
        payloads = sorted(p for p in directory.rglob("*") if p.is_file())
        registry = directory / "assets/registry/audio.json"
        payloads.remove(registry)
        payloads.append(registry)
        intent = {"directory": directory.name, "files": [
            {"file": p.relative_to(directory).as_posix(), "sha256": digest(p)} for p in payloads]}
        writing = pending.with_suffix(".tmp")
        writing.write_text(json.dumps(intent), encoding="utf8")
        writing.replace(pending)
        recover(root, pending)
    finally:
        # Failure during synthesis leaves existing assets intact. Preserve the
        # journal and staging data if promotion itself was interrupted.
        if directory.exists() and not pending.exists():
            for item in sorted(directory.rglob("*"), reverse=True):
                item.rmdir() if item.is_dir() else item.unlink()
            directory.rmdir()
