# ai-agent-core

A universal, language-agnostic **AI agent core & orchestration preset**: behavioral
rules, cognitive guardrails, context-management protocols, a persistent memory bank,
self-reflection rules, and multi-agent orchestration workflows. Designed to live at
`~/.ai-core` and be installed globally, or injected into any project alongside
domain-specific presets (such as `ios-project-preset`).

## Philosophy

- **Single Source of Truth (SSOT).** Every rule, contract, and template is authored
  exactly once under `Source/`. The consumable product is generated on demand into a local
  `Distributable/` — never hand-edited, never committed.
- **Reference, don't duplicate.** Tool entry points are thin adapters that reference one
  shared rule body with the `@path` import syntax Claude Code expands. Harnesses that don't
  follow imports get a *flattened* (generated, self-contained) copy instead. Imports still
  load the referenced file into the model's context, so this saves disk duplication, not
  tokens. A `make validate` gate enforces the invariant per content strategy.
- **Portable plain Markdown.** Canonical rule bodies use standard Markdown with semantic XML
  wrappers and no vendor-specific syntax. Compliance is model-dependent; the rules are
  context, not enforced configuration.
- **Token efficiency.** RFC-2119 directives (`MUST`, `MUST NOT`, `SHOULD`) with
  `✅ DO / ❌ DON'T` examples. Zero conversational filler.
- **Architect / Worker split.** A reasoning model plans and emits Atomic Task Tickets; a
  fast/cheap model executes them.
- **Human-in-the-loop evolution.** Friction events produce `[SELF-REFLECTION]` blocks that
  propose rule patches — never auto-applied or committed without approval.

## Repository layout — Source vs Distributable

- **`Source/`** is the source of truth we *maintain* — and the only committed instruction
  content.
- **`Distributable/`** is the generated *product* built on demand on your machine. It is
  gitignored, regenerated on every `--global` compile, and never edited or committed.
  `--project` builds the same tree directly inside `<project>/.ai/core/`.

```text
ai-agent-core/
├── README.md
├── Makefile
├── .gitignore                    # ignores Distributable/ (generated)
├── scripts/
│   ├── agents.py                 # canonical subagent role parser + validator
│   ├── compile.py                # Source/ -> Distributable/ (stdlib, on-demand)
│   ├── harnesses.py              # reads harnesses.json for list / install
│   ├── validate.py               # schema + dedup + header integrity checks
│   └── install.sh                # --global | --list | --project | --update
└── Source/                       # SOURCE OF TRUTH — the committed instruction content
    ├── harnesses.json            # harness matrix: paths, delivery, content strategy
    ├── rules/                    # 00..05 universal rules
    ├── fragments/precedence.md   # precedence block (single source)
    ├── orchestration/
    │   ├── model-routing-guide.md
    │   └── handoff-ticket-schema.md   # single source of the ticket/status contract
    ├── agents/                   # canonical subagent roles (JSON frontmatter + prompt)
    │   ├── architect.md
    │   └── worker.md
    ├── memory-bank/              # PROJECT_CONTEXT, DECISIONS (index), ADR-TEMPLATE, ACTIVE_PLAN, HANDOFF_LOG
    ├── workflows/                # task-decomposition, root-cause-debugging, evolve-rules, pre-flight audit
    └── adapters/                 # thin tool deltas (the ONLY tool-specific content)
        ├── agents.part           # -> AGENTS.md (OpenCode, Codex, DSH, ~/.agents)
        ├── claude.part           # -> CLAUDE.md
        ├── gemini.part           # -> GEMINI.md
        ├── qwen.part             # -> QWEN.md
        ├── cursor.part           # -> .cursorrules
        ├── windsurf.part         # -> .windsurfrules
        ├── architect-mode.part   # -> roo-cline/architect-mode.md
        ├── code-worker-mode.part # -> roo-cline/code-worker-mode.md
        └── agents/               # per-harness subagent templates
            ├── opencode.md.part  # -> agents/opencode/<id>.md
            ├── routing.md.part   # -> _shared/subagent-routing.md
            └── dsh/              # -> agents/dsh/ (patch-only bundle)
```

## Harness registry (`Source/harnesses.json`)

Every supported harness — its global path, project path, delivery mode, and content
strategy — is declared in `Source/harnesses.json`, the single source of truth consumed by
`compile.py`, `scripts/harnesses.py`, and `validate.py`. `schema_version` is `2`; the bump
added the optional `subagents` blocks. Two content strategies exist:

- **`thin_reference`** — the entry point imports `_shared/universal-core.md` with the
  harness's reference syntax (Claude Code `@path`); one canonical copy on disk, but the
  imported file still counts toward context.
- **`flattened`** — the entry point embeds the shared bodies inline, for harnesses that
  treat references as literal text (DSH, Codex, OpenCode, Cursor, …). These are *generated*
  copies of the same canonical body; `validate.py` asserts they embed each rule exactly once
  and that thin targets embed it zero times.

A harness may also declare a `subagents` block: `format`, `dist_dir`, `global_dir`,
`project_dir`, `global_delivery`, `project_delivery`, and a `models` tier map. The
`opencode` harness uses `format: opencode-agent-md` with symlinked global agents and
project copies; `deepseek-dsh` uses `format: dsh-agent-presets` with a manual, profile-global
bundle. Model IDs for the `reasoning` and `fast` tiers live only in this block.

| Mode | Mechanism |
|---|---|
| `--global` | compile, then for every `enabled_by_default` harness: **symlink** / **copy** its entry point to `global_path`, or print a **manual** paste note. |
| `--global --only id1,id2` | install only the named harnesses. |
| `--global --all` | include opt-in harnesses (Cline and the Roo modes; Cursor/Windsurf are manual but enabled by default). |
| `--list` | print the harness matrix (id, global path, delivery, strategy, installed status). |
| `--project <path>` | **Experimental:** compile the shared core into `<path>/.ai/core/`, copy root-level entry points to the project root, and remove those root-level duplicates from `.ai/core/` (their relative imports would otherwise resolve against the subdirectory). Compiles every entry point, rejects `--only`/`--all`, and does not merge into existing root files. |

`Distributable/` is gitignored and rebuilt on demand. `--global` generates only the entry
points for the harnesses being installed — `enabled_by_default` by default, or the ones
named by `--only` / `--all`. `--project` currently compiles every entry point. Flattened
duplication therefore scales with what you actually install, and never enters git history.

If you install globally **and** inject into the same project, Claude Code loads both the
global and project entry points, so the core appears twice in context. Prefer one
distribution model per project.

DeepSeek Harness reads `~/.dsh/AGENTS.md` and `~/.agents/AGENTS.md` as one user-global
group and deduplicates identical content, so both are linked to the same file without
double-loading; `~/.agents/` also serves the emerging cross-agent global standard.

## Subagents (OpenCode + DSH)

Roles are authored once in `Source/agents/*.md` as JSON frontmatter plus a Markdown
prompt. Frontmatter is harness-neutral: `id`, `name`, `description`, `when`, `mode`,
`tier`, `capabilities`, `delegates`, and optional `edit_paths`, `steps`, `color`, and
`order`. Model IDs live in `Source/harnesses.json` under each harness's
`subagents.models` tier map, never in a role file.

`compile.py` renders each role per harness:

- `Distributable/agents/opencode/<id>.md` — OpenCode agent Markdown. Capabilities become
  `permissions`; `delegate` becomes a `subagent` allowlist; `edit_paths` narrows a denied
  `edit` permission.
- `Distributable/agents/dsh/` — a patch-only DSH bundle that inserts `architect` and
  `worker` presets. The architect's `subagent` tool is pinned to the `worker` preset and
  the worker's `fast` model tier.
- `Distributable/_shared/subagent-routing.md` — the generated "when to use" table,
  embedded into the shared flattened `AGENTS.md` adapter used by OpenCode, DSH, Codex,
  `~/.agents`, and Cline.

Install:

- `./scripts/install.sh --global --only opencode` symlinks each agent into
  `~/.config/opencode/agents/`. Existing files are backed up before replacement, and
  reruns are idempotent. If `~/.config/opencode/opencode.jsonc` is absent, the installer
  creates it with `"default_agent": "architect"`; if it exists, the installer prints the
  line to add and never rewrites the file.
- `./scripts/install.sh --project <path>` copies agents into `<path>/.opencode/agents/`.
  Identical files are left alone; changed generated files are replaced with a
  timestamped backup.
- DSH presets are profile-global and manual. Run `--global` (or `make compile`), then
  install `Distributable/agents/dsh` through `plugin_manager` with a `link:` spec. The
  generated `agents/dsh/README.md` contains the exact steps.

Two roles ship now: `architect` (primary, reasoning tier, delegates to `worker`) and
`worker` (subagent, fast tier, no delegation). OpenCode enforces the architect's
`edit_paths` as permission exceptions; DSH's filesystem tool has no path-scoped permission
model, so the same restriction there is prompt-guarded. Claude Code subagent files are not
generated yet; the CLAUDE.md adapter keeps its existing Task-tool guidance.

## Requirements

- **Python 3.7+** (standard library only — no third-party packages). Used by `compile.py` and
  `validate.py`.
- `make` and `bash` for the `Makefile` / `install.sh` conveniences (the Python scripts run
  standalone).

## Setup at `~/.ai-core`

```bash
git clone https://github.com/RafaelKayumov/AIAgentCore.git ~/.ai-core
cd ~/.ai-core
./scripts/install.sh --list       # see the harness matrix
./scripts/install.sh --global     # compile + install enabled harnesses
# or restrict to a subset (compiles only those):
# ./scripts/install.sh --global --only codex,gemini-cli
# OpenCode also installs its subagents into ~/.config/opencode/agents/.
```

## Memory bank (`.ai/state/`)

Injected per project, controlled by `--memory-bank`:

- **`transient`** (default): only `ACTIVE_PLAN.md` + `HANDOFF_LOG.md` (gitignored).
- **`committed`**: also `PROJECT_CONTEXT.md` + `DECISIONS.md` (index) + `ADR-TEMPLATE.md` +
  a `decisions/` directory (committed).
- **`none`**: skip the memory bank entirely.

`install.sh --project` writes the transient-state `.gitignore` entries
(`.ai/state/ACTIVE_PLAN.md`, `.ai/state/HANDOFF_LOG*.md`) automatically and idempotently.

Content model:

- `PROJECT_CONTEXT.md` (committed, optional) — a *map*, not a log: architecture, entry
  points, tech stack, invariants. It grows with the project (no size limit) but changes
  only when the architecture changes.
- `DECISIONS.md` (committed, optional) — an index of **per-file ADRs**
  (`decisions/NNNN-slug.md`). Per-file ADRs are append-only and keep parallel work from
  conflicting.
- `ACTIVE_PLAN.md` (gitignored) — sole writer is the Architect.
- `HANDOFF_LOG.md` (gitignored) — `Recent Entries` is append-only; the header is updated
  in place. Parallel workers write `HANDOFF_LOG-<worker|session>.md`, and the Architect
  aggregates.

## Orchestration

- `Source/orchestration/model-routing-guide.md` — configure Architect/Worker model pairs.
- `Source/orchestration/handoff-ticket-schema.md` — strict ticket + status-block contract.

## Self-Reflection & Evolution

Friction events (corrections, repeated failures, new preferences) trigger a
`[SELF-REFLECTION]` block with a `Proposed Rule Diff` and four action options. Rule files
and preset repos are never modified or committed without explicit approval — see
`Source/workflows/evolve-rules.md`.

## Makefile targets

```text
make compile                 # compile all harnesses Source/ -> Distributable/
make install-global          # compile + install enabled harnesses
make install-global HARNESSES=codex,gemini-cli   # restrict to named ids
make list                    # print the harness matrix
make inject-to-project PROJECT=/path/to/project [MEMORY_BANK=transient]
make update                  # git pull --rebase + recompile + refresh harnesses
make validate                # compile (all) to a temp dir + schema/dedup/header checks
make clean                   # delete the local Distributable/
```

## Design principles

1. **No unimplemented TODOs** — every script, rule, template, and workflow is complete.
   Templates use explicit `<...>` slots where project-specific input is required.
2. **Deterministic build** — `compile.py` is stdlib-only, reproducible, and contains no rule prose.
3. **No hand duplication** — rules are authored once under `Source/`; every generated copy
   is derived on demand (and `Distributable/` is never committed), enforced per content
   strategy by `validate.py`.
4. **Never fabricate** — `UNKNOWN` over guesswork, `[ASSUMPTION]` over silent assumption.

## License

MIT — see [LICENSE](LICENSE).
