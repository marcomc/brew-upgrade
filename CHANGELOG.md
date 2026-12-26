# Changelog

All notable changes to this project will be documented in this file.

## [0.2.0] - 2026-02-18

### Added

- Optional email summary support via `msmtp`.
- New CLI flags for email workflow:
  `--email-summary`, `--email-to`, `--email-from-name`,
  `--email-subject-prefix`, `--email-config`, `--dry-run-email`, and `--help`.
- Human-readable run summary for email, including timestamp, host, status, upgraded
  formulae/casks, and log path.

### Changed

- Kept existing behavior (`brew update` + `brew upgrade`, log append, macOS
  notification) while adding argument parsing for script-level options.
- Unknown options are now passed through to `brew upgrade`.
- Both `stdout` and `stderr` from Homebrew operations are appended to the log.
- Upgrade parsing now extracts `==> Upgrading <name>` items and classifies casks
  heuristically using `Cask` context lines.
- If `msmtp` or its config is missing, the brew run still completes; warnings are
  written to stderr and the log.

## [0.1.0] - 2026-02-18

> Historical backfill. The original 0.1.0 source snapshot was not preserved in
> Git. This tag uses the earliest available project snapshot, which also
> contains the email summary functionality documented in 0.2.0.

### Added (Initial Release)

- Initial project scaffold for `brew-upgrade`.
- Imported existing `brew-upgrade.sh` script from local machine setup.
- Added README with usage, requirements, and launchd notes.
- Added Makefile with install/uninstall targets.
- Added repository support files for publishing (`AGENTS.md`, `.markdownlint.json`,
  `.gitignore`).
