#!/usr/bin/env bash

set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
tmp_dir="$(mktemp -d)"
cleanup() {
  rm -rf "${tmp_dir}"
}
trap cleanup EXIT

awk '/^```xml$/ { capture=1; next } capture && /^```$/ { exit } capture { print }' \
  "${repo_root}/README.md" >"${tmp_dir}/documented.plist"
cmp "${repo_root}/launchagent/com.homebrew.upgrade.plist" "${tmp_dir}/documented.plist"

mkdir -p "${tmp_dir}/bin" "${tmp_dir}/home"
cat >"${tmp_dir}/bin/curl" <<'CURL'
#!/usr/bin/env bash
set -euo pipefail
printf '%s\n' "${*: -1}" >>"${TEST_DIR}/probes"
case "${NETWORK_SCENARIO}" in
  unavailable) exit 1 ;;
  api-unavailable)
    if [[ "${*: -1}" == https://formulae.brew.sh/* ]]; then
      exit 1
    fi
    ;;
  retry)
    if [[ ! -e "${TEST_DIR}/retried" ]]; then
      touch "${TEST_DIR}/retried"
      exit 1
    fi
    ;;
esac
exit 0
CURL
cat >"${tmp_dir}/bin/sleep" <<'SLEEP'
#!/usr/bin/env bash
set -euo pipefail
printf '%s\n' "$1" >>"${TEST_DIR}/sleeps"
SLEEP
cat >"${tmp_dir}/bin/brew" <<'BREW'
#!/usr/bin/env bash
set -euo pipefail
printf '%s\n' "$1" >>"${TEST_DIR}/brew-calls"
BREW
cat >"${tmp_dir}/bin/osascript" <<'OSASCRIPT'
#!/usr/bin/env bash
set -euo pipefail
cat >/dev/null
OSASCRIPT
cat >"${tmp_dir}/bin/msmtp" <<'MSMTP'
#!/usr/bin/env bash
exit 99
MSMTP
chmod +x "${tmp_dir}/bin/"*
touch "${tmp_dir}/msmtp.conf"
cat >"${tmp_dir}/config" <<EOF_CONFIG
BREW_PATH="${tmp_dir}/bin/brew"
HOMEBREW_LOG="${tmp_dir}/homebrew.log"
EOF_CONFIG

export TEST_DIR="${tmp_dir}"
export PATH="${tmp_dir}/bin:${PATH}"
export HOME="${tmp_dir}/home"

NETWORK_SCENARIO=retry "${repo_root}/brew-upgrade.sh" --config "${tmp_dir}/config" --wait-for-network
brew_calls="$(cat "${tmp_dir}/brew-calls")"
sleeps="$(cat "${tmp_dir}/sleeps")"
probes="$(cat "${tmp_dir}/probes")"
[[ "${brew_calls}" == $'update\nupgrade' ]]
[[ "${sleeps}" == 10 ]]
[[ "${probes}" == $'https://github.com\nhttps://github.com\nhttps://formulae.brew.sh/api/formula.json' ]]

: >"${tmp_dir}/brew-calls"
: >"${tmp_dir}/sleeps"
if NETWORK_SCENARIO=unavailable "${repo_root}/brew-upgrade.sh" --config "${tmp_dir}/config" --wait-for-network; then
  printf 'Expected network readiness failure\n' >&2
  exit 1
fi
[[ ! -s "${tmp_dir}/brew-calls" ]]
sleep_count="$(wc -l <"${tmp_dir}/sleeps")"
[[ "${sleep_count}" -eq 5 ]]
grep -Fq 'Error: Homebrew network endpoints unavailable' "${tmp_dir}/homebrew.log"

: >"${tmp_dir}/probes"
: >"${tmp_dir}/sleeps"
if NETWORK_SCENARIO=api-unavailable "${repo_root}/brew-upgrade.sh" --config "${tmp_dir}/config" --wait-for-network \
  --email-summary --email-to ops@example.org --email-from brew@example.org \
  --email-config "${tmp_dir}/msmtp.conf" --dry-run-email >"${tmp_dir}/email"; then
  printf 'Expected Homebrew API readiness failure\n' >&2
  exit 1
fi
[[ ! -s "${tmp_dir}/brew-calls" ]]
sleep_count="$(wc -l <"${tmp_dir}/sleeps")"
probe_count="$(wc -l <"${tmp_dir}/probes")"
[[ "${sleep_count}" -eq 5 && "${probe_count}" -eq 12 ]]
grep -Fq 'Error: Homebrew network endpoints unavailable after readiness retries: https://formulae.brew.sh/api/formula.json' "${tmp_dir}/email"
expected_host="$(/usr/sbin/scutil --get ComputerName 2>/dev/null || hostname -s)"
expected_host="${expected_host//$'\r'/ }"
expected_host="${expected_host//$'\n'/ }"
expected_host="${expected_host//\\/\\\\}"
expected_host="${expected_host//\"/\\\"}"
grep -Fq "From: \"${expected_host}\" <brew@example.org>" "${tmp_dir}/email"

: >"${tmp_dir}/probes"
NETWORK_SCENARIO=unavailable "${repo_root}/brew-upgrade.sh" --config "${tmp_dir}/config"
[[ ! -s "${tmp_dir}/probes" ]]
brew_calls="$(cat "${tmp_dir}/brew-calls")"
[[ "${brew_calls}" == $'update\nupgrade' ]]
NETWORK_SCENARIO=unavailable "${repo_root}/brew-upgrade.sh" --config "${tmp_dir}/config" \
  --email-summary --email-to ops@example.org --email-from brew@example.org \
  --email-from-name 'Custom Sender' --email-config "${tmp_dir}/msmtp.conf" --dry-run-email >"${tmp_dir}/email"
grep -Fq 'From: "Custom Sender" <brew@example.org>' "${tmp_dir}/email"
NETWORK_SCENARIO=unavailable "${repo_root}/brew-upgrade.sh" --config "${tmp_dir}/config" \
  --email-summary --email-to ops@example.org --email-from brew@example.org \
  --email-from-name 'Office, "Mac"\Desk' --email-config "${tmp_dir}/msmtp.conf" \
  --dry-run-email >"${tmp_dir}/email"
grep -Fq 'From: "Office, \"Mac\"\\Desk" <brew@example.org>' "${tmp_dir}/email"
NETWORK_SCENARIO=unavailable "${repo_root}/brew-upgrade.sh" --config "${tmp_dir}/config" \
  --email-summary --email-to ops@example.org --email-from brew@example.org \
  --email-from-name $'Office\r\nInjected: value' --email-config "${tmp_dir}/msmtp.conf" \
  --dry-run-email >"${tmp_dir}/email"
grep -Fq 'From: "Office  Injected: value" <brew@example.org>' "${tmp_dir}/email"
if grep -q '^Injected:' "${tmp_dir}/email"; then
  printf 'Unexpected injected email header\n' >&2
  exit 1
fi
for option in --email-to --email-from --email-subject-prefix; do
  NETWORK_SCENARIO=unavailable "${repo_root}/brew-upgrade.sh" --config "${tmp_dir}/config" \
    --email-summary --email-to ops@example.org --email-from brew@example.org \
    --email-config "${tmp_dir}/msmtp.conf" --dry-run-email \
    "${option}" $'value\r\nInjected: value' >"${tmp_dir}/email" 2>"${tmp_dir}/warning"
  [[ ! -s "${tmp_dir}/email" ]]
  grep -Fq 'contains a line break. Skipping email summary.' "${tmp_dir}/warning"
done
printf 'network readiness test passed\n'
