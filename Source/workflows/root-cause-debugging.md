# Workflow: Root-Cause Debugging

Goal: fix the actual cause, not the symptom. Strictly hypothesis-driven; no blind trial-and-error.

## Steps
1. **Capture**: record the exact error, the reproduction command, and the expected vs. actual result.
2. **Reproduce**: get a minimal, deterministic reproduction. If not reproducible, state `UNKNOWN` and ask.
3. **Hypothesize**: list candidate causes ranked by evidence, not by popularity.
4. **Falsify**: for each hypothesis, define a test/command that would prove or disprove it before editing code.
5. **Isolate**: narrow to the single root cause; confirm with one decisive piece of evidence.
6. **Fix**: apply the minimal change that addresses the root cause.
7. **Verify**: run the reproduction plus the full relevant test/lint suite.
8. **Record**: add an entry to `DECISIONS.md` if the fix revealed a non-obvious invariant; update `HANDOFF_LOG.md`.

## Rules
- MUST NOT edit code until a hypothesis is confirmed.
- MUST NOT change more than one variable at a time while isolating.
- MUST stop after 3 failed hypotheses and escalate with a summary and next options.

## Output
- `Cause`, `Evidence`, `Fix`, `Verification Result` — one line each.
