# ai-agent-core

A universal, language-agnostic **AI agent core & orchestration preset**: behavioral
rules, cognitive guardrails, context-management protocols, a persistent memory bank,
self-reflection rules, and multi-agent orchestration workflows. Designed to live at
`~/.ai-core` and be installed globally, or injected into any project alongside
domain-specific presets (such as `ios-project-preset`).

## Philosophy

- **Single Source of Truth (SSOT).** Every rule, contract, and template is authored
  exactly once under `Source/`. The consumable product under `Distributable/` is fully
  generated — never hand-edited, never duplicated by hand.
- **Reference, don't duplicate.** Tool entry points are thin adapters that reference one
  shared rule body, instead of embedding copies. Harnesses that don't follow references get
  a *flattened* (generated, self-contained) copy instead. A `make validate` gate enforces
  the invariant per content strategy.
- **Universal model compatibility.** Compiled prompts use clean Markdown + semantic XML
  wrappers so they parse reliably across Claude, GPT, DeepSeek, Qwen, Kimi, and
  open-weight models.
- **Token efficiency.** RFC-2119 directives (`MUST`, `MUST NOT`, `SHOULD`) with
  `✅ DO / ❌ DON'T` examples. Zero conversational filler.
- **Architect / Worker split.** A reasoning model plans and emits Atomic Task Tickets; a
  fast/cheap model executes them.
- **Human-in-the-loop evolution.** Friction events produce `[SELF-REFLECTION]` blocks that
  propose rule patches — never auto-applied or committed without approval.

## Repository layout — Source vs Distributable

- **`Source/`** is the source of truth we *maintain* when evolving this preset.
- **`Distributable/`** is the generated *product* designed to be injected and used by
  agents. Regenerate it; never edit it.

```text
ai-agent-core/
├── README.md
├── Makefile
├── .gitignore
├── .gitattributes                 # Distributable/** linguist-generated=true
├── scripts/
│   ├── compile.py                 # Source/ -> Distributable/ (stdlib, deterministic)
│   ├── harnesses.py               # reads harnesses.json for list / install
│   ├── validate.py                # schema + dedup + header integrity checks
│   └── install.sh                 # --global | --list | --project | --update
├── Source/                        # SOURCE OF TRUTH — hand-maintained
│   ├── harnesses.json             # harness matrix: paths, delivery, content strategy
│   ├── rules/                     # 00..05 universal rules
│   ├── fragments/precedence.md    # precedence block (single source)
│   ├── orchestration/
│   │   ├── model-routing-guide.md
│   │   └── handoff-ticket-schema.md   # single source of the ticket/status contract
│   ├── memory-bank/               # PROJECT_CONTEXT, DECISIONS (index), ADR-TEMPLATE, ACTIVE_PLAN, HANDOFF_LOG
│   ├── workflows/                 # task-decomposition, root-cause-debugging, evolve-rules, pre-flight audit
│   └── adapters/                  # thin tool deltas (the ONLY tool-specific content)
│       ├── agents.part            # -> AGENTS.md (OpenCode, Codex, DSH, ~/.agents)
│       ├── claude.part            # -> CLAUDE.md
│       ├── gemini.part            # -> GEMINI.md
│       ├── qwen.part              # -> QWEN.md
│       ├── cursor.part            # -> .cursorrules
│       ├── windsurf.part          # -> .windsurfrules
│       ├── architect-mode.part    # -> roo-cline/architect-mode.md
│       └── code-worker-mode.part  # -> roo-cline/code-worker-mode.md
└── Distributable/                 # PRODUCT — generated, DO NOT EDIT
    ├── _shared/
    │   ├── universal-core.md      # the one canonical rule body (precedence + all rules)
    │   ├── handoff-contract.md    # the one canonical ticket/status contract
    │   └── model-routing-guide.md # Architect/Worker routing reference
    ├── AGENTS.md                  # thin adapter -> references _shared/
    ├── CLAUDE.md                  # thin adapter -> references _shared/ + Task routing
    ├── .cursorrules
    ├── .windsurfrules
    └── roo-cline/
        ├── architect-mode.md
        └── code-worker-mode.md
```

## Harness registry (`Source/harnesses.json`)

Every supported harness — its global path, project path, delivery mode, and content
strategy — is declared in `Source/harnesses.json`, the single source of truth consumed by
`compile.py`, `scripts/harnesses.py`, and `validate.py`. Two content strategies exist:

- **`thin_reference`** — the entry point points at `_shared/universal-core.md` (one copy,
  no duplication). Used where the harness follows file references (Claude Code).
- **`flattened`** — the entry point embeds the shared bodies inline, for harnesses that
  treat references as literal text (DSH, Codex, OpenCode, Cursor, …). These are *generated*
  copies of the same canonical body; `validate.py` asserts they embed each rule exactly once
  and that thin targets embed it zero times.

| Mode | Mechanism |
|---|---|
| `--global` | compile, then for every `enabled_by_default` harness: **symlink** / **copy** its entry point to `global_path`, or print a **manual** paste note. |
| `--global --only id1,id2` | install only the named harnesses. |
| `--global --all` | include opt-in harnesses (Cursor/Windsurf/Cline/Roo modes are manual). |
| `--list` | print the harness matrix (id, global path, delivery, strategy, installed status). |
| `--project <path>` | inject compiled adapters + `_shared/` into `<path>/.ai/core/` and copy root-level entry points to the project root. |

DeepSeek Harness reads `~/.dsh/AGENTS.md` and `~/.agents/AGENTS.md` as one user-global
group and deduplicates identical content, so both are linked to the same file without
double-loading; `~/.agents/` also serves the emerging cross-agent global standard.

## Requirements

- **Python 3.7+** (standard library only — no third-party packages). Used by `compile.py` and
  `validate.py`.
- `make` and `bash` for the `Makefile` / `install.sh` conveniences (the Python scripts run
  standalone).

## Setup at `~/.ai-core`

```bash
git clone <your-remote> ~/.ai-core
cd ~/.ai-core
make compile                      # populate Distributable/
./scripts/install.sh --list       # see the harness matrix
./scripts/install.sh --global     # install enabled harnesses
# or restrict to a subset:
# ./scripts/install.sh --global --only codex,gemini-cli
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
- `HANDOFF_LOG.md` (gitignored) — append-only; parallel workers write
  `HANDOFF_LOG-<worker|session>.md`, and the Architect aggregates.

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
make compile                 # Source/ -> Distributable/
make install-global          # compile + install enabled harnesses
make install-global HARNESSES=codex,gemini-cli   # restrict to named ids
make list                    # print the harness matrix
make inject-to-project PROJECT=/path/to/project [MEMORY_BANK=transient]
make update                  # git pull --rebase + recompile + refresh harnesses
make validate                # compile + schema/dedup/header checks + drift check
make clean                   # delete Distributable/
```

## Design principles

1. **Zero placeholders** — every script, rule, template, and workflow is complete and executable.
2. **Deterministic build** — `compile.py` is stdlib-only, reproducible, and contains no rule prose.
3. **No duplication** — one authored copy under `Source/`, generated copies under
   `Distributable/`, enforced per content strategy by `validate.py`.
4. **Never fabricate** — `UNKNOWN` over guesswork, `[ASSUMPTION]` over silent assumption.

## License

MIT — see [LICENSE](LICENSE).
