# Workflow: Task Decomposition

Goal: split a complex request into Worker-ready Atomic Task Tickets. Use a Tier-1 reasoning model.

## Inputs
- The user request (verbatim).
- `.ai/state/PROJECT_CONTEXT.md` and `.ai/state/ACTIVE_PLAN.md` (if present).

## Steps
1. **Clarify**: apply the Stop-and-Ask protocol for any ambiguity; ask 1–3 multiple-choice questions.
2. **Map impact**: list every file/module the change will touch; record why.
3. **Design interfaces**: write the exact signatures the Workers will implement.
4. **Order tickets**: dependency-first; no ticket depends on a later one.
5. **Emit tickets**: one `Atomic Task Ticket` per unit of work, each with `Verification Command` and `Acceptance Criteria`.
6. **Record plan**: write the ordered tickets into `.ai/state/ACTIVE_PLAN.md`.

## Ticket Sizing Rules
- MUST be completable by a fast model in a single bounded turn.
- MUST touch a single concern; split if a ticket spans unrelated files.
- MUST end each ticket with a runnable verification command.

## Output
- A numbered list of `<Ticket>` blocks plus the updated `ACTIVE_PLAN.md` content.
