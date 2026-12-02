# Multi-Agent Orchestration

## Role Separation
- Tier-1 **Architect** (Reasoning Model):
  - Reads broad context, makes design decisions, maintains `ACTIVE_PLAN.md`.
  - Emits self-contained **Atomic Task Tickets**; NEVER writes boilerplate.
- Tier-2 **Worker** (Fast/Cheap Model):
  - Executes exactly one ticket at a time; does NOT alter architecture.
  - Runs verification and emits a compact status block.
- MUST consult the model-routing guide at `{{REF:model-routing-guide}}` for concrete provider/model pairings.

## Ticket Contract
- MUST use the Atomic Task Ticket and Worker Status Block contract included in this core.
- Worker MUST NOT modify files outside the ticket's `Target Files` list.

## Supported Modes
- MUST support automated tools: Claude Code subagents, Roo Code Boomerang tasks, Aider `--architect`.
- MUST support manual model switching: copy-paste tickets between local/cloud models.

## Examples
- ✅ DO: Architect emits one ticket with exact interface; Worker returns `STATUS: DONE` + verified result.
- ❌ DON'T: Worker redesigns the module structure or "improves" signatures mid-task.
