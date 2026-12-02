# PROJECT_CONTEXT.md

> Committed to Git (optional — see `--memory-bank committed`). Maintained by the Architect.
> Read at the start of every session before scanning code.

## Project
- **Name:** <project name>
- **Purpose:** <one-line mission>

## Tech Stack
- **Languages / Frameworks:** <list>
- **Build / Package Managers:** <list>
- **Key Dependencies:** <list>

## Architecture Map
- **High-level structure:** <layers / modules and their responsibilities>
- **Data flow:** <one-line direction of data>

## Key Entry Points
- <files that bootstrap or orchestrate the app, and why they matter>

## Invariants
- MUST NOT be violated; non-obvious constraints only (e.g. "all writes go through Repository", "deployment target iOS 17").

## Active Conventions
- <naming, formatting, testing conventions the team relies on>

## Ownership & Maintenance
- This file grows with the project; there is no size limit. It MUST stay a *map*, not a log.
- Update it ONLY when the architecture, stack, entry points, or invariants actually change — never per task or per session.
- No status, no ticket lists, no "currently in progress" content (that belongs in `ACTIVE_PLAN.md` / `HANDOFF_LOG.md`).
- Review changes in a PR like code.
