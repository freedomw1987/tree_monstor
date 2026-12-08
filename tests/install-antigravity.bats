#!/usr/bin/env bats
#
# tests/install-antigravity.bats
#
# Google Antigravity CLI（`agy`）安裝支援的驗收測試。
#
# 對應的實作決策（來源：Antigravity CLI 內建 customization 文件 ＋ 本機實測 v1.5.25）：
#   - 全域 customization 根：~/.gemini/config/  → rules/ + skills/ + agents/
#   - 專案層 customization 根：<project>/.agents/ → rules/ + skills/
#   - rules/*.md **必須**有 frontmatter `trigger: always_on`，否則唔會被載入
#     （實測：冇 frontmatter 嘅 rule 檔 → agent 完全睇唔到）
#   - rule 檔可以用 `@[label](abs path)` include 另一個檔（可指向工作區以外嘅絕對路徑）
#   - skills：每個 skill 一個目錄（內含 SKILL.md）；symlink 過嘅目錄一樣發現到
#   - subagents：~/.gemini/config/agents/<name>.md —— 但 tree_monstor 嘅 agents/*.md
#     靠 pi-only 工具（ctx_status / ctx_compact）→ 暫時唔裝
#
# 覆蓋範圍：全域／專案層／target 三種 scope、alias（agy）、merge 行為、冪等、
# 安裝與卸載安全性（絕不覆寫使用者自己嘅 rule 檔／skill）。

setup() {
  load 'helpers/test-env'
  setup_test_env
}

teardown() {
  teardown_test_env
}

# create_user_antigravity_skill <name>
# 在 ~/.gemini/config/skills/ 放一個使用者自有的 skill（安裝／卸載都要保留）。
create_user_antigravity_skill() {
  local name="$1"
  mkdir -p "$TEST_HOME/.gemini/config/skills/$name"
  cat > "$TEST_HOME/.gemini/config/skills/$name/SKILL.md" <<EOF
# $name
Owned by the user. Must survive install and uninstall.
EOF
}

# create_user_rule <path>
# 放一個使用者自己寫嘅 rule 檔（冇我哋嘅 marker → 卸載唔可以刪）。
create_user_rule() {
  local path="$1"
  mkdir -p "$(dirname "$path")"
  cat > "$path" <<'EOF'
---
trigger: always_on
---
# My own rule. Owned by the user. Must survive install and uninstall.
EOF
}

# ---------- 全域安裝 ----------

@test "AGY-1: --global --agent antigravity writes an always-on rule that includes the source AGENTS.md" {
  run run_install --global --agent antigravity --yes
  [ "$status" -eq 0 ]

  local rule="$TEST_HOME/.gemini/config/rules/tree_monstor.md"
  assert_path_is_file "$rule"
  # ⚠️ frontmatter 必須喺檔案最頭（否則 rule 唔會被載入 —— 實測結論）
  assert_file_contains "$rule" "trigger: always_on"
  head -1 "$rule" | grep -F -q -- '---' || {
    echo "FAIL: rule 檔第一行必須係 YAML frontmatter 嘅 ---" >&2
    return 1
  }
  # include 必須指向源碼 AGENTS.md（絕對路徑）
  assert_file_contains "$rule" "@[tree_monstor AGENTS.md]($TEST_SOURCE/AGENTS.md)"
}

@test "AGY-2: --global --agent antigravity merges per-skill symlinks into ~/.gemini/config/skills/" {
  run run_install --global --agent antigravity --yes
  [ "$status" -eq 0 ]

  [ -d "$TEST_HOME/.gemini/config/skills" ]
  [ ! -L "$TEST_HOME/.gemini/config/skills" ]
  assert_path_is_symlink "$TEST_HOME/.gemini/config/skills/dav-planner"  "$TEST_SOURCE/skills/dav-planner"
  assert_path_is_symlink "$TEST_HOME/.gemini/config/skills/dav-designer" "$TEST_SOURCE/skills/dav-designer"
}

@test "AGY-3: --agent antigravity installs ONLY antigravity parts (no .claude / .pi / .qoder)" {
  run run_install --global --agent antigravity --yes
  [ "$status" -eq 0 ]

  assert_path_exists "$TEST_HOME/.gemini/config/rules/tree_monstor.md"
  [ ! -e "$TEST_HOME/.claude" ]
  [ ! -e "$TEST_HOME/.pi" ]
  [ ! -e "$TEST_HOME/.qoder" ]
}

@test "AGY-4: default install covers antigravity too (all supported agents)" {
  run run_install --global --yes
  [ "$status" -eq 0 ]

  assert_path_exists "$TEST_HOME/.gemini/config/rules/tree_monstor.md"
  assert_path_is_symlink "$TEST_HOME/.gemini/config/skills/dav-planner" "$TEST_SOURCE/skills/dav-planner"
  # 既有 agent 不得因此被漏掉
  assert_path_exists "$TEST_HOME/.claude/CLAUDE.md"
  assert_path_exists "$TEST_HOME/.pi/agent/AGENTS.md"
  assert_path_exists "$TEST_HOME/.qoder/AGENTS.md"
}

@test "AGY-5: --agent agy is an accepted alias for antigravity" {
  run run_install --global --agent agy --yes
  [ "$status" -eq 0 ]

  assert_path_exists "$TEST_HOME/.gemini/config/rules/tree_monstor.md"
  assert_path_is_symlink "$TEST_HOME/.gemini/config/skills/dav-planner" "$TEST_SOURCE/skills/dav-planner"
  # alias 要正規化，唔可以裝成另一個（不存在嘅）agent
  [ ! -e "$TEST_HOME/.agy" ]
}

# ---------- 專案層安裝 ----------

@test "AGY-6: --local installs .agents/rules/ + .agents/skills/ into cwd and leaves ~/.gemini alone" {
  local proj="$TEST_TMP_DIR/proj"
  mkdir -p "$proj"
  cd "$proj"

  run run_install --local --agent antigravity --yes
  [ "$status" -eq 0 ]

  assert_path_is_file "$proj/.agents/rules/tree_monstor.md"
  assert_file_contains "$proj/.agents/rules/tree_monstor.md" "@[tree_monstor AGENTS.md]($TEST_SOURCE/AGENTS.md)"
  # 專案層 skills = **複製**（唔係 symlink）：
  # Antigravity 嘅工作區 loader 會跳過指向工作區以外嘅 symlink（實測）
  assert_path_is_file "$proj/.agents/skills/dav-planner/SKILL.md"
  if [[ -L "$proj/.agents/skills/dav-planner" ]]; then
    echo "FAIL: 專案層 skills 唔應該係 symlink（Antigravity 會跳過指向工作區以外嘅 symlink）" >&2
    return 1
  fi
  # 副本帶 marker → 卸載時先知邊個係我哋嘅
  assert_path_is_file "$proj/.agents/skills/dav-planner/.tree-monstor-managed"
  # 專案層唔應該掂使用者層
  [ ! -e "$TEST_HOME/.gemini" ]
}

@test "AGY-7: --local does NOT create <project>/AGENTS.md (project keeps ownership of that file)" {
  local proj="$TEST_TMP_DIR/proj"
  mkdir -p "$proj"
  cd "$proj"

  run run_install --local --agent antigravity --yes
  [ "$status" -eq 0 ]

  [ ! -e "$proj/AGENTS.md" ]
}

@test "AGY-8: --target installs into the target dir" {
  local target="$TEST_TMP_DIR/my-project"
  mkdir -p "$target"

  run run_install --target "$target" --agent antigravity --yes
  [ "$status" -eq 0 ]

  assert_path_is_file "$target/.agents/rules/tree_monstor.md"
  assert_path_is_file "$target/.agents/skills/dav-planner/SKILL.md"
  if [[ -L "$target/.agents/skills/dav-planner" ]]; then
    echo "FAIL: 專案層 skills 唔應該係 symlink（Antigravity 會跳過指向工作區以外嘅 symlink）" >&2
    return 1
  fi
}

# ---------- 卸載安全性 ----------

@test "AGY-9: --uninstall removes our rule file + skill symlinks but keeps user-owned skills" {
  create_user_antigravity_skill "user-agy-skill"

  run run_install --global --agent antigravity --yes
  [ "$status" -eq 0 ]
  assert_path_exists "$TEST_HOME/.gemini/config/rules/tree_monstor.md"

  run run_install --uninstall --global --agent antigravity --yes
  [ "$status" -eq 0 ]

  [ ! -e "$TEST_HOME/.gemini/config/rules/tree_monstor.md" ]
  [ ! -L "$TEST_HOME/.gemini/config/skills/dav-planner" ]
  [ ! -L "$TEST_HOME/.gemini/config/skills/dav-designer" ]
  # 使用者自己的 skill 必須活著
  assert_path_is_file "$TEST_HOME/.gemini/config/skills/user-agy-skill/SKILL.md"
}

@test "AGY-10: --uninstall keeps a user-owned rule file that we never created" {
  create_user_rule "$TEST_HOME/.gemini/config/rules/my-own-rule.md"

  run run_install --global --agent antigravity --yes
  [ "$status" -eq 0 ]
  run run_install --uninstall --global --agent antigravity --yes
  [ "$status" -eq 0 ]

  assert_path_is_file "$TEST_HOME/.gemini/config/rules/my-own-rule.md"
  assert_file_contains "$TEST_HOME/.gemini/config/rules/my-own-rule.md" "Owned by the user"
}

@test "AGY-11: --uninstall (project scope) removes the project rule file + copied skills we created" {
  local proj="$TEST_TMP_DIR/proj"
  mkdir -p "$proj"
  cd "$proj"

  run run_install --local --agent antigravity --yes
  [ "$status" -eq 0 ]
  assert_path_is_file "$proj/.agents/rules/tree_monstor.md"
  assert_path_is_file "$proj/.agents/skills/dav-planner/SKILL.md"

  run run_install --uninstall --local --agent antigravity --yes
  [ "$status" -eq 0 ]

  [ ! -e "$proj/.agents/rules/tree_monstor.md" ]
  [ ! -e "$proj/.agents/skills/dav-planner" ]
}

@test "AGY-11b: --uninstall (project scope) keeps a user-owned skill dir in .agents/skills/" {
  local proj="$TEST_TMP_DIR/proj"
  mkdir -p "$proj/.agents/skills/my-own-skill"
  echo "# my own skill" > "$proj/.agents/skills/my-own-skill/SKILL.md"
  cd "$proj"

  run run_install --local --agent antigravity --yes
  [ "$status" -eq 0 ]

  run run_install --uninstall --local --agent antigravity --yes
  [ "$status" -eq 0 ]

  assert_path_is_file "$proj/.agents/skills/my-own-skill/SKILL.md"
}

@test "AGY-11c: a user-owned skill dir with the same name is not overwritten (project scope)" {
  local proj="$TEST_TMP_DIR/proj"
  mkdir -p "$proj/.agents/skills/dav-planner"
  echo "# my own dav-planner" > "$proj/.agents/skills/dav-planner/SKILL.md"
  cd "$proj"

  run run_install --local --agent antigravity --yes
  [ "$status" -eq 0 ]

  assert_file_contains "$proj/.agents/skills/dav-planner/SKILL.md" "my own dav-planner"
  [ ! -f "$proj/.agents/skills/dav-planner/.tree-monstor-managed" ]
}

@test "AGY-11d: a pre-existing (broken) symlink in .agents/skills does not abort the install" {
  local proj="$TEST_TMP_DIR/proj"
  mkdir -p "$proj/.agents/skills" "$TEST_TMP_DIR/gone"
  # 指向一個唔存在嘅目錄（斷鏈）—— 之前跑 --local 嘅測試會留低呢種殘留
  ln -s "$TEST_TMP_DIR/gone/some-skill" "$proj/.agents/skills/dav-planner"
  cd "$proj"

  run run_install --local --agent antigravity --yes
  # ⚠️ 安裝唔可以中斷（之前會 mkdir 失敗 → 整個 install 死）
  [ "$status" -eq 0 ] || {
    echo "FAIL: 斷鏈 symlink 令安裝中斷：" >&2
    printf '%s\n' "$output" >&2
    return 1
  }
  # 用戶嘅 symlink 唔可以郁
  assert_path_is_symlink "$proj/.agents/skills/dav-planner" "$TEST_TMP_DIR/gone/some-skill"
  # 其他 skill 照常安裝
  assert_path_is_file "$proj/.agents/skills/dav-designer/SKILL.md"
}

@test "AGY-12: --uninstall --local in a project that never had antigravity installed exits 0" {
  local proj="$TEST_TMP_DIR/proj"
  mkdir -p "$proj"
  cd "$proj"

  run run_install --uninstall --local --agent antigravity --yes
  [ "$status" -eq 0 ]

  [ ! -e "$proj/.agents/rules/tree_monstor.md" ]
}

# ---------- 其它行為 ----------

@test "AGY-13: --dry-run --agent antigravity prints the plan and creates nothing" {
  run run_install --global --agent antigravity --dry-run
  [ "$status" -eq 0 ]

  [ ! -e "$TEST_HOME/.gemini" ]
  printf '%s\n' "$output" | grep -F -q ".gemini"
  # F7：dry-run 的計畫必須描述「真實會做的事」＝ per-skill merge
  printf '%s\n' "$output" | grep -F -q "per-skill"
  if printf '%s\n' "$output" | grep -F -q "symlink created"; then
    echo "FAIL: dry-run claims a symlink was created" >&2
    return 1
  fi
}

@test "AGY-14: installing twice is idempotent (no error, same state)" {
  run run_install --global --agent antigravity --yes
  [ "$status" -eq 0 ]

  run run_install --global --agent antigravity --yes
  [ "$status" -eq 0 ]

  assert_path_is_symlink "$TEST_HOME/.gemini/config/skills/dav-planner" "$TEST_SOURCE/skills/dav-planner"
  assert_path_is_file "$TEST_HOME/.gemini/config/rules/tree_monstor.md"
  # 第二次唔應該再「覆寫」rule 檔（否則每次跑都改檔 → 非冪等）
  if printf '%s\n' "$output" | grep -F -q "will overwrite"; then
    echo "FAIL: 第二次安裝仍然覆寫 rule 檔（非冪等）" >&2
    return 1
  fi
}

@test "AGY-15: merge mode preserves user skills already in ~/.gemini/config/skills/" {
  create_user_antigravity_skill "user-agy-skill"

  run run_install --global --agent antigravity --yes
  [ "$status" -eq 0 ]

  assert_path_is_file "$TEST_HOME/.gemini/config/skills/user-agy-skill/SKILL.md"
  assert_path_is_symlink "$TEST_HOME/.gemini/config/skills/dav-planner" "$TEST_SOURCE/skills/dav-planner"
}

@test "AGY-16: a user-owned skill with the same name is not overwritten" {
  mkdir -p "$TEST_HOME/.gemini/config/skills/dav-planner"
  echo "# my own dav-planner" > "$TEST_HOME/.gemini/config/skills/dav-planner/SKILL.md"

  run run_install --global --agent antigravity --yes
  [ "$status" -eq 0 ]

  assert_file_contains "$TEST_HOME/.gemini/config/skills/dav-planner/SKILL.md" "my own dav-planner"
  if [[ -L "$TEST_HOME/.gemini/config/skills/dav-planner" ]]; then
    echo "FAIL: installer symlinked over the user-owned skill" >&2
    return 1
  fi
}

@test "AGY-17: a foreign per-skill symlink in ~/.gemini/config/skills is not repointed" {
  mkdir -p "$TEST_HOME/.gemini/config/skills" "$TEST_TMP_DIR/my-skill"
  echo "# mine" > "$TEST_TMP_DIR/my-skill/SKILL.md"
  ln -s "$TEST_TMP_DIR/my-skill" "$TEST_HOME/.gemini/config/skills/dav-planner"

  run run_install --global --agent antigravity --yes
  [ "$status" -eq 0 ]

  assert_path_is_symlink "$TEST_HOME/.gemini/config/skills/dav-planner" "$TEST_TMP_DIR/my-skill"
  assert_path_is_file "$TEST_HOME/.gemini/config/skills/dav-planner/SKILL.md"
  # 其他 skills 仍然照常安裝（不能因為一個衝突就整批不裝）
  assert_path_is_symlink "$TEST_HOME/.gemini/config/skills/dav-designer" "$TEST_SOURCE/skills/dav-designer"
}

@test "AGY-18: an unknown --agent name fails loudly (exit 2) instead of silently skipping" {
  run run_install --global --agent antigravity-typo --yes
  [ "$status" -eq 2 ]
  printf '%s\n' "$output" | grep -F -q "antigravity-typo"
  [ ! -e "$TEST_HOME/.gemini" ]
}

@test "AGY-19: --agent all installs claude, pi, qoder and antigravity" {
  run run_install --global --agent all --yes
  [ "$status" -eq 0 ]

  assert_path_exists "$TEST_HOME/.claude/CLAUDE.md"
  assert_path_exists "$TEST_HOME/.pi/agent/AGENTS.md"
  assert_path_exists "$TEST_HOME/.qoder/AGENTS.md"
  assert_path_exists "$TEST_HOME/.gemini/config/rules/tree_monstor.md"
}

@test "AGY-20: --help documents the antigravity agent" {
  run run_install --help
  [ "$status" -eq 0 ]
  [[ "$output" == *"antigravity"* ]]
}

@test "AGY-21: the rule include path is absolute (a relative path would resolve to nothing)" {
  run run_install --global --agent antigravity --yes
  [ "$status" -eq 0 ]

  local rule="$TEST_HOME/.gemini/config/rules/tree_monstor.md"
  printf '%s\n' "$(cat "$rule")" | grep -qE '@\[tree_monstor AGENTS\.md\]\(/[^[:space:]]+/AGENTS\.md\)' || {
    echo "FAIL: rule 檔嘅 include 唔係絕對路徑：" >&2
    cat "$rule" >&2
    return 1
  }
}

@test "AGY-22: the source AGENTS.md is referenced (not copied) so edits propagate immediately" {
  run run_install --global --agent antigravity --yes
  [ "$status" -eq 0 ]

  local rule="$TEST_HOME/.gemini/config/rules/tree_monstor.md"
  # rule 檔唔係 symlink（要帶 frontmatter），但必須 include 源碼路徑
  if [[ -L "$rule" ]]; then
    echo "FAIL: rule 檔唔應該係 symlink（會失去 frontmatter → rule 唔會被載入）" >&2
    return 1
  fi
  assert_file_contains "$rule" "$TEST_SOURCE/AGENTS.md"
}
