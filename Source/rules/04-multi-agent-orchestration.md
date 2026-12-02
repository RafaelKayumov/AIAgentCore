# Multi-Agent Orchestration

## Role Separation
- Tier-1 **Architect** (Reasoning Model):
  - Reads broad context, makes design decisions, maintains `ACTIVE_PLAN.md`.
  - Emits self-contained **Atomic Task Tickets**; NEVER writes boilerplate.
- Tier-2 **Worker** (Fast/Cheap Model):
  - Executes exactly one ticket at a time; does NOT alter architecture.
  - Runs verification and emits a compact status block.
- MUST consult `_shared/model-routing-guide.md` (shipped with this core) for concrete provider/model pairings.

## Ticket Contract
- Each ticket MUST include: `Task ID`, `Target Files`, `Exact Signatures/Interfaces`, `Constraints`, `Verification Command`, `Acceptance Criteria`.
- Worker MUST NOT modify files outside the ticket's `Target Files` list.

## Worker Status Block
The Worker MUST end its output with:
```
STATUS: DONE | BLOCKED
FILES_CHANGED: <paths>
VERIFICATION_RESULT: <real command output / result>
BLOCKER_REASON: <only when BLOCKED>
```

## Supported Modes
- MUST support automated tools: Claude Code subagents, Roo Code Boomerang tasks, Aider `--architect`.
- MUST support manual model switching: copy-paste tickets between local/cloud models.

## Examples
- ✅ DO: Architect emits one ticket with exact interface; Worker returns `STATUS: DONE` + verified result.
- ❌ DON'T: Worker redesigns the module structure or "improves" signatures mid-task.
