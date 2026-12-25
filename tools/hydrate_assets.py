#!/usr/bin/env python3
"""Install only the exact pinned external inputs into an existing Git checkout."""
from pathlib import Path
import argparse, hashlib, json, tarfile, tempfile, zipfile, shutil
ROOT=Path(__file__).resolve().parents[1]
MANIFEST=json.loads((ROOT/"docs/baseline_manifest.json").read_text())
def sha(p): 
    with p.open("rb") as f: return hashlib.file_digest(f,"sha256").hexdigest()
def checked_copy(src, target, expected):
    if sha(src)!=expected: raise ValueError(f"hash mismatch: {target}")
    if target.exists():
        if target.is_symlink() or sha(target)!=expected: raise ValueError(f"refusing to overwrite: {target}")
        return
    target.parent.mkdir(parents=True,exist_ok=True)
    if not target.resolve().is_relative_to((ROOT/"game").resolve()): raise ValueError("escape")
    with tempfile.NamedTemporaryFile(dir=target.parent,delete=False) as tmp:
        temp=Path(tmp.name);shutil.copyfileobj(src.open("rb"),tmp)
    if sha(temp)!=expected: raise ValueError(f"copy mismatch: {target}")
    temp.replace(target)
def main():
    p=argparse.ArgumentParser();p.add_argument("archive",type=Path);a=p.parse_args()
    if a.archive.stat().st_size!=MANIFEST["archive_bytes"] or sha(a.archive)!=MANIFEST["archive_sha256"]: raise SystemExit("Wrong archive or corrupted download")
    prefix="Vesper-Chronology-0.9.0-QA/"
    with tempfile.TemporaryDirectory() as td, zipfile.ZipFile(a.archive) as z:
        staging=Path(td)
        nested=staging/"models.tar.xz"
        with z.open(prefix+"models.tar.xz") as source,nested.open("wb") as dest: shutil.copyfileobj(source,dest)
        if sha(nested)!=MANIFEST["archive_layout"]["sha256"]:raise ValueError("models archive mismatch")
        with tarfile.open(nested,"r:xz") as t:
            t.extractall(staging,filter="data")
        for n,h in MANIFEST["binary_files"].items():
            rel=Path(n)
            if rel.is_absolute() or ".." in rel.parts:raise ValueError(n)
            source=staging/rel
            if not source.exists():
                source.parent.mkdir(parents=True,exist_ok=True)
                with z.open(prefix+n) as inp,source.open("wb") as out:shutil.copyfileobj(inp,out)
            checked_copy(source,ROOT/"game"/rel,h)
    print(f"Verified {len(MANIFEST['binary_files'])} external inputs; Git source unchanged.")
if __name__=="__main__": main()
