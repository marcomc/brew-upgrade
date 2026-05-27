# AGENTS Instructions

## Bash Script Changes

- Always run `shellcheck --enable=all` on every modified bash script before finishing.
- Fix all `shellcheck` findings directly in code.
- Do not silence findings with `# shellcheck disable=...` unless explicitly requested by the user.
- When changing config parsing, treat config values as data. Do not use `eval`
  or `source`; preserve any documented variable expansion explicitly and add a
  regression proving command substitution remains inert.

## Markdown Changes

- Always run `markdownlint --fix` for modified Markdown files.
- Re-run `markdownlint` after fixing to confirm zero remaining issues.
- Line-length (`MD013`) is intentionally disabled in this repository config.
- Do not introduce personal paths or identifiers (email, home directories, etc.) into documentation; the only exception is referencing GitHub handles or URLs in copyright statements.
