# Changelog

All notable changes to this project are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to
[Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added
- Canonical subagent roles in `Source/agents/` (`architect`, `worker`) with JSON
  frontmatter, parsed and validated without third-party dependencies.
- OpenCode agent rendering to `agents/opencode/<id>.md`; capabilities map to V2
  `permissions`, delegation to a `subagent` allowlist, and `edit_paths` to edit exceptions.
- DSH patch-only bundle in `agents/dsh/` that inserts `architect` and `worker` presets and
  pins the architect's subagent tool to the worker preset and fast tier.
- Generated `_shared/subagent-routing.md`, embedded into flattened `AGENTS.md` targets.
- Global OpenCode agent installation (`~/.config/opencode/agents/`) with idempotent symlinks
  and backups, plus project copies into `.opencode/agents/` with timestamped backups when a
  generated file changes. The installer creates `opencode.jsonc` with
  `default_agent: architect` only when absent; an existing file is never merged, and the
  required line is printed instead.
- `subagents` blocks in `Source/harnesses.json` (`schema_version: 2`) with a per-tier model
  map, and validation for formats, deliveries, directories, models, generated artifacts,
  routing-table coverage, and unresolved `{{AGENT:...}}` placeholders.
- `make validate` now checks canonical agents and their generated per-harness files.

### Fixed
- Claude Code entry point now uses real `@path` imports instead of backticked paths, so
  the shared core and handoff contract actually load.
- Model-routing references resolve to the correct installed or project-relative path, and
  unresolved `{{REF:...}}` placeholders now fail compilation and validation.
- Removed the duplicated ticket/status contract from rule 04; the handoff schema is the
  single source of truth.
- Memory-bank rule now matches the templates: `DECISIONS.md` is an ADR index, parallel
  workers write `HANDOFF_LOG-<worker|session>.md`, and only `Recent Entries` is append-only.
- Removed hardcoded `~/.ai-core` and `make compile` paths from self-reflection/evolution
  guidance.
- Fixed `.gitignore` appends gluing lines together when the file had no trailing newline.
- Fixed `--only "a, b"` crashing in the global installer on whitespace.
- `--project` now rejects `--only`/`--all` instead of silently ignoring them.
- `--only` and `--all` are now rejected together instead of letting `--all` win.
- `--global --all` now includes manual harnesses without a global path (Cline and the Roo
  modes), matching the documented behavior.
- Validation now requires `_shared/model-routing-guide.md` and checks that thin-reference
  entry points contain resolved `@.../_shared/` imports.
- Project injection removes root-level entry-point duplicates from `.ai/core/`, avoiding
  imports that would resolve against the wrong directory.
- Partial `--only` compiles no longer fail validation for files they were not asked to
  produce; `make validate` still requires the full set.
- Generated headers no longer tell project users to run `make compile` in a directory that
  has no `Source/` tree.

### Changed
- Documentation now describes the actual import behavior, project-injection limitations,
  validation scope, and the real clone URL.

## [0.1.0] - 2026-12-02

### Added
- Universal AI agent core: six behavioral rule domains (communication, epistemic honesty,
  reasoning/execution, context/token economy, multi-agent orchestration, self-reflection).
- Persistent memory bank (`.ai/state/`) with project context, ADR index/template, active
  plan, and handoff log.
- Architect/Worker handoff contract and model-routing guide.
- Workflows: task decomposition, root-cause debugging, rule evolution, pre-flight audit.
- Thin tool adapters (Claude Code, OpenCode/Codex/Zed/Aider, Cursor, Windsurf, Roo/Cline).
- Deterministic `Source/ -> Distributable/` build (`compile.py`), integrity checks
  (`validate.py`), and installer (`install.sh`) with `--global` / `--project` / `--update`.
