#!/usr/bin/env python3
"""Install verified external inputs only; never overwrite divergent local files."""
from pathlib import Path
import argparse
import os
import shutil
import tarfile
import tempfile
import zipfile

from asset_contract import ROOT, add_checkpoint, contract, file_at, sha


def check_existing(files, project):
    missing = {}
    for name, expected in files.items():
        target = file_at(project, name)
        if target.exists():
            if not target.is_file() or sha(target) != expected:
                raise ValueError(f"Refusing to overwrite divergent file: {name}")
        else:
            missing[name] = expected
    return missing


def write_verified(stream, target, expected):
    target.parent.mkdir(parents=True, exist_ok=True)
    with target.open("xb") as dest:
        shutil.copyfileobj(stream, dest)
    if sha(target) != expected:
        raise ValueError(f"Archive input hash mismatch: {target.name}")


def stage_missing(archive, manifest, missing, staging):
    prefix = manifest["archive_prefix"]
    layout = manifest["archive_layout"]
    nested = staging / "nested.tar.xz"
    with zipfile.ZipFile(archive) as z:
        remaining = dict(missing)
        # Read ordinary ZIP members first. The exact archive hash was verified.
        names = set(z.namelist())
        for name, expected in missing.items():
            if prefix + name in names:
                with z.open(prefix + name) as stream:
                    write_verified(stream, file_at(staging / "files", name), expected)
                del remaining[name]
        if remaining:
            with z.open(prefix + layout["nested_model_archive"]) as stream:
                write_verified(stream, nested, layout["sha256"])
            with tarfile.open(nested, "r:xz") as tar:
                for member in tar:
                    # No extractall: only regular inputs named in the contract.
                    name = member.name.removeprefix("./")
                    if name in remaining:
                        if not member.isfile():
                            raise ValueError(f"Not a regular asset: {name}")
                        with tar.extractfile(member) as stream:
                            write_verified(stream, file_at(staging / "files", name), remaining.pop(name))
        if remaining:
            raise ValueError(f"Missing archive inputs: {', '.join(sorted(remaining))}")


def install_one(source, target, expected):
    # The temporary file is on the destination filesystem. Linking publishes a
    # complete file without replacing an existing destination, even in a race.
    target.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(dir=target.parent, delete=False) as output:
        temp = Path(output.name)
        with source.open("rb") as stream:
            shutil.copyfileobj(stream, output)
    try:
        if sha(temp) != expected:
            raise ValueError(f"Copy hash mismatch: {target}")
        try:
            os.link(temp, target)
        except FileExistsError:
            if target.is_symlink() or not target.is_file() or sha(target) != expected:
                raise ValueError(f"Refusing concurrent divergent file: {target}")
    finally:
        temp.unlink(missing_ok=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("archive", type=Path)
    add_checkpoint(parser)
    args = parser.parse_args()
    m = contract(args.checkpoint)
    if args.archive.stat().st_size != m["archive_bytes"] or sha(args.archive) != m["archive_sha256"]:
        raise SystemExit("Wrong archive or corrupted download for selected checkpoint")
    project = ROOT / "game"
    missing = check_existing(m["binary_files"], project)
    if missing:
        with tempfile.TemporaryDirectory(prefix="vesper-assets-") as td:
            staging = Path(td)
            stage_missing(args.archive, m, missing, staging)
            # Recheck all existing paths before publishing anything.
            check_existing(m["binary_files"], project)
            for name, h in missing.items():
                install_one(file_at(staging / "files", name), file_at(project, name), h)
    if check_existing(m["binary_files"], project):
        raise ValueError("Incomplete asset installation")
    print(f"{args.checkpoint}: verified {len(m['binary_files'])} external inputs; "
          f"{len(missing)} installed; Git source unchanged.")


if __name__ == "__main__":
    try:
        main()
    except (ValueError, OSError, KeyError, tarfile.TarError, zipfile.BadZipFile) as exc:
        raise SystemExit(str(exc)) from None
