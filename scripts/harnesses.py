#!/usr/bin/env python3
"""Harness-matrix helpers: list and install targets declared in Source/harnesses.json.

Python 3.7+ standard library only. This module is the single consumer of the
declarative harness registry for installation; compile.py consumes it for
compilation, and validate.py validates it.

Subcommands:
  list                                   print the harness matrix with install status
  install-global [--only ids] [--all]    symlink/copy/print global targets
  install-project-agents <path>          copy project-scoped subagent files
  root-dist-files                        print root-level dist files (for --project)
"""

from __future__ import annotations

import argparse
import json
import os
import pathlib
import re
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


def subagent_dist_dir(harness: dict, dist: pathlib.Path = DIST) -> pathlib.Path | None:
    sub = harness.get("subagents")
    if not sub or not sub.get("dist_dir"):
        return None
    return dist / sub["dist_dir"]


def subagent_files(harness: dict, dist: pathlib.Path = DIST) -> list[pathlib.Path]:
    directory = subagent_dist_dir(harness, dist)
    if directory is None or not directory.is_dir():
        return []
    return sorted(p for p in directory.rglob("*") if p.is_file())


def ensure_default_agent(harness: dict) -> None:
    """Create the harness config only when absent; never merge an existing file."""
    sub = harness.get("subagents")
    if not sub:
        return
    config_file = sub.get("config_file")
    default_agent = sub.get("default_agent")
    if not config_file or not default_agent:
        return
    path = pathlib.Path(expand(config_file))
    if not path.exists() and not path.is_symlink():
        path.parent.mkdir(parents=True, exist_ok=True)
        content = json.dumps(
            {
                "$schema": "https://opencode.ai/config.json",
                "default_agent": default_agent,
            },
            indent=2,
        ) + "\n"
        path.write_text(content, encoding="utf-8")
        print(f"    created: {path} (default_agent: {default_agent})")
        return
    text = path.read_text(encoding="utf-8")
    if re.search(rf'"default_agent"\s*:\s*"{re.escape(default_agent)}"', text):
        print(f"    ok (default agent): {path}")
        return
    print(f"    note: {path} exists; add this line yourself:")
    print(f'      "default_agent": "{default_agent}"')


def install_subagents_global(harness: dict) -> None:
    sub = harness.get("subagents")
    if not sub:
        return
    delivery = sub.get("global_delivery")
    directory = subagent_dist_dir(harness)
    if delivery in ("manual", "none"):
        if delivery == "manual" and directory is not None:
            print(f"  {harness.get('display_name')}: presets bundle at {directory}")
            print(f"      install with plugin_manager using link:{directory.resolve()}")
        return
    if directory is None or not directory.is_dir():
        die(f"{harness.get('id')}: subagent directory {directory} not found — run compile first")
    global_dir = sub.get("global_dir")
    if not global_dir:
        die(f"{harness.get('id')}: global_delivery {delivery!r} requires global_dir")
    print(f"  {harness.get('display_name')} agents -> {global_dir}")
    for src in subagent_files(harness):
        dst = os.path.join(expand(global_dir), src.relative_to(directory).as_posix())
        if delivery == "symlink":
            link_file(src, dst)
        elif delivery == "copy":
            copy_file(src, dst)
        else:
            die(f"{harness.get('id')}: unknown subagent global_delivery {delivery!r}")
    ensure_default_agent(harness)


def cmd_install_project_agents(harnesses: list[dict], project: str,
                               dist: pathlib.Path) -> int:
    root = pathlib.Path(project)
    if not root.is_dir():
        die(f"project path not found: {project}")
    installed = 0
    for harness in harnesses:
        sub = harness.get("subagents")
        if not sub:
            continue
        delivery = sub.get("project_delivery")
        if delivery == "none":
            continue
        if delivery == "manual":
            print(f"  {harness.get('display_name')}: presets are profile-global; "
                  f"install {subagent_dist_dir(harness, dist)} manually")
            continue
        project_dir = sub.get("project_dir")
        directory = subagent_dist_dir(harness, dist)
        if not project_dir or directory is None or not directory.is_dir():
            continue
        print(f"  {harness.get('display_name')} agents -> {project_dir}")
        for src in subagent_files(harness, dist):
            dst = root / project_dir / src.relative_to(directory)
            copy_generated(src, dst)
            installed += 1
    if installed:
        print(f"  checked {installed} project agent file(s)")
    return 0


def copy_generated(src: pathlib.Path, dst: pathlib.Path) -> None:
    """Keep identical files, back up and replace changed generated files."""
    if dst.exists() or dst.is_symlink():
        if dst.is_file() and not dst.is_symlink() and dst.read_bytes() == src.read_bytes():
            print(f"    ok:      {dst}")
            return
        backup = f"{dst}.bak.{int(time.time())}"
        os.rename(dst, backup)
        print(f"    backed up existing: {dst} -> {backup}")
    dst.parent.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(src, dst)
    print(f"    created: {dst}")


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
    if only and all_:
        die("--only and --all are mutually exclusive")
    if all_:
        return list(harnesses)
    if only:
        wanted = [x.strip() for x in only.split(",") if x.strip()]
        by_id = {h.get("id"): h for h in harnesses}
        missing = [x for x in wanted if x not in by_id]
        if missing:
            die(f"unknown harness id(s): {', '.join(missing)}")
        return [by_id[i] for i in wanted]
    return [h for h in harnesses if h.get("enabled_by_default")]


def cmd_list(harnesses: list[dict]) -> int:
    print(f"{'ID':<20} {'GLOBAL PATH':<45} {'DELIVERY':<10} {'STRATEGY':<15} {'DEFAULT':<8} STATUS")
    print("-" * 118)
    for h in harnesses:
        gp = h.get("global_path") or "-"
        default = "yes" if h.get("enabled_by_default") else "opt-in"
        print(f"{h.get('id',''):<20} {gp:<45} {h.get('global_delivery',''):<10} "
              f"{h.get('content_strategy',''):<15} {default:<8} {installed_status(h)}")

    subagents = [h for h in harnesses if h.get("subagents")]
    if subagents:
        print()
        print("Subagents:")
        print(f"  {'ID':<20} {'FORMAT':<20} {'DIST DIR':<22} {'GLOBAL DIR':<32} DELIVERY")
        print("  " + "-" * 110)
        for h in subagents:
            sub = h["subagents"]
            print(f"  {h.get('id',''):<20} {sub.get('format',''):<20} "
                  f"{sub.get('dist_dir',''):<22} {sub.get('global_dir') or '-':<32} "
                  f"{sub.get('global_delivery','')}")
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
        else:
            dst = expand(gp)
            if delivery == "symlink":
                link_file(src, dst)
            elif delivery == "copy":
                copy_file(src, dst)
            else:
                die(f"{h.get('id')}: unknown global_delivery {delivery!r}")
        install_subagents_global(h)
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
    p_proj = sub.add_parser("install-project-agents", help="copy project subagent files")
    p_proj.add_argument("path", help="project root")
    p_proj.add_argument("--dist", default=str(DIST), help="generated tree to copy from")
    sub.add_parser("root-dist-files", help="print root-level dist files")
    args = parser.parse_args(argv)

    harnesses = load_harnesses()
    if args.command == "list":
        return cmd_list(harnesses)
    if args.command == "install-global":
        return cmd_install_global(harnesses, args.only, args.all)
    if args.command == "install-project-agents":
        return cmd_install_project_agents(harnesses, args.path, pathlib.Path(args.dist))
    if args.command == "root-dist-files":
        return cmd_root_dist_files(harnesses)
    die(f"unknown command {args.command!r}")
    return 1


if __name__ == "__main__":
    sys.exit(main())
