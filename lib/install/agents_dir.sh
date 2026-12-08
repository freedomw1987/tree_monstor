# shellcheck shell=bash  # 被 source 的函式庫（無 shebang），明確告知 shellcheck 目標 shell
# lib/install/agents_dir.sh — Local .agents/ copy installer + exclusion rules.
#
# Source this from install.sh. Defines:
#   - should_exclude <name>
#   - ensure_copy_tree <src> <dst>
#   - install_agents_dir
#
# Requires:
#   log_info / log_ok / log_warn / log_err (from logging.sh)
#   run / log_dry (from logging.sh)
#
# Reads:
#   SOURCE_DIR, TARGET_ROOT, DIR_AGENTS

# 複製時一律排除嘅名（空格分隔）。
# ⚠️ 「cache」「tmp」「.venv」「node_modules」「__pycache__」全部係**本機生成物**
#    （例：skills/dav-jev-oracle/PoC/cache 有 12,535 個檔／49 MB，PoC/.venv 50 MB+）
#    → 唔排除的話，每次安裝都會複製幾十 MB 唔使嘅嘢落去。
# ⚠️ rsync 係**逐名比對**（唔係 glob 前綴）→ 唔會誤傷 `cache-fixtures/`。
COPY_EXCLUDES=".obsidian .git .DS_Store .venv node_modules __pycache__ .pytest_cache cache tmp"

# Anything matching these name patterns is skipped during copy.
# Used for the .agents/ snapshot (we never symlink that — it's a real copy).
should_exclude() {
  local name="$1"
  case "$name" in
    .obsidian|.git|.DS_Store) return 0 ;;  # exact names
    *) return 1 ;;
  esac
}

# ensure_copy_tree <src_dir> <dst_dir> [extra_excludes]
# Copies src_dir into dst_dir, skipping excluded names anywhere in the tree.
# Idempotent: re-runs overwrite existing files but skip excluded ones.
#
# 預設排除 COPY_EXCLUDES（見上）；extra_excludes = 額外排除嘅名（空格分隔，可空）。
# REGRESSION-GUARD PROBE: copy-with-exclude
ensure_copy_tree() {
  local src="$1"
  local dst="$2"
  local extra="${3:-}"

  if [[ ${DRY_RUN:-0} -eq 1 ]]; then
    log_dry "cp -R (filtered) $src -> $dst"
    return 0
  fi

  mkdir -p "$dst"

  # 排除名單：COPY_EXCLUDES + 額外（extra）
  local excludes=()
  local e
  # ⚠️ 故意用 word splitting（兩者都係空格分隔嘅 pattern 清單）→ SC2086 豁免
  # shellcheck disable=SC2086
  for e in $COPY_EXCLUDES $extra; do
    excludes+=("$e")
  done

  # Use rsync if available; fall back to cp+rm. rsync is faster and clearer.
  if command -v rsync >/dev/null 2>&1; then
    local rsync_args=(-a --prune-empty-dirs)
    for e in "${excludes[@]}"; do
      rsync_args+=("--exclude=$e" "--exclude=$e/**")
    done
    rsync "${rsync_args[@]}" "$src/" "$dst/"
  else
    # Fallback: copy everything then remove excluded from dst.
    cp -R "$src/." "$dst/"
    local find_names=()
    for e in "${excludes[@]}"; do
      find_names+=(-name "$e")
    done
    find "$dst" \( "${find_names[@]}" \) -prune -exec rm -rf {} +
  fi

  log_ok "copied tree: $src -> $dst (excluding ${excludes[*]})"
}

# REGRESSION-GUARD PROBE: agents-dir-copy
install_agents_dir() {
  log_info "Installing local .agents/ copy..."
  ensure_copy_tree "$SOURCE_DIR" "$TARGET_ROOT/${DIR_AGENTS}/tree_monstor"
}
