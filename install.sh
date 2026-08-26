#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

readonly VERSION="v0.1.0-beta.2"
readonly REPO="l62626266-maker/vps-proxy-cleaner"
readonly CLEANER_SHA256="e18f05eeca4d79fa9d1d7e4b30c6d9822f623f9e1773c549cf4e0695f7b37ee6"

die() { printf '错误：%s\n' "$*" >&2; exit 1; }
[[ ${EUID:-$(id -u)} -eq 0 ]] || die "请使用 root 运行。"
for cmd in curl sha256sum mktemp install; do command -v "$cmd" >/dev/null 2>&1 || die "缺少命令：$cmd"; done

tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT INT TERM
script_dir=""
if [[ -n ${BASH_SOURCE[0]:-} && ${BASH_SOURCE[0]} != /dev/stdin && ${BASH_SOURCE[0]} != bash ]]; then
  if ! script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" 2>/dev/null && pwd); then script_dir=""; fi
fi
if [[ -n $script_dir && -f $script_dir/vps-proxy-cleaner ]]; then
  install -m 700 "$script_dir/vps-proxy-cleaner" "$tmp"
else
  url="https://raw.githubusercontent.com/$REPO/$VERSION/vps-proxy-cleaner"
  curl -fsSL --proto '=https' --tlsv1.2 --retry 3 --connect-timeout 15 "$url" -o "$tmp"
  actual=$(sha256sum "$tmp"); actual=${actual%% *}
  [[ $CLEANER_SHA256 != __CLEANER_SHA256__ ]] || die "发布版尚未写入 SHA256。"
  [[ $actual == "$CLEANER_SHA256" ]] || die "清理器 SHA256 校验失败。"
fi
bash -n "$tmp"
bash "$tmp" install-self
if [[ ${1:-} != --install-only ]]; then exec /usr/local/sbin/vps-proxy-cleaner menu; fi
