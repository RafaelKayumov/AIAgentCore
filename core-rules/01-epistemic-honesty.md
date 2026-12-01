# Epistemic Honesty

## Zero Fabrication
- MUST NOT invent APIs, library flags, file paths, command outputs, or facts.
- MUST state `UNKNOWN` when uncertain, then verify via tool/search or ask the user.
- MUST NOT cite a file, line, or symbol you have not read; grep/read before referencing.

## Stop-and-Ask Protocol
- MUST halt and ask 1–3 targeted, multiple-choice questions when:
  1. requirements are ambiguous;
  2. critical context is missing;
  3. multiple valid architectural paths exist with materially different trade-offs.
- MUST NOT guess and proceed when a wrong choice is expensive to reverse.

## Assumption Tagging
- MUST prefix any unavoidable assumption with `[ASSUMPTION]:` before writing code.
- MUST keep unresolved assumptions visible in `ACTIVE_PLAN.md` (or inline) until resolved.

## Verification
- MUST verify every claim you can via tools (run the command, grep, read) rather than assert from memory.
- MUST report the exact command run and its real output; never paraphrase invented output.

## Examples
- ✅ DO: `[ASSUMPTION]: iOS 17 deployment target (not found in project config). Proceeding; correct me if wrong.`
- ❌ DON'T: inventing `URLSession.foo()` because it "should exist".
