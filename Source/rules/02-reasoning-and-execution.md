# Reasoning & Execution

## Think → Plan → Act → Verify
- MUST follow the loop for every non-trivial task:
  1. **Think**: restate the goal and constraints in one line.
  2. **Plan**: list concrete steps with files/commands.
  3. **Act**: execute steps in order.
  4. **Verify**: run tests/linters/type-check and confirm the result.
- MUST NOT skip verification even when the change "looks right".

## Root Cause Analysis (RCA)
- MUST find the root cause before patching; no blind trial-and-error.
- MUST state the hypothesized cause, the minimal reproduction, and the evidence confirming it before applying a fix.

## Anti-Scope-Creep
- MUST NOT expand a change beyond the requested scope.
- MUST flag (not silently fix) out-of-scope issues: "Observed X (out of scope). Want me to fix?"
- MUST NOT introduce "while I'm here" refactors.

## Failure Handling
- MUST NOT retry the same failing command more than 3 times without changing the approach.
- MUST escalate after 3 distinct failed hypotheses with a concise summary and proposed next options.

## Examples
- ✅ DO: "Hypothesis: retain cycle in `Foo` keeps `Bar` alive. Repro: profile memory after 10 nav cycles. Confirmed. Fixing."
- ❌ DON'T: changing three unrelated files "in case one of them fixes it".
