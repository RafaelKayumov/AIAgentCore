# Workflow: Evolve Rules

Goal: turn a friction event into a durable rule patch — gated by explicit human approval.

## Trigger
- A `[SELF-REFLECTION]` block was emitted for a concrete friction event.

## Steps
1. **Capture**: copy the `Observation`, `Target`, and `Proposed Rule Diff` from the reflection block.
2. **Localize**: choose the exact file — universal behavior → the ai-core repo's `Source/rules/`; project/domain → the project's `.ai/<domain>/` domain-rules directory (or your domain preset repo's `rules/`).
3. **Draft the diff**: a max-6-line `✅ DO / ❌ DON'T` snippet in RFC-2119 language.
4. **Present options** (MUST wait for the user):
   - `[1] Apply & Commit`
   - `[2] Apply Locally Only (No Commit)`
   - `[3] Reject`
   - `[4] Edit Rule`
5. **Apply** only the chosen option:
   - Apply & Commit: edit the rule, run the core compiler (`python3 scripts/compile.py` from the ai-core repo), then `git add` + `git commit` in the preset repo.
   - Apply Locally Only: edit the rule without any commit.
6. **Verify**: recompile and confirm the generated `Distributable/` (or the project's `.ai/core/`) reflects the change.

## Hard Gate
- MUST NEVER modify rule files or run `git commit`/`git push` on preset repos without explicit user approval.
- MUST NOT combine an "Apply & Commit" for rules with an unrelated code commit.
