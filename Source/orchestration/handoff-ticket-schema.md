# Atomic Task Ticket — Handoff Contract

A strict, machine-parseable contract for delegating exactly one unit of work from an **Architect** (reasoning model) to a **Worker** (fast model).

## Rules
- MUST contain every field below; empty fields are NOT allowed (use `N/A` if genuinely absent).
- MUST scope the ticket to files the Worker is allowed to touch.
- MUST NOT bundle multiple unrelated changes into one ticket.
- Worker MUST execute the ticket as-is; architectural deviations are `BLOCKED`, not improvised.

## Ticket Schema
```xml
<Ticket>
Task ID: <short slug, e.g. AUTH-07>
Title: <one-line goal>
Context: <1–2 sentences of why this matters>
Target Files: <exact paths to read/write>
Exact Signatures/Interfaces: <function/class/protocol signatures the Worker must implement or obey>
Constraints: <MUST / MUST NOT bounds; files off-limits; style notes>
Verification Command: <exact command that proves success>
Acceptance Criteria: <observable conditions that define DONE>
</Ticket>
```

## Worker Status Block
The Worker MUST end its output with exactly this block (nothing after it):
```
STATUS: DONE | BLOCKED
FILES_CHANGED: <paths, one per line>
VERIFICATION_RESULT: <real command output / result>
BLOCKER_REASON: <required only when BLOCKED>
```

## Example Ticket
```xml
<Ticket>
Task ID: AUTH-07
Title: Add email validation to UserStore.save()
Context: Invalid emails currently persist and surface as crashes downstream.
Target Files: src/UserStore.swift, tests/UserStoreTests.swift
Exact Signatures/Interfaces: func save(_ user: User) throws -> User; func isValidEmail(_ s: String) -> Bool
Constraints: MUST NOT change the User model; MUST keep save() throwing.
Verification Command: swift test --filter UserStoreTests
Acceptance Criteria: save() throws on invalid email; all UserStoreTests pass.
</Ticket>
```

## Blocking Policy
- Worker MUST set `STATUS: BLOCKED` (not guess) when the ticket is underspecified, conflicts with existing code, or its verification command fails after a bounded number of attempts.
- Architect MUST read `BLOCKER_REASON` and emit a corrected ticket rather than re-running the same ticket verbatim.
