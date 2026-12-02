# DECISIONS.md — Architecture Decision Record Index

> Committed to Git (optional — see `--memory-bank committed`). Append-only.
> This file is an INDEX / table of contents. The decisions themselves are per-file ADRs.

## How it works
- Each decision is its own file: `decisions/NNNN-slug.md` (see `decisions/ADR-TEMPLATE.md`).
- To record a decision: create the file, then append one row to the index below.
- Never edit or delete a past ADR. To change a decision, add a new ADR and mark the old one `Superseded`.

## Index

| ID | Date | Title |
|---|---|---|
| ADR-0001 | YYYY-MM-DD | <one-line title> |

## Rules
- One ADR per significant, non-obvious decision. If a future maintainer would not be confused without it, it is NOT an ADR.
- Append-only: supersede by adding, never by rewriting history.
- Per-file ADRs keep parallel work from conflicting (different files, not one shared file).
