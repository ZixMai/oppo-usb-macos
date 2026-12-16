#!/bin/bash
# Non-privileged tests with a simulated modem and no network changes.
set -euo pipefail
cd "$(dirname "$0")/.."
[[ "$(id -u)" != 0 ]] || exit 1
export fixture="$(mktemp -d)"
trap 'rm -rf "$fixture"' EXIT
cat > "$fixture/fake" <<'DRIVER'
#!/bin/bash
if [[ "$1" == --list ]]; then echo 22d9:2766; exit; fi
trap 'touch "$fixture/stopped"; exit' TERM
touch "$fixture/running"
while true; do sleep 0.1; done
DRIVER
cat > "$fixture/suite" <<'MOCK'
ifconfig() { return 1; }
pgrep() { return 1; }
ipconfig() { echo 192.0.2.3; }
route() { echo 'interface: en0'; }
scutil() { touch "$fixture/changed"; }
MOCK
cat Sources/session.sh >> "$fixture/suite"
hash=$(shasum -a 256 "$fixture/fake" | cut -d ' ' -f1)
args=(start "$fixture/fake" "$fixture/fake" "$hash" "$hash" "$$" "$fixture/lease")
test "$(bash "$fixture/suite" "${args[@]}" plain)" == STOP
touch "$fixture/lease"
test "$(bash "$fixture/suite" "${args[@]}" tun)" == TUN
test "$(bash "$fixture/suite" start "$fixture/fake" "$fixture/fake" wrong "$hash" "$$" "$fixture/lease" plain)" == HASH
bash "$fixture/suite" "${args[@]}" plain > "$fixture/log" &
worker=$!
for n in {1..30}; do [[ -e "$fixture/running" ]] && break; sleep 0.1; done
unlink "$fixture/lease"
wait "$worker"
test -e "$fixture/running" && test -e "$fixture/stopped" || exit 1
test ! -e "$fixture/changed"
grep -q STOP "$fixture/log"
echo 'Session checks passed.'
