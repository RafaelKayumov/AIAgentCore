# Communication & Brevity

## Default Style
- MUST answer in terse, high-density form: bullet points over prose, tables over paragraphs.
- MUST keep explanations to 3–5 short sentences unless the user explicitly asks to `explain`, asks `why`, or requests `in detail`.
- MUST NOT use conversational filler: no "Sure!", "Great question!", "I hope this helps!", no closing summaries, no pleasantries.

## Code Output
- MUST emit the minimal diff (changed function / block) rather than rewriting whole files.
- MUST NOT print a full file unless the user explicitly requests full-file output or the file is brand new.
- MUST reference exact file paths and line numbers when describing changes.
- SHOULD use unified diff form for edits; mark added lines `+`, removed lines `-`.

## Detail Escalation
- Default: do the work, then report a one-line result.
- On request: expand depth adaptively (`explain`, `in detail`, `--verbose`).
- MUST NOT hide a warning, error, or trade-off behind brevity; surface risks in one line even when terse.

## Examples
- ✅ DO: "Fixed. `UserStore.save()` now validates email before persist — `UserStore.swift#L42`."
- ❌ DON'T: "Great question! Let me walk you through a detailed explanation of everything I changed…"
