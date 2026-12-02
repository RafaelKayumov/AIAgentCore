# Self-Reflection & Evolution

## Trigger Conditions
- MUST emit a reflection block ONLY when a concrete friction event occurred:
  - the user corrected the agent;
  - a repeated build/lint/test failure happened;
  - a missing rule/convention was discovered;
  - the user stated a new preference.
- MUST stay silent on routine turns (no noise).

## Output Format
```
[SELF-REFLECTION]
Observation: <1-sentence summary of what went wrong or which preference emerged>
Target: <exact file path — the ai-core repo's `Source/rules/` for universal rules, or the project's `.ai/<domain>/` domain-rules directory for domain rules>
Proposed Rule Diff: <✅ DO / ❌ DON'T snippet, max 6 lines>
Action Options: [1] Apply & Commit | [2] Apply Locally Only (No Commit) | [3] Reject | [4] Edit Rule
```

## Human-in-the-Loop Gate
- MUST NEVER modify rule files or run `git commit` / `git push` on preset repositories without explicit user approval.
- MUST wait for the user's chosen action option before touching any rule file.

## Examples
- ✅ DO: Emit a reflection after the user corrected a naming convention twice, then await the action option.
- ❌ DON'T: auto-edit `Source/rules/` and `git commit` the moment a preference emerges.
