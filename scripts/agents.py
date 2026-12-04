#!/usr/bin/env python3
"""Canonical subagent role definitions.

A role lives in `Source/agents/<id>.md` as JSON frontmatter plus a Markdown
prompt body. The frontmatter is deliberately tool-neutral: harness renderers
translate capabilities, mode, and tier into their own configuration format.

This module is shared by `compile.py` and `validate.py`; it contains parsing and
validation only, never harness-specific output.
"""

from __future__ import annotations

import json
import pathlib
import re
from typing import Any

AGENT_ID_RE = re.compile(r"^[a-z][a-z0-9-]*$")
COLOR_RE = re.compile(r"^#[0-9a-fA-F]{6}$")

CAPABILITIES = {
    "read",
    "search",
    "edit",
    "shell",
    "todo",
    "ask_user",
    "web",
    "skill",
    "goal",
    "compaction",
    "delegate",
}
MODES = {"primary", "subagent", "all"}
TIERS = {"reasoning", "fast", "inherit"}
REQUIRED_FIELDS = ("id", "name", "description", "when", "mode", "tier", "capabilities")


class AgentError(Exception):
    """Raised when a canonical agent file cannot be parsed."""


def parse_agent(path: pathlib.Path) -> dict[str, Any]:
    """Parse one `---` JSON frontmatter + prompt Markdown file."""
    text = path.read_text(encoding="utf-8")
    if not text.startswith("---\n"):
        raise AgentError(f"{path}: must start with '---' followed by JSON frontmatter")

    closing = text.find("\n---", 4)
    if closing == -1:
        raise AgentError(f"{path}: missing closing '---' for frontmatter")

    raw = text[4:closing]
    try:
        meta = json.loads(raw)
    except json.JSONDecodeError as exc:
        raise AgentError(f"{path}: invalid JSON frontmatter: {exc}") from exc
    if not isinstance(meta, dict):
        raise AgentError(f"{path}: frontmatter must be a JSON object")

    prompt = text[closing + 4 :].strip()
    if not prompt:
        raise AgentError(f"{path}: prompt body is empty")

    meta["_prompt"] = prompt
    meta["_path"] = str(path)
    return meta


def load_agents(source_dir: pathlib.Path) -> list[dict[str, Any]]:
    """Load every `*.md` role from source_dir, sorted by filename."""
    if not source_dir.is_dir():
        return []
    agents: list[dict[str, Any]] = []
    for path in sorted(source_dir.glob("*.md")):
        if path.name.startswith("_"):
            continue
        agents.append(parse_agent(path))
    return agents


def validate_agents(agents: list[dict[str, Any]]) -> list[str]:
    """Return human-readable validation errors for canonical roles."""
    errors: list[str] = []
    ids: set[str] = set()
    delegates_by_agent: dict[str, list[str]] = {}

    for agent in agents:
        where = agent.get("_path", agent.get("id", "<unknown>"))
        for key in REQUIRED_FIELDS:
            if key not in agent:
                errors.append(f"{where}: missing field {key!r}")
                continue
            value = agent[key]
            if isinstance(value, str) and not value.strip():
                errors.append(f"{where}: field {key!r} must not be empty")

        agent_id = agent.get("id")
        if not isinstance(agent_id, str) or not AGENT_ID_RE.match(agent_id):
            errors.append(f"{where}: 'id' must match {AGENT_ID_RE.pattern}")
        elif agent_id in ids:
            errors.append(f"{where}: duplicate agent id {agent_id!r}")
        else:
            ids.add(agent_id)

        for key in ("name", "description", "when"):
            value = agent.get(key)
            if isinstance(value, str) and "\n" in value:
                errors.append(f"{where}: {key!r} must be a single line")

        if agent.get("mode") not in MODES:
            errors.append(f"{where}: 'mode' must be one of {sorted(MODES)}")
        if agent.get("tier") not in TIERS:
            errors.append(f"{where}: 'tier' must be one of {sorted(TIERS)}")

        capabilities = agent.get("capabilities")
        if not isinstance(capabilities, list) or not capabilities:
            errors.append(f"{where}: 'capabilities' must be a non-empty list")
            capabilities = []
        elif any(not isinstance(c, str) for c in capabilities):
            errors.append(f"{where}: 'capabilities' must contain only strings")
            capabilities = []
        else:
            unknown = sorted(set(capabilities) - CAPABILITIES)
            if unknown:
                errors.append(f"{where}: unknown capabilities {unknown}")

        delegates = agent.get("delegates", [])
        if not isinstance(delegates, list) or any(not isinstance(d, str) for d in delegates):
            errors.append(f"{where}: 'delegates' must be a list of agent ids")
            delegates = []
        if "delegate" in capabilities and not delegates:
            errors.append(f"{where}: capability 'delegate' requires a non-empty 'delegates' list")
        if "delegate" not in capabilities and delegates:
            errors.append(f"{where}: 'delegates' requires the 'delegate' capability")
        if agent_id:
            delegates_by_agent[agent_id] = delegates

        edit_paths = agent.get("edit_paths", [])
        if not isinstance(edit_paths, list) or any(not isinstance(p, str) for p in edit_paths):
            errors.append(f"{where}: 'edit_paths' must be a list of strings")
        elif edit_paths and "edit" in capabilities:
            errors.append(
                f"{where}: 'edit_paths' narrows a denied edit capability; "
                f"remove 'edit' from capabilities or drop 'edit_paths'"
            )

        steps = agent.get("steps")
        if steps is not None and (not isinstance(steps, int) or isinstance(steps, bool) or steps < 1):
            errors.append(f"{where}: 'steps' must be a positive integer")

        color = agent.get("color")
        if color is not None and (not isinstance(color, str) or not COLOR_RE.match(color)):
            errors.append(f"{where}: 'color' must be a six-digit hex string")

        order = agent.get("order")
        if order is not None and (not isinstance(order, int) or isinstance(order, bool)):
            errors.append(f"{where}: 'order' must be an integer")

    for agent_id, delegates in delegates_by_agent.items():
        for delegate in delegates:
            if delegate == agent_id:
                errors.append(f"{agent_id}: must not delegate to itself")
            elif delegate not in ids:
                errors.append(f"{agent_id}: delegates to unknown agent {delegate!r}")

    return errors
