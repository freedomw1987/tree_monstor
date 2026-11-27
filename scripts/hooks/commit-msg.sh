#!/usr/bin/env bash
# scripts/hooks/commit-msg.sh — 剝走指向 Anthropic 嘅 co-author trailer
#
# tree_monstor-strip-ai-coauthor-v1
#
# 做咩：GitHub 會把 `Co-Authored-By: … <noreply@anthropic.com>` 對應到 claude 帳戶，
#        令唔係 collaborator 嘅 claude 出現喺 contributors 頁。呢個 hook 喺 commit 前刪走此行。
# 安裝：bash scripts/install-local-hooks.sh
# 移除：bash scripts/install-local-hooks.sh --uninstall

set -euo pipefail

msg="${1:?用法：commit-msg <commit message 檔>}"
tmp="$msg.strip.$$"
trap 'rm -f "$tmp"' EXIT

grep -v -i -E '^Co-Authored-By:.*<noreply@anthropic\.com>[[:space:]]*$' "$msg" > "$tmp" || :
if [ -s "$tmp" ]; then
  mv "$tmp" "$msg"
fi
