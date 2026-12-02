#!/usr/bin/env python3
"""Harness-matrix helpers: list and install targets declared in Source/harnesses.json.

Python 3.7+ standard library only. This module is the single consumer of the
declarative harness registry for installation; compile.py consumes it for
compilation, and validate.py validates it.

Subcommands:
  list                                   print the harness matrix with install status
  install-global [--only ids] [--all]    symlink/copy/print global targets
  root-dist-files                        print root-level dist files (for --project)
"""

from __future__ import annotations

import argparse
import json
import os
import pathlib
import shutil
import sys
import time

ROOT = pathlib.Path(__file__).resolve().parent.parent
SOURCE = ROOT / "Source"
DIST = ROOT / "Distributable"

DELIVERIES = ("symlink", "copy", "manual")
STRATEGIES = ("thin_reference", "flattened")


def die(message: str) -> None:
    print(f"error: {message}", file=sys.stderr)
    sys.exit(1)


def load_harnesses() -> list[dict]:
    src = SOURCE / "harnesses.json"
    if not src.is_file():
        die(f"{src} not found")
    try:
        data = json.loads(src.read_text(encoding="utf-8"))
    except json.JSONDecodeError as exc:
        die(f"{src}: invalid JSON: {exc}")
    harnesses = data.get("harnesses")
    if not isinstance(harnesses, list):
        die(f"{src}: missing 'harnesses' list")
    return harnesses


def expand(path: str) -> str:
    """Expand a leading ~ against the user home; leave other paths untouched."""
    if path in ("~", "~/"):
        return os.path.expanduser("~")
    if path.startswith("~/"):
        return os.path.join(os.path.expanduser("~"), path[2:])
    return path


def dist_path(harness: dict) -> pathlib.Path:
    return DIST / harness["dist_filename"]


def is_linked(dst: str, src: pathlib.Path) -> bool:
    return os.path.islink(dst) and os.readlink(dst) == str(src)


def link_file(src: pathlib.Path, dst: str) -> None:
    dst_p = pathlib.Path(dst)
    dst_p.parent.mkdir(parents=True, exist_ok=True)
    if dst_p.exists() or dst_p.is_symlink():
        if is_linked(dst, src):
            print(f"    ok (already linked): {dst}")
            return
        backup = f"{dst}.bak.{int(time.time())}"
        os.rename(dst, backup)
        print(f"    backed up existing: {dst} -> {backup}")
    os.symlink(src, dst)
    print(f"    linked: {dst} -> {src}")


def copy_file(src: pathlib.Path, dst: str) -> None:
    dst_p = pathlib.Path(dst)
    if dst_p.exists() or dst_p.is_symlink():
        print(f"    kept:    {dst}")
        return
    dst_p.parent.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(src, dst_p)
    print(f"    created: {dst}")


def installed_status(harness: dict) -> str:
    delivery = harness.get("global_delivery")
    if delivery == "manual":
        return "manual"
    gp = harness.get("global_path")
    if not gp:
        return "n/a"
    dst = expand(gp)
    src = dist_path(harness)
    if delivery == "symlink":
        if is_linked(dst, src):
            return "installed"
        return "present*" if (os.path.exists(dst) or os.path.islink(dst)) else "missing"
    if delivery == "copy":
        return "installed" if os.path.exists(dst) else "missing"
    return "?"


def select(harnesses: list[dict], only: str | None, all_: bool) -> list[dict]:
    if all_:
        return [h for h in harnesses if h.get("global_delivery") != "manual" or h.get("global_path")]
    if only:
        wanted = {x.strip() for x in only.split(",") if x.strip()}
        by_id = {h.get("id"): h for h in harnesses}
        missing = wanted - set(by_id)
        if missing:
            die(f"unknown harness id(s): {', '.join(sorted(missing))}")
        return [by_id[i] for i in only.split(",") if i.strip()]
    return [h for h in harnesses if h.get("enabled_by_default")]


def cmd_list(harnesses: list[dict]) -> int:
    print(f"{'ID':<20} {'GLOBAL PATH':<45} {'DELIVERY':<10} {'STRATEGY':<15} {'DEFAULT':<8} STATUS")
    print("-" * 118)
    for h in harnesses:
        gp = h.get("global_path") or "-"
        default = "yes" if h.get("enabled_by_default") else "opt-in"
        print(f"{h.get('id',''):<20} {gp:<45} {h.get('global_delivery',''):<10} "
              f"{h.get('content_strategy',''):<15} {default:<8} {installed_status(h)}")
    return 0


def cmd_install_global(harnesses: list[dict], only: str | None, all_: bool) -> int:
    selected = select(harnesses, only, all_)
    manual: list[dict] = []
    print("==> Linking global entry points")
    for h in selected:
        delivery = h.get("global_delivery")
        gp = h.get("global_path")
        src = dist_path(h)
        if delivery == "manual" or not gp:
            manual.append(h)
            continue
        dst = expand(gp)
        if delivery == "symlink":
            link_file(src, dst)
        elif delivery == "copy":
            copy_file(src, dst)
        else:
            die(f"{h.get('id')}: unknown global_delivery {delivery!r}")
    if manual:
        print()
        print("==> Manual setup (paste into the app)")
        for h in manual:
            src = dist_path(h)
            print(f"  {h.get('display_name')}: use {src}" +
                  (f" (target: {h.get('global_path')})" if h.get("global_path") else ""))
            if h.get("overlap_notes"):
                print(f"      note: {h.get('overlap_notes')}")
    return 0


def cmd_root_dist_files(harnesses: list[dict]) -> int:
    files: list[str] = []
    for h in harnesses:
        df = h.get("dist_filename", "")
        if df and "/" not in df and df not in files:
            files.append(df)
    for f in files:
        print(f)
    return 0


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Harness matrix helpers.")
    sub = parser.add_subparsers(dest="command", required=True)
    sub.add_parser("list", help="print harness matrix")
    p_inst = sub.add_parser("install-global", help="install global targets")
    p_inst.add_argument("--only", help="comma-separated harness ids")
    p_inst.add_argument("--all", action="store_true", help="include opt-in harnesses")
    sub.add_parser("root-dist-files", help="print root-level dist files")
    args = parser.parse_args(argv)

    harnesses = load_harnesses()
    if args.command == "list":
        return cmd_list(harnesses)
    if args.command == "install-global":
        return cmd_install_global(harnesses, args.only, args.all)
    if args.command == "root-dist-files":
        return cmd_root_dist_files(harnesses)
    die(f"unknown command {args.command!r}")
    return 1


if __name__ == "__main__":
    sys.exit(main())
