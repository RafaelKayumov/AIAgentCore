# Changelog

All notable changes to this project are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to
[Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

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
