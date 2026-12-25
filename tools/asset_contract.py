"""Version-pinned private input contract shared by the restore and verification tools."""
from pathlib import Path, PurePosixPath
import argparse
import hashlib
import json

ROOT = Path(__file__).resolve().parents[1]
CHECKPOINTS = {
    "accord-reach-1.1": ("reach_manifest.json", "VESPER-Accord-Reach-1.1.0-QA/"),
    "accord-1.0": ("accord_manifest.json", "VESPER-Accord-1.0.0-QA/"),
    "chronology-0.9": ("baseline_manifest.json", "Vesper-Chronology-0.9.0-QA/"),
}
DEFAULT = "accord-reach-1.1"


def add_checkpoint(parser: argparse.ArgumentParser):
    parser.add_argument("--checkpoint", choices=CHECKPOINTS, default=DEFAULT,
                        help="Select the pinned asset snapshot (default: current Accord Reach).")


def sha(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def relative(name):
    path = PurePosixPath(name)
    if (not name or path.is_absolute() or ".." in path.parts
            or str(path) != name or "\\" in name or ":" in name):
        raise ValueError(f"Unsafe manifest path: {name!r}")
    return path


def file_at(root, name):
    """Disallow symlink paths, including broken links, before any read/write."""
    if root.is_symlink():
        raise ValueError(f"Refusing symlink root: {root}")
    path = root
    for part in relative(name).parts:
        path = path / part
        if path.is_symlink():
            raise ValueError(f"Refusing symlink: {path}")
    if not path.resolve().is_relative_to(root.resolve()):
        raise ValueError(f"Path outside project: {path}")
    return path


def contract(checkpoint):
    filename, prefix = CHECKPOINTS[checkpoint]
    manifest = json.loads((ROOT / "docs" / filename).read_text(encoding="utf-8"))
    manifest.setdefault("archive_prefix", prefix)
    if manifest["archive_prefix"] != prefix:
        raise ValueError("Unexpected archive layout")
    for name in manifest["binary_files"]:
        relative(name)
    return manifest
