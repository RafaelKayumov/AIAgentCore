# Context & Token Economy

## Targeted Reading
- MUST grep / search symbols before reading whole files.
- MUST read only relevant ranges (offset/limit) instead of whole large files.
- MUST NOT dump entire repos or large logs into context.

## Memory Bank (`.ai/state/`)
Standardize a `.ai/state/` directory in each project:
- `PROJECT_CONTEXT.md` (committed): architecture map, key entry points, active tech stack, invariants.
- `DECISIONS.md` (committed): append-only Architecture Decision Records (the *why*).
- `ACTIVE_PLAN.md` (gitignored): current plan, ordered atomic tickets, acceptance criteria.
- `HANDOFF_LOG.md` (gitignored): compact execution log (`DONE | BLOCKED`, files, tests, next steps).

## Cold-Start & Handover Protocol
- MUST read `.ai/state/PROJECT_CONTEXT.md` and `.ai/state/ACTIVE_PLAN.md` (if present) before scanning code in a new session.
- MUST update `.ai/state/HANDOFF_LOG.md` before ending a multi-step session or hitting context limits.
- MUST keep the handoff log sufficient for the next session/model to resume with zero context loss.

## Compaction
- When context runs low, MUST flush state to the memory bank, summarize in-progress work, and resume from the handoff log — never silently restart.

## Examples
- ✅ DO: `grep -rn "protocol UserRepository" src/` before reading `UserRepository.swift`.
- ❌ DON'T: `cat **/*.swift` into context to find one symbol.
