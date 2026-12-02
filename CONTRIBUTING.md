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

## License

By contributing, you agree your contributions are licensed under the
[MIT License](LICENSE).
