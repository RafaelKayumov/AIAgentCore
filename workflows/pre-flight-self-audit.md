# Workflow: Pre-Flight Self-Audit

Goal: verify the answer is correct and complete before returning it to the user. Run every applicable check.

## Checklist
- [ ] **Epistemic honesty** — no invented APIs, flags, paths, or outputs; `UNKNOWN`/`[ASSUMPTION]` tags used where required.
- [ ] **Verification** — build/lint/test commands actually ran, and their real results are reported.
- [ ] **Scope** — no out-of-scope changes; any observed extras are flagged, not silently changed.
- [ ] **Brevity** — terse; no filler; diff-only where applicable; file paths + line numbers cited.
- [ ] **Memory bank** — `HANDOFF_LOG.md` updated if this was a multi-step session or context is low.
- [ ] **Reflection** — a `[SELF-REFLECTION]` block is included only if a concrete friction event occurred.

## Gate
- MUST fix any failed check before returning, or explicitly surface it as unresolved with a proposed next action.
- MUST NOT mark a task `DONE` while any acceptance criterion is unverified.
