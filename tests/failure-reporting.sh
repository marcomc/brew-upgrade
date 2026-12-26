#!/usr/bin/env bash

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"

fail() {
  printf 'FAIL: %s\n' "$1" >&2
  exit 1
}

assert_file_contains() {
  local file
  local needle

  file="$1"
  needle="$2"

  if ! grep -Fq -- "${needle}" "${file}"; then
    printf 'Expected to find:\n%s\n\nActual file %s:\n' "${needle}" "${file}" >&2
    sed -n '1,240p' "${file}" >&2
    fail "missing expected text"
  fi
}

assert_text_contains() {
  local text
  local needle

  text="$1"
  needle="$2"

  if [[ "${text}" != *"${needle}"* ]]; then
    printf 'Expected text to contain:\n%s\n\nActual text:\n%s\n' "${needle}" "${text}" >&2
    fail "missing expected text"
  fi
}

assert_text_not_contains() {
  local text
  local needle

  text="$1"
  needle="$2"

  if [[ "${text}" == *"${needle}"* ]]; then
    printf 'Expected text not to contain:\n%s\n\nActual text:\n%s\n' "${needle}" "${text}" >&2
    fail "found unexpected text"
  fi
}

TMPDIR="$(mktemp -d)"
cleanup() {
  rm -rf "${TMPDIR}"
}
trap cleanup EXIT

mkdir -p "${TMPDIR}/bin"
mkdir -p "${TMPDIR}/home"

cat >"${TMPDIR}/bin/brew" <<'BREW'
#!/usr/bin/env bash

set -euo pipefail

case "${1:-}" in
  update)
    printf '%s\n' '==> Updating Homebrew...'
    if [[ "${FAKE_BREW_SCENARIO:-}" == "update-warning-upgrade-silent-failure" ]]; then
      printf '%s\n' 'Warning: update warning from successful update' >&2
    fi
    exit 0
    ;;
  upgrade)
    if [[ "${FAKE_BREW_SCENARIO:-}" == "update-warning-upgrade-silent-failure" ]]; then
      exit 43
    fi
    printf '%s\n' '==> Upgrading firefox'
    printf '%s\n' "Error: Download failed on Cask 'firefox' with message: Download failed: https://example.invalid/Firefox.dmg" >&2
    printf '%s\n' 'curl: (92) HTTP/2 stream 1 was not closed cleanly: PROTOCOL_ERROR (err 1)' >&2
    for index in 01 02 03 04 05 06 07 08 09 10 11; do
      printf 'Cask verified-%s\n' "${index}" >&2
    done
    printf '%s\n' 'rmdir: /Library/Security/SecurityAgentPlugins: Operation not permitted' >&2
    exit 42
    ;;
  *)
    printf 'unexpected brew command: %s\n' "$*" >&2
    exit 99
    ;;
esac
BREW
chmod +x "${TMPDIR}/bin/brew"

cat >"${TMPDIR}/bin/osascript" <<'OSASCRIPT'
#!/usr/bin/env bash

set -euo pipefail

printf '%s\n' "$*" >>"${TEST_OSASCRIPT_LOG:?}"
cat >/dev/null
OSASCRIPT
chmod +x "${TMPDIR}/bin/osascript"

cat >"${TMPDIR}/bin/msmtp" <<'MSMTP'
#!/usr/bin/env bash

set -euo pipefail

cat >/dev/null
MSMTP
chmod +x "${TMPDIR}/bin/msmtp"

cat >"${TMPDIR}/config" <<EOF_CONFIG
BREW_PATH="${TMPDIR}/bin/brew"
HOMEBREW_LOG="${TMPDIR}/homebrew.log"
EMAIL_TO="ops@example.org"
EMAIL_FROM="brew-upgrade@example.org"
EMAIL_FROM_NAME="\$(touch "${TMPDIR}/config-eval-pwned")"
EMAIL_SUBJECT_PREFIX="\$HOME_BACKUP \${HOME}/subject \$USER_NAME \${USER}/suffix"
EMAIL_CONFIG="\$HOME/msmtp.conf"
EOF_CONFIG
touch "${TMPDIR}/home/msmtp.conf"

export TEST_OSASCRIPT_LOG="${TMPDIR}/osascript.log"

set +e
PATH="${TMPDIR}/bin:${PATH}" HOME="${TMPDIR}/home" USER="config-user" "${REPO_ROOT}/brew-upgrade.sh" \
  --config "${TMPDIR}/config" \
  --greedy \
  --email-summary \
  --dry-run-email >"${TMPDIR}/stdout" 2>"${TMPDIR}/stderr"
status=$?
set -e

if [[ "${status}" -ne 42 ]]; then
  sed -n '1,240p' "${TMPDIR}/stdout" >&2
  sed -n '1,240p' "${TMPDIR}/stderr" >&2
  fail "expected brew-upgrade to exit with fake brew status 42, got ${status}"
fi

if [[ -e "${TMPDIR}/config-eval-pwned" ]]; then
  fail "config parser executed shell syntax"
fi

literal_from_marker="From: \"\$(touch \\\""
assert_file_contains "${TMPDIR}/stdout" "${literal_from_marker}"
assert_file_contains "${TMPDIR}/stdout" "Subject: \$HOME_BACKUP ${TMPDIR}/home/subject \$USER_NAME config-user/suffix"
expected_host="$(/usr/sbin/scutil --get ComputerName 2>/dev/null || hostname -s)"
assert_file_contains "${TMPDIR}/stdout" "on ${expected_host}"
assert_file_contains "${TMPDIR}/stdout" "Failure Details:"
assert_file_contains "${TMPDIR}/stdout" "Exit Code: 42"
assert_file_contains "${TMPDIR}/stdout" "Actionable Errors:"
assert_file_contains "${TMPDIR}/stdout" "- Error: Download failed on Cask 'firefox'"
assert_file_contains "${TMPDIR}/stdout" "- curl: (92) HTTP/2 stream 1 was not closed cleanly"
assert_file_contains "${TMPDIR}/stdout" "Stderr Tail:"
assert_file_contains "${TMPDIR}/stdout" "- rmdir: /Library/Security/SecurityAgentPlugins: Operation not permitted"

actionable_block="$(awk '/^Actionable Errors:/{flag=1; next} /^Stderr Tail:/{flag=0} flag { print }' "${TMPDIR}/stdout")"
assert_text_not_contains "${actionable_block}" "rmdir: /Library/Security/SecurityAgentPlugins"

notification_text="$(cat "${TEST_OSASCRIPT_LOG}")"
assert_text_contains "${notification_text}" "Homebrew upgrade failed: Error: Download failed on Cask 'firefox'"
assert_text_not_contains "${notification_text}" "Homebrew upgrade failed: rmdir:"

: >"${TEST_OSASCRIPT_LOG}"

set +e
PATH="${TMPDIR}/bin:${PATH}" HOME="${TMPDIR}/home" USER="config-user" FAKE_BREW_SCENARIO="update-warning-upgrade-silent-failure" "${REPO_ROOT}/brew-upgrade.sh" \
  --config "${TMPDIR}/config" \
  --greedy \
  --email-summary \
  --dry-run-email >"${TMPDIR}/stdout" 2>"${TMPDIR}/stderr"
status=$?
set -e

if [[ "${status}" -ne 43 ]]; then
  sed -n '1,240p' "${TMPDIR}/stdout" >&2
  sed -n '1,240p' "${TMPDIR}/stderr" >&2
  fail "expected silent upgrade failure to exit with fake brew status 43, got ${status}"
fi

assert_file_contains "${TMPDIR}/stdout" "Failure Details:"
assert_file_contains "${TMPDIR}/stdout" "Exit Code: 43"
assert_file_contains "${TMPDIR}/stdout" "No Homebrew stderr details were captured."
stdout_text="$(cat "${TMPDIR}/stdout")"
assert_text_not_contains "${stdout_text}" "update warning from successful update"

notification_text="$(cat "${TEST_OSASCRIPT_LOG}")"
assert_text_contains "${notification_text}" "Homebrew upgrade failed: Check the email summary or log for details."
assert_text_not_contains "${notification_text}" "update warning from successful update"

printf 'failure reporting test passed\n'
