# Model Routing Guide — Architect / Worker Pairs

Configure one **reasoning** model (Architect) and one **fast/cheap** model (Worker) per task type. Route by cost vs. reasoning depth, never by language.

## Why Split
- Reasoning models (R1/Pro, Opus, o3, QwQ) are best at design, RCA, decomposition — use them where a wrong decision is expensive.
- Fast models (Chat/Flash, Haiku, Qwen-Coder, Kimi) are best at mechanical, bounded edits — use them for ticket execution.

## Routing Table

> **Note:** model names below are examples and go stale quickly. For each provider choose
> the strongest available reasoning model for Tier-1 and the current cheapest fast model
> for Tier-2; the split (reasoning vs. mechanical) is what matters, not the exact names.

| Provider | Tier-1 Architect (Reasoning) | Tier-2 Worker (Fast) |
|---|---|---|
| DeepSeek | `deepseek-reasoner` (R1) / `deepseek-chat` (V3/Pro) | `deepseek-chat` (non-thinking) |
| Anthropic | Claude Opus / Sonnet | Claude Haiku |
| OpenAI | o3 / o1 | GPT-4o-mini / gpt-4.1-mini |
| Qwen | QwQ / Qwen-Max | Qwen-Coder (turbo) |
| Kimi | Kimi K2 | Kimi K2 (turbo / compact) |

## Default Routing Rules
- MUST route design, decomposition, and RCA to Tier-1.
- MUST route single-ticket, file-scoped edits to Tier-2.
- MUST NOT use Tier-1 to write boilerplate; the Architect plans, the Worker types.
- SHOULD batch independent tickets to the Worker in one turn when the tool supports it (Boomerang, subagents).

## Wiring Per Tool
- **Aider**: `aider --architect --model <reasoning> --editor-model <fast>`.
- **Claude Code**: run planning in the main context, delegate each ticket to a `Task` subagent (fast model).
- **Roo Code / Cline**: set Architect mode (reasoning) → emit tickets → Boomerang to Code mode (fast).
- **Manual**: copy-paste a ticket from the reasoning model's chat into a fast-model chat; paste the status block back.

## Cost Guardrails
- MUST set per-task model budgets; escalate to Tier-1 only when a ticket is `BLOCKED` for a non-trivial reason.
- SHOULD prefer the cheapest model that satisfies the ticket's acceptance criteria.
