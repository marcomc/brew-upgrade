# Changelog

All notable changes to this project will be documented in this file.

## [0.4.2] - 2026-12-26

### Fixed

- Scheduled runs now wait for GitHub and the Homebrew formula API before
  updating, with bounded retries and a failure summary if either remains
  unavailable. Manual runs can opt in with `--wait-for-network`.
- Run the LaunchAgent at login to cover missed daily runs, and retain launchd
  output in log files for troubleshooting.
- Use the macOS ComputerName for the default email display name and subject,
  with a short hostname fallback. Quote and escape sender display names in
  email headers.

## [0.4.1] - 2026-05-27 - Regression test for failure summaries

### Added

- Added a regression test for failure summaries where an actionable Homebrew
  error is followed by less useful stderr cleanup noise.

### Changed

- Failure emails now include the Homebrew exit code, separate actionable
  `Error:` lines from the raw stderr tail, and keep the tail for context.
- Failure notifications now prefer the latest actionable Homebrew `Error:`
  line instead of the final stderr line.
- Failure details now use stderr from the Homebrew command that failed instead
  of carrying over warnings from an earlier successful command.
- Summary emails can now set an explicit `EMAIL_FROM` address, useful for Gmail
  plus aliases that are accepted by the configured account.
- README troubleshooting guidance now explains how to read the failure report
  sections and how to run regression tests.

### Fixed

- Config values are now parsed as data instead of evaluated as shell, while
  preserving documented `$HOME` and `$USER` expansion.

## [0.4.0] - 2026-03-12

### Added

- `--dry-run` is now a documented first-class CLI flag. It runs `brew update`
  followed by `brew upgrade --dry-run`, prints the pending upgrades to stdout,
  and exits without installing anything.
- `--info <package>` inspects a formula or cask and prints its description,
  the files or install artifacts Homebrew would install, and best-effort
  changelog details since the currently installed version when release notes
  are discoverable.

### Changed

- Dry-run mode now builds a dry-run-specific summary and notification text so
  the script no longer reports a successful install when nothing was installed.
- `--info` resolves formula metadata from bottle archives and cask metadata
  from declared artifacts, while changelog lookup now attempts GitHub release
  notes when the package metadata points to a GitHub repository.
- `brew-upgrade.sh` now reports the new release version, `0.4.0`.

## [0.3.3] - 2026-03-02

### Added

- `msmtp-gmail-oauth2-token.sh`: Keychain-backed OAuth helper that exchanges a
  stored refresh token for a Gmail access token so `msmtp` can reload without
  unlocking Bitwarden.
- `make token-helper-install`: installs the helper to `~/.local/bin`, prompts
  for the Keychain account email, and writes `~/.local/etc/msmtp-gmail-oauth2-token.env`
  so the helper consistently reads the right entry.
- README sections covering Gmail OAuth now document the Keychain workflow,
  helper install, token refresh command (`oauth2l … | jq -r '.refresh_token'`),
  and msmtp transport test.

### Changed

- README now references placeholder emails (`your.email@example.com`) and
  avoids user-specific identifiers, while AGENTS.md explicitly forbids personal
  data in documentation (GitHub references are still allowed).
- `make token-helper-install` prints both the helper path and the env file path
  that stores the Keychain account info.

## [0.3.2] - 2026-02-24

### Fixed

- LaunchAgent now sets `EnvironmentVariables` with `PATH` including
  `/opt/homebrew/bin` so that `msmtp` and other Homebrew-installed tools
  (e.g. `bw`, `jq`) are found at runtime. Without this, `msmtp` was silently
  skipped and no summary email was sent when the job ran via launchd.

### Added

- `launchagent/com.homebrew.upgrade.plist`: LaunchAgent template with `__HOME__`
  placeholder and correct `EnvironmentVariables/PATH`.
- `make launchagent-install`: expands `__HOME__`, writes the plist to
  `~/Library/LaunchAgents/`, and bootstraps the agent. Safe to re-run.
- `make launchagent-uninstall`: unloads and removes the installed plist.

### Changed

- README LaunchAgent section rewritten: explains the PATH requirement, documents
  `make launchagent-install` / `make launchagent-uninstall`, and shows the
  template with `EnvironmentVariables`.

## [0.3.1] - 2026-02-19

### Added (CLI)

- `--version` flag to print the script version and exit.

### Verified

- `--help` usage output is available and up to date.

## [0.3.0] - 2026-02-19

### Added (Config)

- User configuration file support via `~/.brew-upgrade.conf`.
- New `--config <path>` option to load an alternate config file.
- Repository sample config: `.brew-upgrade.conf.example`.
- `make install` now seeds `~/.brew-upgrade.conf` from sample when missing.

### Changed (Config)

- Script constants can now be sourced from config (`HOMEBREW_LOG`, `BREW_PATH`,
  `EMAIL_TO`, `EMAIL_FROM_NAME`, `EMAIL_SUBJECT_PREFIX`, `EMAIL_CONFIG`).
- Defaults in repository are now generic (no personal values).
- Email recipient can be set in config and overridden on CLI (`--email-to`).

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

### Added (Initial Release)

- Initial project scaffold for `brew-upgrade`.
- Imported existing `brew-upgrade.sh` script from local machine setup.
- Added README with usage, requirements, and launchd notes.
- Added Makefile with install/uninstall targets.
- Added repository support files for publishing (`AGENTS.md`, `.markdownlint.json`,
  `.gitignore`).
