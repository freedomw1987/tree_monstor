#!/usr/bin/env bash
# scripts/install-local-hooks.sh — 安裝本機 git hook（pre-push 閘 ＋ commit-msg 署名過濾）
#
# 做咩：
#   pre-push    ← scripts/hooks/pre-push.sh   → push 前跑本機 CI 等價檢查（scripts/check-all.sh）
#   commit-msg  ← scripts/hooks/commit-msg.sh → 剝走指向 Anthropic 嘅 Co-Authored-By trailer
#                 （GitHub 會把它對應成 claude 帳戶 → contributors 頁多一個非 collaborator）
#
# 用法：bash scripts/install-local-hooks.sh [--uninstall]
# 手動等價指令：cp scripts/hooks/<name>.sh "$(git rev-parse --git-path hooks)/<name>" && chmod +x ...
#
# ⚠️ 唔會靜靜哋覆蓋你原有嘅 hook：目標已經係本 repo 嘅 hook（內容有 marker）→ 直接更新；
#    目標係你自己嘅 hook → 先備份成 `<原檔>.bak.<時間戳>`，再裝 ours。

set -euo pipefail

HOOK_NAMES="pre-push commit-msg"

marker_for() {
  case "$1" in
    pre-push) echo "tree_monstor-local-ci-gate-v1" ;;
    commit-msg) echo "tree_monstor-strip-ai-coauthor-v1" ;;
    *) return 1 ;;
  esac
}

if ! REPO_ROOT="$(git rev-parse --show-toplevel 2>/dev/null)"; then
  echo "FAIL: 唔喺 git repo 入面" >&2
  exit 2
fi
cd "$REPO_ROOT"

SRC_DIR="$REPO_ROOT/scripts/hooks"

HOOK_DIR="$(git rev-parse --git-path hooks)"
case "$HOOK_DIR" in
  /*) ;;
  *) HOOK_DIR="$REPO_ROOT/$HOOK_DIR" ;;
esac

rc=0
if [ "${1:-}" = "--uninstall" ]; then
  for name in $HOOK_NAMES; do
    dest="$HOOK_DIR/$name"
    marker="$(marker_for "$name")"
    if [ ! -e "$dest" ]; then
      echo "冇 $name hook 要卸（${dest} 唔存在）"
      continue
    fi
    if ! grep -qF "$marker" "$dest" 2>/dev/null; then
      echo "⚠️  ${dest} 唔係本 repo 嘅 hook（冇 marker）→ 唔郁它" >&2
      rc=1
      continue
    fi
    rm -f "$dest"
    echo "✅ 已移除：${dest}"
  done
  exit "$rc"
fi
if [ $# -gt 0 ]; then
  echo "未知參數：${1}（用 --help 睇用法）" >&2
  exit 2
fi

mkdir -p "$HOOK_DIR"
for name in $HOOK_NAMES; do
  src="$SRC_DIR/$name.sh"
  dest="$HOOK_DIR/$name"
  marker="$(marker_for "$name")"
  if [ ! -f "$src" ]; then
    echo "⚠️  跳過 ${name}：搵唔到 $src" >&2
    continue
  fi
  bash -n "$src" || { echo "FAIL: $src 語法錯（bash -n 紅）" >&2; exit 2; }
  if [ -e "$dest" ]; then
    if grep -qF "$marker" "$dest" 2>/dev/null; then
      echo "==> 已有本 repo 嘅 $name hook → 直接更新"
    else
      BACKUP="${dest}.bak.$(date +%Y%m%d%H%M%S)"
      cp -p "$dest" "$BACKUP"
      echo "==> ${dest} 已有其他 hook（唔係本 repo 嘅）→ 已備份成 ${BACKUP}"
    fi
  fi
  cp "$src" "$dest"
  chmod +x "$dest"
  echo "✅ 已安裝：${dest}"
done
echo
echo "之後 push 就會自動跑本機 CI 等價檢查：bash scripts/check-all.sh"
echo "一次性繞過：SKIP_LOCAL_CI=1 git push"
echo "commit 前會自動剝走 Co-Authored-By: … <noreply@anthropic.com>"
echo "移除：bash scripts/install-local-hooks.sh --uninstall"
