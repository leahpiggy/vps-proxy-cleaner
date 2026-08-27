#!/usr/bin/env bash
# shellcheck disable=SC1090,SC1091,SC2015,SC2016,SC2034
set -Eeuo pipefail
cd "$(dirname "$0")/.."

failures=0
pass() { printf '[PASS] %s\n' "$1"; }
fail() { printf '[FAIL] %s\n' "$1" >&2; failures=$((failures+1)); }

bash -n vps-proxy-cleaner && pass "cleaner syntax" || fail "cleaner syntax"
bash -n vps-network-check && pass "network checker syntax" || fail "network checker syntax"
bash -n install.sh install-check.sh 2>/dev/null && pass "installer syntax" || fail "installer syntax"
if grep -q $'\r' vps-proxy-cleaner vps-network-check; then fail "shell scripts LF endings"; else pass "shell scripts LF endings"; fi

export VPC_SOURCE_ONLY=1
VPC_APP_DIR="$(mktemp -d)/app"; export VPC_APP_DIR
VPC_DATA_DIR="$(mktemp -d)/data"; export VPC_DATA_DIR
VPC_BACKUP_ROOT="$(mktemp -d)/backups"; export VPC_BACKUP_ROOT
# shellcheck source=../vps-proxy-cleaner
source ./vps-proxy-cleaner

for unit in sing-box.service xray.service hysteria-server.service hysteria-isp2.service hy2m-direct.service kittui-mobile-xray.service x-ui.service marzban.service; do
  known_service "$unit" && pass "recognize $unit" || fail "recognize $unit"
done
for unit in ssh.service cron.service docker.service nginx.service qemu-guest-agent.service; do
  if known_service "$unit"; then fail "preserve $unit"; else pass "preserve $unit"; fi
done
mockbin=$(mktemp -d)
cat >"$mockbin/systemctl" <<'MOCK'
#!/usr/bin/env bash
if [[ $1 == list-unit-files ]]; then
  printf 'ssh.service enabled\nsing-box.service enabled\ncron.service enabled\nhysteria-server.service disabled\n'
else
  exit 0
fi
MOCK
chmod +x "$mockbin/systemctl"; old_path=$PATH; PATH="$mockbin:$PATH"; collect_services; PATH=$old_path
[[ ${SERVICES[*]} == 'sing-box.service hysteria-server.service' ]] && pass "scan skips normal units without early exit" || fail "scan skips normal units without early exit"
known_proxy_text 'proxy|old-hysteria|image' && pass "recognize proxy Docker text" || fail "recognize proxy Docker text"
if known_proxy_text 'postgres|database|image'; then fail "preserve unrelated Docker text"; else pass "preserve unrelated Docker text"; fi

mkdir -p "$BACKUP_ROOT/20260101-000000"
safe_backup_path "$BACKUP_ROOT/20260101-000000" && pass "accept backup under root" || fail "accept backup under root"
if safe_backup_path /tmp; then fail "reject backup outside root"; else pass "reject backup outside root"; fi
archive_test=$(mktemp -d); mkdir -p "$archive_test/good/payload"; printf ok >"$archive_test/good/payload/file"
(cd "$archive_test/good" && tar -czf files.tar.gz payload && sha256sum files.tar.gz >SHA256SUMS)
validate_archive "$archive_test/good/files.tar.gz" && pass "accept valid backup archive" || fail "accept valid backup archive"
mkdir -p "$archive_test/bad"; (cd "$archive_test/good" && tar -czf "$archive_test/bad/files.tar.gz" --transform='s|^payload|../escape|' payload/file)
(cd "$archive_test/bad" && sha256sum files.tar.gz >SHA256SUMS)
if (validate_archive "$archive_test/bad/files.tar.gz" >/dev/null 2>&1); then fail "reject traversal archive"; else pass "reject traversal archive"; fi
outside=$(mktemp -d)
if [[ $(uname -s) == MINGW* ]]; then
  pass "symlink escape test deferred to Linux CI"
elif ln -s "$outside" "$BACKUP_ROOT/escape" 2>/dev/null; then
  if safe_backup_path "$BACKUP_ROOT/escape"; then fail "reject symlink escaping backup root"; else pass "reject symlink escaping backup root"; fi
else
  pass "symlink escape test skipped on host without symlink support"
fi

# Source-level safety contracts.
if grep -Eq 'ufw[[:space:]]+(--force[[:space:]]+)?reset' vps-proxy-cleaner; then fail "must not reset UFW"; else pass "no UFW reset"; fi
if grep -Eq 'systemctl[^\n]*(ssh|sshd)' vps-proxy-cleaner; then fail "must not mutate SSH"; else pass "no SSH service mutation"; fi
if grep -Eq 'apt(-get)?[[:space:]]+(purge|autoremove)' vps-proxy-cleaner; then fail "must not purge packages"; else pass "no package purge"; fi
grep -Fq 'files.tar.gz' vps-proxy-cleaner && grep -Fq 'SHA256SUMS' vps-proxy-cleaner && pass "backup checksum contract" || fail "backup checksum contract"
grep -Fq 'quarantine' vps-proxy-cleaner && pass "quarantine before deletion" || fail "quarantine before deletion"
grep -Fq 'restore_backup' vps-proxy-cleaner && grep -Fq 'restore_network' vps-proxy-cleaner && pass "service and network restore present" || fail "service and network restore present"
grep -Fq 'if [[ ${CLEANUP_APPLIED:-0} != 1 ]]' vps-proxy-cleaner && grep -Fq '网络优化备份恢复完成' vps-proxy-cleaner && pass "network-only restore bypasses file conflicts" || fail "network-only restore bypasses file conflicts"
grep -Fq 'net.ipv4.tcp_congestion_control bbr' vps-proxy-cleaner && grep -Fq 'net.core.rmem_max 16777216' vps-proxy-cleaner && pass "conservative network profile" || fail "conservative network profile"
grep -Fq 'systemd-detect-virt --container' vps-proxy-cleaner && pass "restricted container detection" || fail "restricted container detection"
if grep -Fq 'sysctl --system' vps-proxy-cleaner; then fail "must not reapply unrelated sysctl files"; else pass "no global sysctl replay"; fi
grep -Fq 'flock -n' vps-proxy-cleaner && pass "single-writer lock" || fail "single-writer lock"
grep -Fq 'rm -rf --one-file-system "$backup"' vps-proxy-cleaner && pass "bounded permanent deletion" || fail "bounded permanent deletion"
grep -Fq 'net.ipv4.tcp_congestion_control' vps-network-check && grep -Fq 'net.core.rmem_max' vps-network-check && grep -Fq 'swapon --show' vps-network-check && pass "network checker core coverage" || fail "network checker core coverage"
grep -Fq 'systemctl is-active' vps-network-check && grep -Fq 'UDP $port' vps-network-check && pass "network checker HY2 coverage" || fail "network checker HY2 coverage"
if grep -Eq 'sysctl[[:space:]]+-w|systemctl[[:space:]]+(restart|stop|disable|enable)|ufw[[:space:]]+(allow|delete|reset)|(^|[;&|[:space:]])swap(on|off)[[:space:]]+[^-]' vps-network-check; then fail "network checker must remain read-only"; else pass "network checker is read-only"; fi

if ((failures)); then printf '\n%d test(s) failed.\n' "$failures" >&2; exit 1; fi
printf '\nAll contract tests passed.\n'
