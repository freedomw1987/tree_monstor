---
name: dav-technical-proposal-diagrams
description: dav-technical-proposal 的「架構圖能力」附件：圖種對應章節、每張圖嘅內容要求、draw.io（2.1 系統架構圖同 2.4 基礎設施拓撲圖都用 .drawio）寫法與匯出、Mermaid（流程／遷移圖）防錯、圖檔可讀性量測同交付路徑規則。
---

# Dav Technical Proposal — 架構圖

> 本檔承載「做圖」嘅能力：邊一節要畫邊種圖、點寫先出得、圖檔點交付。
> 產出位置：**只喺 Technical Solution 章**（架構／操作流程／基礎設施／遷移），唔散落喺背景同實施章節。
> 兩條出圖路線 —— **架構圖 = draw.io**：**2.1 系統技術架構圖同 2.4 基礎設施拓撲圖兩種都用 `.drawio` 檔（mxfile XML）**，
> 可喺 draw.io 桌面版打開再編輯，可用 CLI 匯出 PNG／SVG／PDF；
> **流程／遷移圖（2.2.1、2.6.3）= Mermaid code block**（零依賴、正文直接渲染）。
> 交付版（Word／PDF）架構圖用 `.drawio` 匯出 PNG、流程圖用 Mermaid 匯出 PNG，而且**一律唔印圖檔路徑** → 規則見 §4。

## §1 圖種對應（**有內容先畫**）

- **2.1 System Technical Architecture** — 系統架構圖（**draw.io `.drawio`**）：分層（前端／後端／整合／基建）、組件關係、對外接口、資料流；資料流可另附時序圖（同一節最多一張）
- **2.2.1 User Surface** — 主要操作流程圖（Mermaid；方向按可讀性定）：每類使用者嘅入口 → 主要操作 → 結果；只畫主路徑，唔畫所有分支
- **2.4 Infrastructure Requirement** — 基礎設施拓撲圖（**draw.io `.drawio`**）：環境邊界、負載平衡／應用／資料區、網絡區段、第三方服務
- **2.6.3 Migration Process** — 遷移流程圖（Mermaid；方向按可讀性定）；需要講清對賬時序先用時序圖，唔好兩種都畫
- **2.3 Non Functional Requirement** — 可選：容量／流量模型圖；冇量化資料就唔畫
- **Mermaid 流程圖方向（Word／PDF 可讀性）** — 節點 ≤4 用 `graph LR`；節點 ≥5 用 `graph TB`
  - 或用多個 `subgraph`（內設 `direction TB`）分欄，令長鏈變成 2–3 欄
  - 輸出比例唔好超過 3:1，否則喺 A4 直度會變成睇唔清嘅扁條
  - 字級用 `%%{init: {"themeVariables": {"fontSize": "22px"}}}%%` 加大
- **唔畫嘅情況** — 冇資料／資料未確認／只為「睇落完整」→ 唔畫；喺該節寫明「圖待補：需要咩資料先畫得」

## §2 每張圖嘅內容要求（逐項過）

- **有標題** — 圖前一行寫 `- **圖 N — <圖名>**`（用列表項，唔好寫成淨一行粗體），序號跟章節順序（圖 1、圖 2…）；圖下**唔寫**圖檔路徑
- **有圖例** — 節點按類型著色（前端藍／後端綠／整合橙／基建灰／外部紫），並於圖下用一行講明顏色含義
- **節點名同正文一致** — 圖上嘅模組名、系統名一定要同 2.2.2／2.4 正文用同一個名，唔准圖文兩套名
- **節點標籤＝名稱 ＋ 職責** — 唔好淨寫名；例「交易對賬服務／逐筆對賬與差異標記」（draw.io 用 `<br>` 斷行）
- **邊有方向** — 箭頭標資料流方向；可選／非同步路徑用虛線（draw.io 邊 style 加 `dashed=1`）
- **圖唔代替文字** — 圖後保留文字解說段（架構圖後要有「資料流」說明）
- **圖上唔涉密** — 唔寫密碼、連線字串、**內網 IP**、機房機號、客戶真實識別資料（用戶另有指示先放）
- **責任邊界要入圖** — 邊個服務商、邊啲喺邊個平台納管，圖例或節點要講明（改咗邊界，圖要同步改）

## §3a draw.io 寫法規則（**2.1 系統架構圖 ＋ 2.4 基礎設施拓撲圖**）

- **兩種架構圖都用 `.drawio`** — 直接寫 mxfile XML；每個節點／邊係一個 `<mxCell>`

  ```xml
  <mxfile><diagram name="…"><mxGraphModel><root><mxCell id="0"/><mxCell id="1" parent="0"/>…</root></mxGraphModel></diagram></mxfile>
  ```

- **節點**

  ```xml
  <mxCell id="n1" value="名稱&lt;br&gt;職責" style="rounded=1;whiteSpace=wrap;fillColor=#d3f9d8;strokeColor=#2f9e44;" vertex="1" parent="1"><mxGeometry x="…" y="…" width="…" height="…" as="geometry"/></mxCell>
  ```

- **邊** — 箭頭方向＝`source`→`target`

  ```xml
  <mxCell id="e1" value="資料流" style="edgeStyle=orthogonalEdgeStyle;dashed=1;" edge="1" parent="1" source="n1" target="n2"><mxGeometry relative="1" as="geometry"/></mxCell>
  ```

- **分層** — 用容器／group：分層同環境邊界用大 rectangle（`container=1`）＋子節點 `parent` 指向該容器 id；容器標題寫入 value
- **著色** — `fillColor`／`strokeColor` 對應圖例五色：前端 `#e7f5ff`／`#1971c2`、後端 `#d3f9d8`／`#2f9e44`、
  整合 `#fff4e6`／`#e67700`、基建 `#f8f9fa`／`#868e96`、外部 `#f3d9fa`／`#862e9c`
- **XML 轉義** — 屬性值內 `&` `<` `>` `"` 要轉義（`&amp;` `&lt;` `&gt;` `&quot;`）；節點內換行寫 `&lt;br&gt;`（render 出 `<br>`）；中文標籤直接寫
- **驗收** — 出檔後用 draw.io 桌面版打開（`drawio <file>.drawio` 或雙擊）睇分層、箭頭、圖例；CLI 匯出見 §4
- **唔准** 用截圖／貼圖代替 `.drawio` 源檔；源檔要可再編輯

## §3b Mermaid 語法防錯（**流程／遷移圖 2.2.1、2.6.3**）

- **括號**：文字含 `(` `)` → 整句用雙引號包住，例 `A["交易服務（核心）"]`；資料庫柱體寫 `pg[("PostgreSQL 15")]`
- **引號**：文字入面唔好用英文雙引號 → 改用「」『』
- **數字加點**：文字唔好寫 `1. 感知`（會被當 list 語法）→ 寫 `1.感知`／`① 感知`／`(1) 感知`
- **subgraph**：一律 `subgraph fe["前端層"]`（ID ＋ 引號顯示名）；引用時用 ID `fe`，唔用顯示名
- **節點 ID**：只用英數字 ＋ 底線；唔用 `end`、`graph`、`class`、`subgraph` 做 ID
- **換行**：節點內換行用 `<br/>`，唔好直接斷行；**唔好用 `<>` 做佔位符**（`<` 會被當 HTML 標籤）
- **箭頭**：`-->` 主流程、`-.->` 可選／非同步、`==>` 主幹強調；邊上標籤寫 `-->|交易資料|`
- **著色**：統一用 `classDef` ＋ `class`／`:::`；文字唔用 emoji；中文標籤避免用半角 `:`（同標籤語法衝突）
- **驗證**：出圖後必須確認渲染 —— 有 Mermaid CLI 就 `mmdc -i x.mmd -o x.svg`；冇就逐項對上面 8 條，並喺交付自查打勾

## §4 圖檔匯出、可讀性同交付

- **真相** — 2.1／2.4 架構圖＝assets 目錄嘅 `.drawio` 源檔（可 diff、可版本控制、可再編輯）；流程圖＝工作版正文 mermaid code block
- **位置與命名** — `docs/proposal/assets/<client>-<project>/`，檔名同「圖 N」對應；
  2.1 存 `fig-<N>-<slug>.drawio`（例 `fig-1-system-architecture.drawio`）、
  2.4 存 `fig-<N>-<slug>.drawio`（例 `fig-3-infrastructure-topology.drawio`）；
  匯出檔同源檔同名再加 `.png`／`.svg`／`.pdf`
- **draw.io CLI 匯出** — `drawio -x -f png -e -b 10 -o out.png in.drawio`
  - `-x` 匯出、`-f png|svg|pdf` 選格式、`-e` 將圖嵌入 PNG（之後仍改得）、`-b 10` 留 10px 邊界
  - ⚠️ 部分機器（desktop 首次啟動／無 GUI session）CLI 會**卡住** —— 卡住就改用桌面版 GUI **File → Export as** 匯出；**匯出失敗唔阻礙先交 `.drawio` 源檔**，交付說明寫明
  - Word／PDF 用 PNG（或 PDF）；可另出 SVG 俾網頁；同一張圖各格式要同一版面
- **Mermaid 匯出（流程圖）** — 先出 SVG 讀佢嘅 `viewBox` 尺寸，再用同一尺寸出 PNG（`-w W -H H`）；唔同視窗渲染會令 PNG 同 SVG 版面唔一樣
- **`sequenceDiagram` 嘅字級調唔郁版面** — `fontSize`／`actorFontSize` 唔會改變 Mermaid 嘅版面量度；時序圖要清就要收窄節點、訊息文字、間距，唔係加字級
- **可讀性要量** — 實際字級 ≈ `字級 ÷ 畫布寬度 × 頁寬(in) × 72`；直向頁下限 6pt、橫向頁下限 8pt；低過就要收標籤或改版面
- **按長寬比揀頁向** — 闊圖（長寬比 >1.3）放橫向頁，瘦高圖放直向頁；Word 產出時頁向處理見 `delivery.md` §2
- **路徑註記只寫工作版** — 交付版 Markdown／Word／PDF 一律唔出現「圖檔：…」路徑文字
- **交付版 Markdown 換圖** — 交付版把 mermaid code block 換成圖片引用（唔留 code block，否則 pandoc 當文字印出）：
  - `![圖 N — <圖名>](assets/<client>-<project>/fig-<N>-<slug>.png)`；2.1／2.4 用 `.drawio` 匯出 PNG，流程圖用 Mermaid PNG
- **交稿前驗一致** — 由 `.drawio` 源檔／Mermaid 重新匯出，比對 PNG／SVG 資產（MD5 或尺寸比例），確認圖唔係舊版殘留
- **唔准** 用 ASCII 框圖代替（讀唔到、唔可 diff、版本追蹤差）

## §5 其他格式（用戶明確要求先出）

- **預設** — 2.1／2.4 一律 draw.io `.drawio`；唔預設出互動 HTML
- **互動式架構圖** — 用戶要求先另出：可另裝外部 skill `archify` 出互動 HTML（開源、Apache-2.0）；
  節點名／分層／連線必須同 `.drawio` 源檔一致

  ```bash
  node <archify>/bin/archify.mjs finalize architecture <candidate.json> <output.html> --quality showcase --json
  ```

- **邊界** — 互動 HTML 係加碼、唔取代 `.drawio` 源檔同正文；唔帶未確認數字；交付版唔寫 HTML 檔名／路徑

## §6 圖相關自查（併入交付前自查清單）

- 每張圖都有「圖 N — 名稱」標題，序號連續、無重複
- 圖種同章節對：2.1／2.4 用 `.drawio` 架構圖；2.2.1／2.6.3 用 Mermaid 流程圖
- 節點名同正文一致；每個節點有職責；圖後有文字解說；責任邊界同正文一致
- 2.1／2.4 有 `.drawio` 源檔（唔係淨截圖）；已過 §3a（mxfile 結構、轉義、分層容器、`dashed`、`source`／`target`）；已用 draw.io 開過睇得通
- 流程圖已過 §3b 8 條；有 Mermaid CLI 就渲染驗證
- 圖內文字量測過可讀性（直向 ≥6pt、橫向 ≥8pt）；PNG 同 SVG 版面一致
- 圖上無秘密資料、無內網 IP；圖內無未確認數字（未確認就唔畫，唔喺圖上標待確認）
- 交付版（Markdown／docx／pdf）冇圖檔路徑；交付版圖源係匯出 PNG，已過可讀性量測
