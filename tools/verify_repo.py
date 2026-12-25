#!/usr/bin/env python3
"""Verify the selected asset contract; missing files never imply runtime acceptance."""
import argparse

from asset_contract import ROOT, add_checkpoint, contract, file_at, sha


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--require-assets", action="store_true")
    parser.add_argument("--exact-baseline", action="store_true",
                        help="Also compare source to the selected point-in-time release.")
    add_checkpoint(parser)
    args = parser.parse_args()
    m = contract(args.checkpoint)
    files = m["binary_files"]
    if args.exact_baseline:
        files = files | m["text_files"]
    missing, wrong = [], []
    for name, h in files.items():
        try:
            path = file_at(ROOT / "game", name)
            if not path.is_file():
                missing.append(name)
            elif sha(path) != h:
                wrong.append(name)
        except (ValueError, OSError):
            wrong.append(name)
    print(f"{args.checkpoint}: checked {len(files)} pinned files; "
          f"missing={len(missing)} hash mismatches={len(wrong)}")
    if missing:
        print("Missing: " + "\n".join(missing))
    if wrong:
        print("Divergent: " + "\n".join(wrong))
    if wrong or (missing and (args.require_assets or args.exact_baseline)):
        return 1
    if missing:
        print("External inputs not hydrated; runtime has NOT been validated.")
    else:
        print("Input integrity verified; native import/runtime and phone QA are separate gates.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
