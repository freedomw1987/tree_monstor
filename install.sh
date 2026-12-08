#!/usr/bin/env bash
# install.sh — Idempotent installer for tree_monstor.
#
# Makes AGENTS.md, SOUL.md and skills/ available to AI coding agents
# (Claude Code, Pi Agent, ...) via symlinks (live updates) and a local
# .agents/ copy (official convention).
#
# Pure Bash. macOS (3.2+) and Linux (4+) compatible.
#
# Architecture: this script is the dispatch layer; helper functions live
# in lib/install/*.sh (logging / paths / symlink / agents / sop / agents_dir).
# This keeps the entry point short and the lib functions unit-testable.
#
# 2026-10-28：sop/ 部署功能（`docs/sop/*.json` → `~/.pi/sop/`、`~/.claude/sop/`）已移除
# —— Gate 定義搬入各自承載它的 skill（dav-developer／dav-reviewer），repo 唔再需要
# 機器可讀副本。`lib/install/sop.sh` 只剩「舊版安裝遺留嘅 symlink 清理」（uninstall 用）。

set -euo pipefail

# Determine the project root (directory containing this install.sh).
# Needed BEFORE we can source any lib/install/*.sh file.
_PROJ_ROOT="$(cd "$(dirname "$0")" && pwd)"

# ---------- Version ----------
readonly VERSION="0.1.0"

# ---------- Defaults ----------
MODE="global"          # global | local | target
TARGET_DIR=""          # set when MODE=target
SOURCE_DIR=""          # set via --source or auto-detected
AGENTS=("claude" "pi" "qoder" "antigravity")  # default: every supported agent
AGENT_REQ=()           # explicitly requested agents (--agent); may be empty
AGENT_REQ_ALL=0        # 1 = --agent all was given
INSTALL_AGENTS_DIR=1   # 1 = yes, 0 = no
UNINSTALL=0
DRY_RUN=0
YES=0
QUIET=0
CLAUDE_SKILLS_MODE="merge"  # merge | replace | skip


# ---------- TD-008: Agent 路徑 / marker 常數集中 ----------
# 改這些變數就能影響全部 install.sh / uninstall 邏輯
readonly DIR_CLAUDE=".claude"
readonly DIR_PI=".pi"
readonly DIR_QODER=".qoder"
readonly DIR_ANTIGRAVITY=".gemini"  # Antigravity CLI 全域 customization 根：~/.gemini/config/
readonly DIR_AGENTS=".agents"

# Loader marker 用來識別被本腳本管理的檔案
readonly LOADER_MARKER="tree-monstor-loader:DO-NOT-EDIT-START"
# shellcheck disable=SC2034  # 目前未使用：保留為 loader 格式的單一來源（實際字串在 lib/install/agents.sh 的 heredoc）
readonly LOADER_END_MARKER="tree-monstor-loader:DO-NOT-EDIT-END"

# 已知 agent 列表（驗證用；也是 `--agent all` 的展開來源）
readonly KNOWN_AGENTS=("claude" "pi" "qoder" "antigravity")

# agent 別名 → 正名（`agy` = Antigravity CLI 個 binary 名）
agent_alias() {
  case "$1" in
    agy) printf '%s\n' "antigravity" ;;
    *)   printf '%s\n' "$1" ;;
  esac
}

# ---------- Source the lib/ helpers ----------
# Order matters: logging first (others depend on it), then paths/symlink,
# then agents/sop/agents_dir which call back into symlink.
# shellcheck source=lib/install/logging.sh
source "$_PROJ_ROOT/lib/install/logging.sh"
# shellcheck source=lib/install/paths.sh
source "$_PROJ_ROOT/lib/install/paths.sh"
# shellcheck source=lib/install/symlink.sh
source "$_PROJ_ROOT/lib/install/symlink.sh"
# shellcheck source=lib/install/sop.sh
source "$_PROJ_ROOT/lib/install/sop.sh"
# shellcheck source=lib/install/agents.sh
source "$_PROJ_ROOT/lib/install/agents.sh"
# shellcheck source=lib/install/agents_dir.sh
source "$_PROJ_ROOT/lib/install/agents_dir.sh"
# shellcheck source=lib/install/antigravity.sh
source "$_PROJ_ROOT/lib/install/antigravity.sh"

# ---------- Help ----------
print_help() {
  cat <<EOF
${C_BOLD}install.sh${C_RESET} — Idempotent installer for tree_monstor (v${VERSION})

${C_BOLD}Usage:${C_RESET}
  ./install.sh [options]

${C_BOLD}Scope (pick one):${C_RESET}
  --global            Install to \$HOME (default)
  --local             Install to current working directory
  --target <path>     Install to a specific directory

${C_BOLD}Selection:${C_RESET}
  --agent <claude|pi|qoder|antigravity|all>
                     Limit to specific agent(s); repeatable (default: all)
                     'agy' is accepted as an alias for 'antigravity'
  --no-agents-dir     Skip the local ~/.agents/ copy

${C_BOLD}Source:${C_RESET}
  --source <path>     Path to tree_monstor source (default: directory of this script)

${C_BOLD}Actions:${C_RESET}
  --uninstall         Remove what this script installed
  --dry-run           Print actions without executing

${C_BOLD}UX:${C_RESET}
  -y, --yes                          Skip confirmation prompt
  -q, --quiet                        Suppress info/ok output
  -h, --help                         Show this help and exit
      --version                      Show version and exit

${C_BOLD}Claude skills mode (when ~/.claude/skills already exists):${C_RESET}
      --claude-skills-mode <mode>    merge (default) | replace | skip
                                     merge  = per-skill symlinks, keep user skills
                                     replace = backup existing as .bak.<ts> then symlink
                                     skip    = leave ~/.claude/skills untouched

${C_BOLD}Examples:${C_RESET}
  ./install.sh                          # Global install for all agents
  ./install.sh --local                  # Project-level install
  ./install.sh --agent claude           # Only Claude Code
  ./install.sh --agent qoder            # Only Qoder
  ./install.sh --agent antigravity      # Only Google Antigravity CLI (agy)
  ./install.sh --target ~/proj/foo      # Specific directory
  ./install.sh --dry-run                # Preview what would happen
  ./install.sh --uninstall --local      # Remove project-level install
EOF
}

print_version() {
  printf "install.sh %s\n" "$VERSION"
}

# ---------- Argument parsing ----------
# REGRESSION-GUARD PROBE: arg-parsing
parse_args() {
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --global)   MODE="global" ;;
      --local)    MODE="local" ;;
      --target)   MODE="target"; TARGET_DIR="${2:-}"; [[ -z "$TARGET_DIR" ]] && { log_err "--target requires a path"; exit 2; }; shift ;;
      --agent)
        agent_arg="${2:-}"
        [[ -z "$agent_arg" ]] && { log_err "--agent requires a name"; exit 2; }
        # 別名正規化（agy → antigravity），正規化之後再驗名
        agent_arg="$(agent_alias "$agent_arg")"
        if [[ "$agent_arg" == "all" ]]; then
          AGENT_REQ_ALL=1
        else
          # Fail fast on an unknown name: silently skipping would look like
          # "installed, but nothing happened" (TMO-069).
          agent_known=0
          for agent_k in "${KNOWN_AGENTS[@]}"; do
            if [[ "$agent_k" == "$agent_arg" ]]; then agent_known=1; break; fi
          done
          if [[ $agent_known -eq 0 ]]; then
            log_err "Unknown agent: $agent_arg"
            log_err "Known agents: ${KNOWN_AGENTS[*]} (or 'all')"
            exit 2
          fi
          AGENT_REQ+=("$agent_arg")
        fi
        shift
        ;;
      --no-agents-dir) INSTALL_AGENTS_DIR=0 ;;
      --source)   SOURCE_DIR="${2:-}"; [[ -z "$SOURCE_DIR" ]] && { log_err "--source requires a path"; exit 2; }; shift ;;
      --uninstall) UNINSTALL=1 ;;
      --dry-run)   DRY_RUN=1 ;;
      -y|--yes)    YES=1 ;;
      -q|--quiet)  QUIET=1 ;;
      --claude-skills-mode)
        CLAUDE_SKILLS_MODE="${2:-}"
        case "$CLAUDE_SKILLS_MODE" in
          merge|replace|skip) ;;
          *) log_err "--claude-skills-mode must be one of: merge, replace, skip"; exit 2 ;;
        esac
        shift
        ;;
      --claude-skills-mode=*)
        CLAUDE_SKILLS_MODE="${1#--claude-skills-mode=}"
        case "$CLAUDE_SKILLS_MODE" in
          merge|replace|skip) ;;
          *) log_err "--claude-skills-mode must be one of: merge, replace, skip"; exit 2 ;;
        esac
        ;;
      -h|--help)   print_help; exit 0 ;;
      --version)   print_version; exit 0 ;;
      *)
        log_err "Unknown argument: $1"
        log_err "Try '$0 --help' for usage."
        exit 2
        ;;
    esac
    shift
  done
}

# resolve_source() lives here (not in lib/install/paths.sh) because it
# depends on $0 = install.sh, not BASH_SOURCE inside a sourced lib.
resolve_source() {
  if [[ -z "$SOURCE_DIR" ]]; then
    # Default: directory containing this script.
    SOURCE_DIR="$(cd "$(dirname "$0")" && pwd)"
  fi
  if [[ ! -d "$SOURCE_DIR" ]]; then
    log_err "Source directory not found: $SOURCE_DIR"
    exit 2
  fi
  # Normalize to an absolute path (same mechanism as abs_path, so it always
  # agrees with the symlink targets we create). The symlink targets we create
  # are always absolute, so keeping SOURCE_DIR absolute lets uninstall
  # recognise our own symlinks even when the user passes a relative --source.
  SOURCE_DIR="$(abs_path "$SOURCE_DIR")"
  if [[ ! -f "$SOURCE_DIR/AGENTS.md" ]] || [[ ! -f "$SOURCE_DIR/SOUL.md" ]] || [[ ! -d "$SOURCE_DIR/skills" ]]; then
    log_err "Source must contain AGENTS.md, SOUL.md, and skills/"
    log_err "Got: $SOURCE_DIR"
    exit 2
  fi
}

resolve_target_root() {
  case "$MODE" in
    global)
      TARGET_ROOT="${HOME:-}"
      [[ -n "$TARGET_ROOT" ]] || { log_err "HOME is not set"; exit 2; }
      ;;
    local)
      TARGET_ROOT="$(pwd)"
      ;;
    target)
      TARGET_ROOT="$TARGET_DIR"
      [[ -d "$TARGET_ROOT" ]] || { log_err "Target directory does not exist: $TARGET_ROOT"; exit 2; }
      ;;
  esac
}

# resolve_agents(): turn the explicit --agent requests into the final
# AGENTS list. Called after parse_args.
#   - no --agent      -> keep the default (every supported agent)
#   - --agent all    -> every supported agent
#   - --agent <x>... -> exactly those (duplicates collapse)
#
# NOTE on bash 3.2 (macOS default): expanding an EMPTY array under `set -u`
# is an error there. The loop below only runs when AGENT_REQ is non-empty
# (guarded by ${#AGENT_REQ[@]}), and the inner dedup only touches ${AGENTS[*]}
# after we know it has at least one element — both keep bash 3.2 happy.
resolve_agents() {
  if [[ $AGENT_REQ_ALL -eq 1 ]]; then
    AGENTS=("${KNOWN_AGENTS[@]}")
    return 0
  fi

  if [[ ${#AGENT_REQ[@]} -eq 0 ]]; then
    return 0
  fi

  AGENTS=()
  local a
  for a in "${AGENT_REQ[@]}"; do
    if [[ ${#AGENTS[@]} -gt 0 ]]; then
      case " ${AGENTS[*]} " in
        *" $a "*) continue ;;
      esac
    fi
    AGENTS+=("$a")
  done
}

# ---------- Confirmation ----------
confirm() {
  [[ $YES -eq 1 ]] && return 0
  [[ $DRY_RUN -eq 1 ]] && return 0  # dry-run is a preview, never blocks
  local ans
  if [[ -t 0 ]]; then
    read -r -p "[?] Proceed? [y/N] " ans
  else
    read -r ans < /dev/null || ans=""
  fi
  case "$ans" in
    y|Y|yes|YES) return 0 ;;
    *) return 1 ;;
  esac
}

# ---------- Dry-run preview ----------
print_plan() {
  log_info "Plan:"
  log_plan "mode=$MODE  target=$TARGET_ROOT  source=$SOURCE_DIR"
  log_plan "agents: ${AGENTS[*]}"
  for agent in "${AGENTS[@]}"; do
    case "$agent" in
      claude)
        log_plan "$TARGET_ROOT/.claude/CLAUDE.md (wrapper with @references)"
        log_plan "$TARGET_ROOT/.claude/dav-self-compact.host (host binding for dav-self-compact)"
        log_plan "$TARGET_ROOT/.claude/dav-self-compact.env (auto-compact notes; paste into settings.json by hand)"
        log_plan "$TARGET_ROOT/.claude/settings.json hooks (optional trust-mode clock tick; not touched — run: python3 <skill>/extension/clock-tick.py --install-hooks claude --apply)"
        case "$CLAUDE_SKILLS_MODE" in
          merge)
            log_plan "$TARGET_ROOT/.claude/skills (merge: per-skill symlinks into existing dir if needed)"
            ;;
          replace)
            log_plan "$TARGET_ROOT/.claude/skills (replace: backup existing as .bak.<ts> then symlink)"
            ;;
          skip)
            log_plan "$TARGET_ROOT/.claude/skills (skip: leave alone)"
            ;;
        esac
        ;;
      pi)
        # Pi Agent global resource dir is ~/.pi/agent/ (per pi docs/usage.md),
        # not ~/.pi/. Earlier versions of this script installed to ~/.pi/
        # which is silently ignored by pi.
        log_plan "$TARGET_ROOT/.pi/agent/AGENTS.md -> $SOURCE_DIR/AGENTS.md"
        # Skills are merged per-skill into ~/.pi/agent/skills/ (same model as
        # Claude Code's merge mode). Tree-level symlink would clobber the
        # user's other global skills (e.g. ~/.agents/skills/ peers).
        log_plan "$TARGET_ROOT/.pi/agent/skills/ (merge: per-skill symlinks)"
        log_plan "$TARGET_ROOT/.pi/agent/extensions/<skill> (merge: directory symlinks for skill-bundled extensions)"
        log_plan "$TARGET_ROOT/.pi/agent/dav-self-compact.host (host binding for dav-self-compact)"
        # SOUL.md is intentionally NOT installed globally:
        #   - pi does not read SOUL.md (no mention in any pi doc).
        #   - tree_monstor/AGENTS.md references SOUL.md via [[SOUL]] (same dir).
        # Subagents: per-file symlinks into ~/.agents/<name>.md (user-scope).
        # Currently pi-only (pi-subagents discovers them automatically).
        if [[ -d "$SOURCE_DIR/agents" ]]; then
          log_plan "$TARGET_ROOT/.agents/*.md (merge: per-agent symlinks)"
        fi
        ;;
      qoder)
        # Qoder scope differs by mode:
        #   - global: ~/.qoder/AGENTS.md is Qoder CLI's user-level memory.
        #     (The IDE does NOT read it — the IDE only searches the
        #     workspace for **/AGENTS.md.)
        #   - local/target: <project>/AGENTS.md is read by BOTH the CLI and
        #     the IDE. Never overwrite a project-owned file there.
        if [[ "$MODE" == "global" ]]; then
          log_plan "$TARGET_ROOT/.qoder/AGENTS.md -> $SOURCE_DIR/AGENTS.md (Qoder CLI user-level memory)"
        else
          log_plan "$TARGET_ROOT/AGENTS.md -> $SOURCE_DIR/AGENTS.md (project scope; skipped if the project already owns it)"
        fi
        # Skills live in <root>/skills/<name>/SKILL.md at BOTH scopes.
        log_plan "$TARGET_ROOT/.qoder/skills/ (merge: per-skill symlinks)"
        log_plan "$TARGET_ROOT/.qoder/dav-self-compact.host (host binding for dav-self-compact)"
        log_plan "$TARGET_ROOT/.qoder/dav-self-compact.env (auto-compact notes; /context-window tips)"
        log_plan "$TARGET_ROOT/.qoder/settings.json hooks (optional trust-mode clock tick; not touched — run: python3 <skill>/extension/clock-tick.py --install-hooks qoder --apply)"
        if [[ -d "$SOURCE_DIR/agents" ]]; then
          log_plan "$TARGET_ROOT/.qoder/agents/*.md (merge: per-agent symlinks)"
        fi
        ;;
      antigravity)
        # Antigravity CLI 嘅 customization 根：
        #   全域   → ~/.gemini/config/   （rules/ + skills/）
        #   專案層 → <project>/.agents/  （rules/ + skills/）
        # ⚠️ 行為準則用 rules/tree_monstor.md（always-on rule + include 源碼 AGENTS.md），
        #    唔係直接擺 ~/.gemini/config/AGENTS.md —— 嗰個位可能已經有使用者自己嘅
        #    全域規則，唔可以靜靜哋換走。
        if [[ "$MODE" == "global" ]]; then
          log_plan "$TARGET_ROOT/.gemini/config/rules/tree_monstor.md (always-on rule; includes source AGENTS.md)"
          log_plan "$TARGET_ROOT/.gemini/config/skills/ (merge: per-skill symlinks)"
        else
          log_plan "$TARGET_ROOT/.agents/rules/tree_monstor.md (always-on rule; includes source AGENTS.md)"
          # 專案層用「複製」：Antigravity 嘅工作區 loader 會跳過指向工作區以外嘅 symlink
          log_plan "$TARGET_ROOT/.agents/skills/ (copy: Antigravity ignores symlinks pointing outside the workspace)"
        fi
        log_plan "note: subagents skipped (agents/*.md depend on pi-only tools ctx_status/ctx_compact)"
        ;;
    esac
  done
  if [[ $INSTALL_AGENTS_DIR -eq 1 ]]; then
    log_plan "$TARGET_ROOT/.agents/tree_monstor/ (copy)"
  fi
}

# ---------- Uninstall ----------
# REGRESSION-GUARD PROBE: uninstall
do_uninstall() {
  log_info "Uninstalling..."

  for agent in "${AGENTS[@]}"; do
    case "$agent" in
      claude)
        uninstall_claude
        ;;
      pi)
        uninstall_pi
        ;;
      qoder)
        uninstall_qoder
        ;;
      antigravity)
        uninstall_antigravity
        ;;
      *) log_warn "Unknown agent '$agent' — skipping"; ;;
    esac
  done

  if [[ $INSTALL_AGENTS_DIR -eq 1 ]]; then
    uninstall_agents_dir
  fi
}

# Remove per-skill symlinks we created in a merged skills dir, leaving the
# user's own skills and any non-symlink entries untouched.
# Args: <merged_skills_dir> <source_skills_dir>
# Used by uninstall_pi() to clean ~/.pi/agent/skills/ entries that point
# at <source_skills_dir>/<skill>, without touching siblings owned by the user.
remove_merged_skills() {
  local merged_dir="$1"
  local source_dir="$2"

  if [[ ! -d "$merged_dir" ]] && [[ ! -L "$merged_dir" ]]; then
    return 0
  fi

  # If the merged dir itself is a tree-level symlink (legacy install),
  # remove it entirely.
  if [[ -L "$merged_dir" ]]; then
    local target
    target="$(readlink "$merged_dir")"
    if [[ "$target" == "$source_dir" ]]; then
      run rm "$merged_dir"
      log_ok "removed tree-level symlink: $merged_dir"
      return 0
    fi
    log_warn "skipping symlink (not ours): $merged_dir -> $target"
    return 0
  fi

  # Real dir: scan and remove only our per-skill symlinks.
  shopt -s nullglob
  local entry removed=0 skipped=0
  for entry in "$merged_dir"/*; do
    local name
    name="$(basename "$entry")"
    if [[ ! -L "$entry" ]]; then
      skipped=$((skipped + 1))
      continue
    fi
    local target
    target="$(readlink "$entry")"
    # Match per-skill symlinks pointing into <source_dir>/<skill>.
    if [[ "$target" == "$source_dir/$name" ]]; then
      run rm "$entry"
      log_ok "removed merged skill: $entry"
      removed=$((removed + 1))
    else
      skipped=$((skipped + 1))
    fi
  done
  shopt -u nullglob

  # If the merged dir is now empty, leave it (may be owned by user).
  log_info "remove_merged_skills: removed=$removed, skipped=$skipped"
}

# Remove per-file symlinks we created in a merged sop/ directory
# (one symlink per .json file in <source_dir>/docs/sop/). Leaves the
# user's own .json files untouched.
# Args: <merged_sop_dir> <source_sop_dir>
# Used by uninstall_claude() and uninstall_pi() to clean
# ~/.pi/sop/ and ~/.claude/sop/ entries that point at files under
# <source_sop_dir>/ (including <source_sop_dir>/handbook/ subdir), without
# touching user-owned siblings.
remove_merged_sop() {
  local merged_dir="$1"
  local source_dir="$2"

  if [[ ! -d "$merged_dir" ]] && [[ ! -L "$merged_dir" ]]; then
    return 0
  fi

  # If sop/ itself is a tree-level symlink (legacy install), remove it
  # entirely (same pattern as remove_merged_skills).
  if [[ -L "$merged_dir" ]]; then
    local target
    target="$(readlink "$merged_dir")"
    if [[ "$target" == "$source_dir" ]]; then
      run rm "$merged_dir"
      log_ok "removed tree-level sop/ symlink: $merged_dir"
      return 0
    fi
    log_warn "skipping symlink (not ours): $merged_dir -> $target"
    return 0
  fi

  # Real dir: scan and remove only our per-file symlinks.
  # We recurse into subdirs (e.g. handbook/) so handbook symlinks created
  # by install_sop() are also cleaned up on uninstall (TD-018).
  local removed=0 skipped=0
  _remove_merged_sop_recurse() {
    local dir="$1"
    local base_src="$2"
    local entry
    for entry in "$dir"/*; do
      [[ -e "$entry" || -L "$entry" ]] || continue
      local name
      name="$(basename "$entry")"
      if [[ -L "$entry" ]]; then
        local target
        target="$(readlink "$entry")"
        if [[ "$target" == "$base_src/$name" ]]; then
          run rm "$entry"
          log_ok "removed merged sop file: $entry"
          removed=$((removed + 1))
        else
          skipped=$((skipped + 1))
        fi
      elif [[ -d "$entry" ]]; then
        # Recurse: handbook/ subdir contains per-file symlinks whose targets
        # live under <source_sop_dir>/handbook/<file>.
        _remove_merged_sop_recurse "$entry" "$base_src/$name"
      else
        skipped=$((skipped + 1))
      fi
    done
  }
  _remove_merged_sop_recurse "$merged_dir" "$source_dir"

  # If the merged dir is now empty, leave it (may be owned by user).
  log_info "remove_merged_sop: removed=$removed, skipped=$skipped"
}

# Remove a path only if it looks like something we created.
# Safe to call on missing paths.
# remove_host_files <agent_home_dir> <host_name>
# Remove the dav-self-compact host binding + host notes from an agent home.
# Only touches files we wrote: the binding must contain exactly the host
# name; the notes file must carry our marker comment.
remove_host_files() {
  local home_dir="$1"
  local host_name="$2"
  local binding="$home_dir/dav-self-compact.host"
  local notes="$home_dir/dav-self-compact.env"

  if [[ -f "$binding" ]] && [[ ! -L "$binding" ]] && [[ "$(cat "$binding")" == "$host_name" ]]; then
    run rm "$binding"
    log_ok "removed host binding: $binding"
  elif [[ -e "$binding" ]]; then
    log_warn "skipping host binding (not ours): $binding"
  fi

  if [[ -f "$notes" ]] && [[ ! -L "$notes" ]] && grep -q "dav-self-compact — $host_name host notes" "$notes" 2>/dev/null; then
    run rm "$notes"
    log_ok "removed host notes: $notes"
  elif [[ -e "$notes" ]]; then
    log_warn "skipping host notes (not ours): $notes"
  fi
}

remove_managed_path() {
  local p="$1"
  local kind="$2"  # "symlink" | "marker-file" | "tree"

  if [[ ! -e "$p" ]] && [[ ! -L "$p" ]]; then
    return 0
  fi

  case "$kind" in
    symlink)
      # Only remove symlinks — never touch real files/dirs.
      if [[ -L "$p" ]]; then
        run rm "$p"
        log_ok "removed symlink: $p"
      else
        log_warn "skipping non-symlink (user file?): $p"
      fi
      ;;
    marker-file)
      # Remove only if the file contains our marker.
      if [[ -f "$p" ]] && grep -q "${LOADER_MARKER}" "$p" 2>/dev/null; then
        run rm "$p"
        log_ok "removed managed file: $p"
      else
        log_warn "skipping (no marker): $p"
      fi
      ;;
    tree)
      # Remove a directory we copied (e.g. .agents/tree_monstor).
      if [[ -d "$p" ]] && [[ ! -L "$p" ]]; then
        run rm -rf "$p"
        log_ok "removed tree: $p"
      fi
      ;;
  esac
}

uninstall_claude() {
  local claude_root="$TARGET_ROOT/${DIR_CLAUDE}"
  # dav-self-compact host binding + host notes (only if they are ours).
  remove_host_files "$claude_root" claude
  # ~/.claude/skills/ may be either a tree-level symlink (legacy install)
  # or a real directory holding our per-skill symlinks. Handle both:
  #   - symlink: remove only if it points at $SOURCE_DIR/skills.
  #   - real dir: remove only our per-skill symlinks, leave user skills.
  if [[ -L "$claude_root/skills" ]]; then
    remove_managed_path "$claude_root/skills" symlink
  elif [[ -d "$claude_root/skills" ]]; then
    remove_merged_skills "$claude_root/skills" "$SOURCE_DIR/skills"
  fi
  remove_managed_path "$claude_root/CLAUDE.md" marker-file
  # ~/.claude/sop/ 係舊版安裝（2026-10-28 前）部署 gates.json 嘅位置；今次已唔再部署，
  # 但仍然要喺 uninstall 清走遺留 symlink（user-owned 檔案要保留）。
  if [[ -L "$claude_root/sop" ]]; then
    remove_managed_path "$claude_root/sop" symlink
  elif [[ -d "$claude_root/sop" ]]; then
    remove_merged_sop "$claude_root/sop" "$SOURCE_DIR/docs/sop"
  fi
}

uninstall_pi() {
  local pi_root="$TARGET_ROOT/${DIR_PI}"
  # dav-self-compact host binding (pi extension removed below).
  remove_host_files "$pi_root/agent" pi
  # Global AGENTS.md lives at $pi_root/agent/AGENTS.md (NOT $pi_root/AGENTS.md,
  # which pi silently ignores). See install_pi() and pi docs/usage.md.
  remove_managed_path "$pi_root/agent/AGENTS.md" symlink
  # Skills are merged per-skill into $pi_root/agent/skills/.
  remove_merged_skills "$pi_root/agent/skills" "$SOURCE_DIR/skills"
  # Skill-bundled extensions are symlinked per directory into $pi_root/agent/extensions/.
  uninstall_pi_extensions "$pi_root/agent/extensions"
  # sop/ 係舊版安裝（2026-10-28 前）部署 gates.json 嘅位置；今次已唔再部署，
  # uninstall 仍然要清走遺留 symlink（user-owned 檔案要保留）。
  if [[ -L "$pi_root/sop" ]]; then
    remove_managed_path "$pi_root/sop" symlink
  elif [[ -d "$pi_root/sop" ]]; then
    remove_merged_sop "$pi_root/sop" "$SOURCE_DIR/docs/sop"
  fi
  # Subagents are symlinked into ~/.agents/<name>.md (user-scope).
  uninstall_subagents
}

# remove_symlink_to <path> <expected_target>
# Remove <path> ONLY when it is a symlink pointing at <expected_target>.
# Safer than remove_managed_path(…, symlink), which deletes ANY symlink:
# a user-owned symlinked AGENTS.md must survive our uninstall.
remove_symlink_to() {
  local p="$1"
  local expected="$2"

  if [[ ! -L "$p" ]]; then
    return 0
  fi

  local current
  current="$(readlink "$p")"
  if [[ "$current" == "$expected" ]] || [[ "$current" == "$(abs_path "$expected")" ]]; then
    run rm "$p"
    log_ok "removed symlink: $p"
  else
    log_warn "skipping symlink (not ours): $p -> $current"
  fi
}

uninstall_qoder() {
  local qoder_root="$TARGET_ROOT/${DIR_QODER}"
  # dav-self-compact host binding + host notes (only if they are ours).
  remove_host_files "$qoder_root" qoder
  # User-level AGENTS.md (global scope only) — only remove it when it points
  # at our source, never a user's own symlink.
  remove_symlink_to "$qoder_root/AGENTS.md" "$SOURCE_DIR/AGENTS.md"
  # Project-level AGENTS.md (local / target scope) — same rule.
  if [[ "$MODE" != "global" ]]; then
    remove_symlink_to "$TARGET_ROOT/AGENTS.md" "$SOURCE_DIR/AGENTS.md"
  fi
  # Skills are merged per-skill into <qoder_root>/skills/ — remove only the
  # symlinks that point into our source, leaving the user's own skills.
  remove_merged_skills "$qoder_root/skills" "$SOURCE_DIR/skills"
  # Subagents live in <qoder_root>/agents/.
  uninstall_subagents "$qoder_root/agents"
}

# uninstall_pi_extensions: remove the skill-bundled extension DIRECTORY symlinks
# we created in ~/.pi/agent/extensions/ (install_pi_extensions symlinks
# <skill>/extension/ as extensions/<skill>). Only removes symlinks pointing into
# our SOURCE_DIR/skills/*/extension/ (safe against user-owned extensions,
# mirrors remove_merged_skills() pattern).
uninstall_pi_extensions() {
  local dst_ext_dir="$1"
  [[ -d "$dst_ext_dir" ]] || return 0

  shopt -s nullglob
  local src_ext_dir link current target_abs skill_name
  for src_ext_dir in "$SOURCE_DIR"/skills/*/extension; do
    [[ -d "$src_ext_dir" ]] || continue
    skill_name="$(basename "$(dirname "$src_ext_dir")")"
    link="$dst_ext_dir/$skill_name"
    target_abs="$(abs_path "$src_ext_dir")"
    [[ -L "$link" ]] || continue
    current="$(readlink "$link")"
    if [[ "$current" == "$target_abs" ]]; then
      run rm "$link"
      log_ok "removed extension symlink: $link"
    else
      log_warn "skipping extension symlink (not ours): $link -> $current"
    fi
  done
  shopt -u nullglob
}

# uninstall_subagents: remove symlinks we created in ~/.agents/ (or in an
# explicit destination dir, used by uninstall_qoder).
# Only removes symlinks pointing into our SOURCE_DIR/agents/ (safe against
# user-owned subagents, mirrors remove_merged_skills() pattern).
uninstall_subagents() {
  local src_agents_dir="$SOURCE_DIR/agents"
  [[ -d "$src_agents_dir" ]] || return 0

  local dst_agents_dir="${1:-$TARGET_ROOT/${DIR_AGENTS}}"
  [[ -d "$dst_agents_dir" ]] || return 0

  shopt -s nullglob
  local removed=0
  for agent_path in "$src_agents_dir"/*.md; do
    local name
    name="$(basename "$agent_path")"
    local link="$dst_agents_dir/$name"
    if [[ -L "$link" ]]; then
      local target
      target="$(readlink "$link")"
      if [[ "$target" == "$src_agents_dir/$name" ]] || [[ "$target" == "$(abs_path "$agent_path")" ]]; then
        run rm "$link"
        log_ok "removed subagent: $link"
        removed=$((removed + 1))
      else
        log_warn "skipping subagent (not ours): $link -> $target"
      fi
    fi
  done
  shopt -u nullglob

  if (( removed > 0 )); then
    log_info "subagents uninstalled: $removed"
  fi
}

uninstall_agents_dir() {
  remove_managed_path "$TARGET_ROOT/${DIR_AGENTS}/tree_monstor" tree
}

# ---------- Main ----------
main() {
  parse_args "$@"
  resolve_source
  resolve_target_root
  resolve_agents

  log_info "Source : $SOURCE_DIR"
  log_info "Mode   : $MODE"
  log_info "Target : $TARGET_ROOT"
  log_info "Agents : ${AGENTS[*]}"
  if [[ $DRY_RUN -eq 1 ]]; then
    log_info "(dry-run: no changes will be made)"
  fi

  if [[ $UNINSTALL -eq 1 ]]; then
    log_info "Action : uninstall"
    print_plan
    confirm || { log_warn "Aborted."; exit 1; }
    do_uninstall
    log_ok "Uninstall complete."
    exit 0
  fi

  log_info "Action : install"
  print_plan
  confirm || { log_warn "Aborted."; exit 1; }

  for agent in "${AGENTS[@]}"; do
    case "$agent" in
      claude)
        install_claude
        ;;
      pi)
        install_pi
        ;;
      qoder)
        install_qoder
        ;;
      antigravity)
        install_antigravity
        ;;
      *)      log_warn "Unknown agent '$agent' — skipping"; ;;
    esac
  done

  if [[ $INSTALL_AGENTS_DIR -eq 1 ]]; then
    install_agents_dir
  fi

  log_ok "Install complete."
}

main "$@"
