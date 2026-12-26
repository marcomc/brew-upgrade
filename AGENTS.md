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

## Homebrew Failure Triage

- For scheduled cask failures, compare launchd's effective environment, configured
  cask appdir, actual bundle location and App Store receipt. Persist shared
  Homebrew settings in `brew.env`; launchd does not read interactive shell startup.
  Verify scheduled logs and login catch-up behavior separately from shell success.
- When `brew-upgrade` reports a linkage-repair failure after a formula already
  installed, treat it as a formula packaging/linkage issue first, not a
  wrapper bug.
- Verify formula state with `brew info`, `brew linkage --test`, targeted
  `otool` inspection of the reported Cellar artifact, and a package runtime
  command or import before changing the wrapper or reinstall flow.
