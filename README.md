# tree_monstor

[![CI](https://github.com/freedomw1987/tree_monstor/actions/workflows/ci.yml/badge.svg)](https://github.com/freedomw1987/tree_monstor/actions/workflows/ci.yml)

> **CI 係偵測器，唔係閘**（TMO-084，2026-10-27）：本 repo 係平時自用嘅技能庫，閘喺本機 ——
> 探針全綠 ＋ lint 0 issue ＋ mutant 全死 ＋ 改規範自查行數上限（V03；代碼改動嘅品質把關走 `dav-developer`／`dav-reviewer` skill 嘅 Gate）。一條指令跑齊：
> `bash scripts/check-all.sh`。CI 仍然會跑（跨環境偵測用），但**唔阻 merge**。
>
> **dav-developer 嘅 CI 完全唔喺 GitHub 跑**（2026-10-27 用戶決策）：改用本機 runner
> `bash skills/dav-jev-oracle/PoC/run_ci.sh all`（`probes`／`pipeline`／`matrix`／`cleanup-scan`）。

`tree_monstor` 是給 AI coding agents（Claude Code、Pi Agent、Qoder、Google Antigravity CLI 等）的**工作 SOP + skills**。
本專案嘅專屬術語統一喺 [`docs/glossary_list.md`](docs/glossary_list.md)：新寫嘅文件用表內「術語」欄嘅寫法，
唔用「勿用寫法」清單入面嘅講法；發現新術語 → A-Z 插入同一張表。
`install.sh` 把它 expose 到 agent 的讀取路徑（全域或專案層），以 symlink 為主，改源檔即時生效。

## Quick Start

```bash
chmod +x install.sh        # 一次性（如果檔案沒執行權限）
./install.sh               # 全域裝給 Claude Code + Pi Agent + Qoder + Antigravity CLI
```

## 本機開發前置（想在這個 repo 跑測試才需要）

```bash
brew install bash                                # macOS 內建 /bin/bash 是 3.2；測試要 5.x（ubuntu CI 即是）
bash skills/dav-jev-oracle/PoC/setup-venv.sh   # 建 PoC/.venv（v2.1-jev-poc.bats 的 40 條需要）
```

少這兩步時本機會**大幅報紅且難以看懂**：缺 venv ⇒ 43 條紅；用 bash 3.2 ⇒ 部分 CJK 測試名被
**靜默丟棄**（結尾會出現 `Executed N instead of expected M`，跑到的條數少於預期），
而 CI 全綠 —— 最容易被誤判成「程式壞了」。兩者都不 skip，每條失敗會自己印出修復指令。

bats 另外要**釘版 `v1.14.0`**（發行版會漂移）。完整前置、clean clone 的預期紅燈數、
單獨跑某個靜態鎖 → [docs/install-reference.md 開發 / 測試](docs/install-reference.md#開發--測試)。

## Usage

```bash
./install.sh [options]
```

| 旗標 | 說明 |
|---|---|
| `--global` | 裝到 `$HOME`（**預設**） |
| `--local` | 裝到當前目錄 |
| `--target <path>` | 裝到指定路徑 |
| `--agent <claude\|pi\|qoder\|antigravity\|all>` | 只裝給指定 agent（可重複；預設全部都裝）。`agy` = `antigravity` 嘅別名 |
| `--uninstall` | 卸載（只刪腳本自己建的檔案/連結） |
| `--dry-run` | 只印計畫，不實際執行 |
| `--claude-skills-mode <merge\|replace\|skip>` | `~/.claude/skills` 已存在時的策略（預設 `merge`，保留你原有 skills） |
| `-y` / `-q` | 跳過確認 / 安靜模式 |

常用範例：

```bash
./install.sh --agent claude     # 只裝 Claude Code
./install.sh --agent qoder      # 只裝 Qoder
./install.sh --agent antigravity  # 只裝 Google Antigravity CLI（agy）
./install.sh --local            # 裝到當前專案
./install.sh --dry-run          # 先預覽會做什麼
./install.sh --uninstall        # 卸載全域安裝
```

> **Antigravity 使用者注意**：Antigravity CLI（`agy`）嘅 customization 根喺
> `~/.gemini/config/`（全域）／`<專案>/.agents/`（專案層）。行為準則用
> `rules/tree_monstor.md`（always-on rule，內含指向源碼 `AGENTS.md` 嘅 include），
> **唔會**搶你個 `~/.gemini/config/AGENTS.md`；全域嘅 skills 逐個 symlink 合併入
> `~/.gemini/config/skills/`，你原有嘅 skills 保留。
> ⚠️ 專案層嘅 skills 係**副本**而唔係 symlink（Antigravity 嘅工作區 loader 會跳過
> 指向工作區以外嘅 symlink）→ 改咗源碼要重跑 `./install.sh` 先至同步。
> ⚠️ subagents 暫時唔裝（`agents/*.md` 靠 pi 先有嘅 `ctx_status`／`ctx_compact` 工具）。
> 完整細節 → [docs/install-reference.md](docs/install-reference.md)
>
> **Qoder 使用者注意**：Qoder 的 **IDE 只讀專案層 `AGENTS.md`**（在工作區內搜尋 `**/AGENTS.md`），
> 讀不到使用者層的 `~/.qoder/AGENTS.md`；但 **Qoder CLI 會讀 `~/.qoder/AGENTS.md`**。
> 所以要給 IDE 用請跑 `./install.sh --local`（或 `--target <專案>`）；
> skills 兩種 scope 都能用（`~/.qoder/skills/` / `<專案>/.qoder/skills/`）。
> 完整旗標（`--no-agents-dir`、`--source`、`--version` 等）與所有細節 →
> [docs/install-reference.md](docs/install-reference.md)

## 行為準則與流程

安裝後 agent 會讀到 [`AGENTS.md`](AGENTS.md) —— **它只講「你是誰、怎麼跟你合作」**：

| 章節 | 內容 |
|---|---|
| §1 萬事原則 | 行為基礎：誠實、負責、有承擔、Think Big |
| §1.5 行為紀律 | V01 一次一問、V02 方案必標推薦、V03 改規範自查行數上限（純 markdown 零額外步驟；代碼品質把關走對應 skill 嘅 Gate） |

**流程與 Gate 不在 `AGENTS.md`** —— 它們寫在**各自的 skill** 裡，被觸發時才讀：

| Gate | 承載 skill |
|---|---|
| Gate 1 TDD / Gate 2 lint | [skills/dav-developer](skills/dav-developer/) |
| Gate 3 regression | [skills/dav-developer](skills/dav-developer/) |
| Gate 4 reviewer（人手觸發）| [skills/dav-reviewer](skills/dav-reviewer/) |
| Gate 4 審核 ＋ Gate 4.5 需求對帳（人手觸發）| [skills/dav-reviewer](skills/dav-reviewer/) |

**沒有指定要用哪道 Gate 時，預設就是直接做**（不跑流程、不建 backlog、不寫交付摘要）。

深入閱讀：

- SOP 各階段規則本體 → 喺**各自承載它嘅 skill** 入面（規劃 → `dav-planner`｜設計 → `dav-designer`｜
  執行 → `dav-developer`｜反省 ＋ 提交 → `dav-reviewer`；任務分流 ＋ 違規防線 → `dav-router`）
- Gate 定義（唯一本）：[skills/dav-developer/gates.md](skills/dav-developer/gates.md) ＋ [skills/dav-reviewer/gates.md](skills/dav-reviewer/gates.md)

## Skills

16 個 skill，隨安裝一起 expose；每個的完整規則在 `skills/<name>/SKILL.md`。

| Skill | 一句話 |
|---|---|
| [`dav-planner`](skills/dav-planner/SKILL.md) | 規劃：釐清背景/目的/驗收條件，拆 Backlog（含 INVEST AC） |
| [`dav-designer`](skills/dav-designer/SKILL.md) | 設計：DESIGN.md、system-design.md、PRD、**系統 demo 原型 app**（原型單位 = Surface）|
| [`dav-developer`](skills/dav-developer/SKILL.md) | Gate 1/2/3：依 backlog 先寫測試（紅後綠）→ 埋探針、`REGRESSION_MODE` 自動回歸驗證（自動執行段）|
| [`dav-orca-manager`](skills/dav-orca-manager/SKILL.md) | Orca 項目經理（trust mode）：開 worktree／派 agent worker／追進度／解衝突／安排獨立 review／合併收尾，自己唔落手寫 code |
| [`dav-remotion-3d`](skills/dav-remotion-3d/SKILL.md) | Motion graphic 影片產線：storyboard → 單一時間軸 → Remotion ＋ three.js 3D → **JS 生成配樂** → 決定性出片（產物一律落 project 目錄）|
| [`dav-jev-oracle`](skills/dav-jev-oracle/SKILL.md) | LLM 語意判斷（Jev Oracle）：PoC ＋ 探針 ＋ 信心度報告，可選加深 |
| [`dav-reviewer`](skills/dav-reviewer/SKILL.md) | 人手觸發嘅審核＋交付：Gate 4 品質審核 ＋ Gate 4.5 需求對帳（獨立 subagent 逐條比對；未對上不得宣告完成）→ 交付摘要（對話 ＋ Markdown 詳錄 ＋ 六維度反省 ＋ 需求對帳段）＋ 更新受影響文檔同 `docs/backlog.md`|
| [`dav-router`](skills/dav-router/SKILL.md) | 任務分流 ＋ 防線：一般任務走輕量流程；發現要寫 code 就「任務升級」；跳過 gate／假報通過要即刻停低講 |
| [`dav-think-sow`](skills/dav-think-sow/SKILL.md) | SOW：多輪提問釐清項目範圍 → 產出 SOW Details 內容（產品功能描述、服務工作項、Assumption；中文內文用書面語；自家產品拆「授權」＋「部署與調試」），可選寫入 Excel（`SOW Details` sheet 只有 `Item` ＋ `Description`） |
| [`dav-technical-proposal`](skills/dav-technical-proposal/SKILL.md) | 技術方案書：多輪提問釐清技術需求 → 產出 Technical Proposal（Project Background／Technical Solution／Implementation Plan）工作版 ＋ 交付版；**2.x 架構圖**（系統架構／基礎設施／遷移流程，Mermaid 寫入正文，可選升級互動圖）；條件式章節按規則出現、唔虛構；中文內文書面語 |
| [`dav-wiki`](skills/dav-wiki/SKILL.md) | 文件知識庫化：PDF / 網頁 / OCR / 字幕 → Markdown |
| [`dav-trust`](skills/dav-trust/SKILL.md) | 信任模式：給大目標 + deadline 後自主跑完 SOP 執行段（執行 → 反省 → 提交；規劃 / 設計須啟動前完成；支援中斷續跑 / 用戶叫停）|
| [`ask-me`](skills/ask-me/SKILL.md) | 逐題確認 trust 期間的待決擔憂，回寫 backlog |
| [`dav-skill-creater`](skills/dav-skill-creater/SKILL.md) | 提煉 / 修改 skill，守住 4 段結構、文檔行數限制（主檔 ≤50／子檔 ≤150／context ≤400）|
| [`pptx-slim`](skills/pptx-slim/SKILL.md) | PPTX 就地減重：轉碼影片／重壓圖片、只換媒體重打包、四關驗證（含畫質關） |
| [`dav-self-compact`](skills/dav-self-compact/SKILL.md) | context 聰明區治理：量度使用率、soft／hard block 判定、寫交接筆記、對齊原生自動壓縮，令長任務留喺 <50% |

## 進階

安裝後的檔案結構、設計重點（symlink / 冪等 / 智慧合併 / 安全卸載）、環境變數、疑難排解、開發測試：
→ [docs/install-reference.md](docs/install-reference.md)

## License

Same as parent tree_monstor project.
