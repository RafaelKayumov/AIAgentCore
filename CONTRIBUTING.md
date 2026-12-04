# Contributing

Thanks for helping improve ai-agent-core.

## Ground rules

- **`Source/` is the single source of truth.** Edit files there, never under
  `Distributable/` — that tree is generated and regenerated on every `make compile`.
- After editing `Source/`, run `make compile` to regenerate `Distributable/`.
- Run `make validate` before committing. It compiles a fresh tree into a temporary
  directory and validates the harness schema, headers, rule/handoff deduplication, and
  unresolved placeholders. It does not compare a committed `Distributable/` (that tree is
  gitignored).

## Commit messages

Use [Conventional Commits](https://www.conventionalcommits.org/) (`feat:`, `fix:`, `docs:`,
`refactor:`, `chore:`).

## Changing or adding a rule

1. Add or edit a numbered file in `Source/rules/` (e.g. `06-security.md`).
2. Give it a single `# Title` line and keep the body RFC-2119 (`MUST` / `SHOULD` /
   `MUST NOT`), terse, and paired with `✅ DO / ❌ DON'T` examples.
3. If it is a new numbered prefix, add its semantic XML wrapper tag to `RULE_WRAPPERS` in
   `scripts/compile.py` (the build fails loudly otherwise).
4. Run `make compile && make validate`.

`validate.py` derives the rule inventory from `Source/rules/`, so a new or renamed rule is
checked automatically — there is no hardcoded list to update.

## Changing or adding a subagent

1. Add or edit a role in `Source/agents/<id>.md`: JSON frontmatter followed by the prompt
   body. Keep the frontmatter harness-neutral (`id`, `name`, `description`, `when`,
   `mode`, `tier`, `capabilities`, `delegates`, optional `edit_paths`/`steps`/`color`/`order`).
2. Do not put model IDs or harness syntax in the role. Model routes belong in
   `Source/harnesses.json` under the harness's `subagents.models` tier map.
3. If the new role changes delegation, update the `delegates` lists so every reference
   resolves to an existing role.
4. Harness templates live in `Source/adapters/agents/`. The OpenCode template receives
   canonical capabilities; the DSH tool map is `Source/adapters/agents/dsh/tools.json`.
5. Run `make compile && make validate`. Validation re-renders every role per harness and
   fails if a generated file is stale, a placeholder is unresolved, or the routing table
   omits a role.

## License

By contributing, you agree your contributions are licensed under the
[MIT License](LICENSE).
