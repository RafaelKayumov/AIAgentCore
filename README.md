# ai-agent-core

A universal, language-agnostic **AI agent core & orchestration preset**: behavioral
rules, cognitive guardrails, context-management protocols, a persistent memory bank,
self-reflection rules, and multi-agent orchestration workflows. It is designed to live
at `~/.ai-core` and be installed globally, or injected into any project alongside
domain-specific presets (such as `ios-project-preset`).

## Philosophy

- **Single Source of Truth (SSOT).** All behavioral and orchestration rules live in
  `core-rules/` as modular Markdown. Platform entry points (`AGENTS.md`, `CLAUDE.md`,
  `.cursorrules`, `.windsurfrules`, `roo-cline/*.md`) are deterministically compiled
  from `core-rules/` — never hand-edited.
- **Universal model compatibility.** Compiled prompts use clean Markdown + semantic XML
  wrappers so they parse reliably across Claude, GPT, DeepSeek, Qwen, Kimi, and
  open-weight models.
- **Token efficiency.** RFC-2119 directives (`MUST`, `MUST NOT`, `SHOULD`) with
  `✅ DO / ❌ DON'T` examples. Zero conversational filler.
- **Architect / Worker split.** A reasoning model plans and emits Atomic Task Tickets; a
  fast/cheap model executes them. (Aider architect/editor, Roo Code boomerang, Claude
  Code subagents.)
- **Human-in-the-loop evolution.** Friction events produce `[SELF-REFLECTION]` blocks
  that propose rule patches — never auto-applied or committed without approval.

## Repository Layout

```text
ai-agent-core/
├── README.md
├── Makefile
├── scripts/
│   ├── compile_rules.py        # stdlib compiler: core-rules/ -> agent-targets/
│   └── install.sh              # --global | --project <path> | --update
├── core-rules/                 # SSOT — universal cognitive & behavioral rules
├── orchestration/
│   ├── model-routing-guide.md
│   ├── handoff-ticket-schema.md
│   └── memory-bank-templates/  # PROJECT_CONTEXT, DECISIONS, ACTIVE_PLAN, HANDOFF_LOG
├── workflows/                  # task-decomposition, root-cause-debugging, evolve-rules, pre-flight audit
└── agent-targets/              # compiled, ready-to-use entry points (auto-generated)
```

## Setup at `~/.ai-core`

```bash
git clone <your-remote> ~/.ai-core
cd ~/.ai-core
make compile                 # populate agent-targets/
./scripts/install.sh --global
```

`--global` symlinks `agent-targets/CLAUDE.md → ~/.claude/CLAUDE.md` and
`agent-targets/AGENTS.md → ~/.config/opencode/AGENTS.md`, then prints copy-paste
instructions for Cursor and Windsurf global rules.

## Global vs. Per-Project Usage

| Mode | Command | Effect |
|---|---|---|
| Global | `./scripts/install.sh --global` | Symlinks universal rules into Claude Code / OpenCode; instructions for Cursor/Windsurf. |
| Per-project | `./scripts/install.sh --project <path>` | Copies `core-rules/` + memory-bank templates into `<path>/.ai/core/`, initializes `<path>/.ai/state/`. |
| Update | `./scripts/install.sh --update` | `git pull --rebase`, recompile `agent-targets/`, refresh global symlinks. |

Per-project injection never overwrites existing files. Gitignore the transient state
files it creates:

```gitignore
.ai/state/ACTIVE_PLAN.md
.ai/state/HANDOFF_LOG.md
```

## Memory Bank (`.ai/state/`)

Persistent Markdown state to prevent context loss across sessions and models:

- `PROJECT_CONTEXT.md` (committed) — architecture map, entry points, tech stack, invariants.
- `DECISIONS.md` (committed) — append-only Architecture Decision Records.
- `ACTIVE_PLAN.md` (gitignored) — current plan, ordered tickets, acceptance criteria.
- `HANDOFF_LOG.md` (gitignored) — compact `DONE | BLOCKED` execution log.

Every new session reads `PROJECT_CONTEXT.md` and `ACTIVE_PLAN.md` first; before a
session reset or context-limit, the agent updates `HANDOFF_LOG.md`.

## Orchestration

- `orchestration/model-routing-guide.md` — configure Architect/Worker model pairs per provider.
- `orchestration/handoff-ticket-schema.md` — strict ticket + status-block contract for delegation.

## Self-Reflection & Evolution

Friction events (corrections, repeated failures, new preferences) trigger a
`[SELF-REFLECTION]` block with a `Proposed Rule Diff` and four action options
(`Apply & Commit | Apply Locally Only | Reject | Edit Rule`). Rule files and preset
repos are **never** modified or committed without explicit approval — see
`workflows/evolve-rules.md`.

## Integration with Domain Presets

This preset is domain-agnostic and composes with domain-specific presets. When both are
present, project-specific rules (e.g. `ios-project-preset` rules in `.ai/ios/` or
`~/.ios-preset/rules/`) take precedence over these universal rules wherever they
conflict. The precedence contract is embedded in every compiled entry point.

## Makefile Targets

```text
make compile                # python3 scripts/compile_rules.py
make install-global         # ./scripts/install.sh --global
make inject-to-project PROJECT=/path/to/project
make update                 # ./scripts/install.sh --update
make validate               # py_compile + recompile + header integrity check
```

## Design Principles

1. **Zero placeholders** — every script, rule, template, and workflow is complete and executable.
2. **Deterministic build** — `compile_rules.py` is stdlib-only and reproducible.
3. **High signal** — imperative, terse, RFC-2119 language throughout.
4. **Never fabricate** — `UNKNOWN` over guesswork, `[ASSUMPTION]` over silent assumption.
