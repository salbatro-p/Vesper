#!/usr/bin/env python3
from pathlib import Path
import json, hashlib, argparse, sys
ROOT=Path(__file__).resolve().parents[1]
m=json.loads((ROOT/"docs/baseline_manifest.json").read_text())
p=argparse.ArgumentParser();p.add_argument("--require-assets",action="store_true");p.add_argument("--exact-baseline",action="store_true");a=p.parse_args()
missing=[];wrong=[]
files=m["binary_files"]
if a.exact_baseline:files=files|m["text_files"]
for n,h in files.items():
 path=ROOT/"game"/n
 if not path.is_file():missing.append(n);continue
 with path.open("rb") as f:actual=hashlib.file_digest(f,"sha256").hexdigest()
 if actual!=h:wrong.append(n)
print(f"Checked {len(files)} pinned files; missing={len(missing)} hash mismatches={len(wrong)}")
if wrong or ((a.require_assets or a.exact_baseline) and missing):
 print("\n".join((missing if (a.require_assets or a.exact_baseline) else [])+wrong));sys.exit(1)
if missing: print("External inputs not hydrated; runtime has NOT been validated.")
