#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

readonly VERSION="v0.1.1"
readonly REPO="l62626266-maker/vps-proxy-cleaner"
readonly CHECK_SHA256="6025aaea181e0f890888fa6d574ca75d2cd04680d30e0841bb82be69644a5c49"

die() { printf '错误：%s\n' "$*" >&2; exit 1; }
for cmd in curl sha256sum mktemp install; do command -v "$cmd" >/dev/null 2>&1 || die "缺少命令：$cmd"; done
[[ ${EUID:-$(id -u)} -eq 0 ]] || die "请使用 root 运行安装器；检查器安装后可由普通用户执行。"

tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT INT TERM
script_dir=""
if [[ -n ${BASH_SOURCE[0]:-} && ${BASH_SOURCE[0]} != /dev/stdin && ${BASH_SOURCE[0]} != bash ]]; then
  if ! script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" 2>/dev/null && pwd); then script_dir=""; fi
fi
if [[ -n $script_dir && -f $script_dir/vps-network-check ]]; then
  install -m 700 "$script_dir/vps-network-check" "$tmp"
else
  curl -fsSL --proto '=https' --tlsv1.2 --retry 3 --connect-timeout 15 \
    "https://raw.githubusercontent.com/$REPO/$VERSION/vps-network-check" -o "$tmp"
  actual=$(sha256sum "$tmp"); actual=${actual%% *}
  [[ $CHECK_SHA256 != __CHECK_SHA256__ ]] || die "发布版尚未写入检查器 SHA256。"
  [[ $actual == "$CHECK_SHA256" ]] || die "网络检查器 SHA256 校验失败。"
fi
bash -n "$tmp"
install -o root -g root -m 755 "$tmp" /usr/local/sbin/vps-network-check
ln -sfn /usr/local/sbin/vps-network-check /usr/local/bin/vps-network-check
printf '已安装：vps-network-check\n'
if [[ ${1:-} != --install-only ]]; then exec /usr/local/sbin/vps-network-check; fi
