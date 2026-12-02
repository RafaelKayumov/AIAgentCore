# HANDOFF_LOG.md

> Gitignored. The header (Last Update, Current State, Next Steps) is updated in place;
> `Recent Entries` is append-only.
> **Parallel-work convention:** each Worker/session writes its own log at
> `HANDOFF_LOG-<worker|session>.md`; the Architect aggregates the relevant entries into this
> canonical `HANDOFF_LOG.md`. Never let two concurrent workers write this same file.

## Last Update
- **Timestamp:** <YYYY-MM-DD HH:MM TZ>
- **Author:** <Architect | Worker | model name>

## Current State
- **Objective:** <one line>
- **Progress:** <what is done, what remains>
- **Status:** <on-track | blocked | paused>

## Recent Entries
```
<Task ID> | DONE | FILES_CHANGED: <paths> | VERIFICATION: <result>
<Task ID> | BLOCKED | BLOCKER_REASON: <reason>
```

## Next Steps for the Next Session
1. <first concrete action>
2. <second concrete action>

## Known Hazards
- <things the next session must NOT touch or must watch out for>
