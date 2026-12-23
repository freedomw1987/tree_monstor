---
name: dav-technical-proposal-template
description: dav-technical-proposal 的「Technical Proposal markdown 產出模板」附件。含工作版與交付版骨架（三大章節完整編號），規則語意見同套 `reference.md`。
---

# Dav Technical Proposal — 產出模板

> 本檔只放「可直接填嘅骨架」；規則語意（維度、成熟度、章節寫法、條件式章節）留喺同套 `reference.md`。
> 用法：工作版填齊所有 `<>` 括號位；交付版刪走「待確認清單」段、所有內部註記、所有 `<>` 括號位。
> ⚠️ 括號位寫法已用書面語示例 → 填入內容要保持同一語體（禁用字眼對照 `reference.md` §8）。
> ⚠️ **敘述內容用列表；資料表可以用表格**（術語表、模組對照、環境規格、排期等需要同列比較嘅）→ 規則見 `reference.md` §5 表格使用。
> ⚠️ **圖內佔位符用「〔…〕」**：Mermaid 唔可以用 `<>`（會被當 HTML 標籤），draw.io 換行寫 `&lt;br&gt;`（見 `diagrams.md` §3a／§3b）。
> ⚠️ 每張圖前加一行 `**圖 N — <圖名>**`；圖檔放 `docs/proposal/assets/<client>-<project>/`（路徑只寫工作版）。
> ⚠️ **成品要自足**：唔准寫「詳見其他文件／參見附件／如前所述」叫客戶去睇另一份文件，細節直接寫喺正文。
> ⚠️ **1.6 Glossary 交付版必留**：列齊方案書內全部專有名詞縮寫，每條都要喺正文有用到。
> ⚠️ **骨架可擴充**：投標文件要求嘅章節（公司簡介／案例／認證）插喺指定位置；插完要重編所有章節號、圖號同正文交叉引用（同步清單見 `delivery.md` §3）。
> ⚠️ **要交 Word／PDF** → 由 Markdown 產出，唔准手改 docx；交付版圖用 draw.io／Mermaid 匯出 PNG、
> 唔貼 code block、唔印路徑（見 `delivery.md` §2／`diagrams.md` §4）。

## 工作版骨架：docs/proposal/<client>-<project>-<year>-technical-proposal.md

````markdown
# <客戶／項目> Technical Proposal

## 1. Project Background（項目背景）

### 1.1 Current Situation Analysis（現況分析）

- <現況描述：現行做法、系統現狀、流程如何行>
- <瓶頸／痛點：具體到步驟或數量>
- <影響：對業務、客戶或成本嘅影響>

### 1.2 Construction Object（建設目標）

- <目標陳述：建成後系統或流程嘅狀態>
- <成功指標：可驗證、可量度；未確認者標「待確認」>

### 1.3 Project Scope（項目範圍）

- <範圍項目 1（對應 2.2.2 模組）>
- <範圍項目 2>

### 1.4 Assumption（假設）

- **環境與資源**：<部署位置、機器或網絡由邊個提供、第三方服務授權來源>
- **範圍與計算基準**：<數據量級、使用者規模、範圍以邊啲條件為界>
- **商業與技術假設**：<期限前提、既有系統可提供嘅接口或資料、版本與授權年限>
- **未列明事項**：任何未於本文件列明之功能或服務均不包含於本次交付範圍。

### 1.5 Out of Scope（不包含範圍）

- <明確不包含的項目 1>
- <明確不包含的項目 2>
- <明確不包含的項目 3>

### 1.6 Glossary（術語與縮寫表）

| 縮寫 | 英文全稱 | 中文名 | 本方案書內嘅具體所指 |
|------|----------|--------|----------------------|
| <縮寫> | <英文全稱> | <中文名> | <本方案書內嘅具體所指> |

## 2. Technical Solution（技術方案）

### 2.1 System Technical Architecture（系統技術架構）

- **分層結構**：
  - <前端層：職責與技術手段>
  - <後端層：職責與技術手段>
  - <整合層：對接邊啲外部系統、用咩協議>
  - <基建層：容器、儲存、排程等>
- **資料流**：<主要資料由邊度流去邊度、關鍵處理步驟>
- **對外接口**：<接口類型、數量、對象>

- **圖 1 — 系統架構圖**（draw.io；源檔存 `docs/proposal/assets/<client>-<project>/fig-1-system-architecture.drawio`，可匯出 png／svg／pdf）

```xml
<mxfile host="app.diagrams.net">
  <diagram name="圖 1 系統架構圖">
    <mxGraphModel dx="1422" dy="798" grid="1" page="1" pageWidth="1169" pageHeight="826">
      <root>
        <mxCell id="0"/><mxCell id="1" parent="0"/>
        <!-- 分層容器：前端／後端／整合／基建各一個 container，子節點 parent 指向容器 id -->
        <mxCell id="fe" value="前端層" style="rounded=0;container=1;fillColor=none;strokeColor=#1971c2;verticalAlign=top;" vertex="1" parent="1"><mxGeometry x="40" y="40" width="1080" height="130" as="geometry"/></mxCell>
        <mxCell id="ui" value="〔前端層組件〕&lt;br&gt;〔職責〕" style="rounded=1;whiteSpace=wrap;fillColor=#e7f5ff;strokeColor=#1971c2;" vertex="1" parent="fe"><mxGeometry x="40" y="50" width="200" height="60" as="geometry"/></mxCell>
        <mxCell id="svc" value="〔後端服務〕&lt;br&gt;〔職責〕" style="rounded=1;whiteSpace=wrap;fillColor=#d3f9d8;strokeColor=#2f9e44;" vertex="1" parent="1"><mxGeometry x="40" y="200" width="200" height="60" as="geometry"/></mxCell>
        <mxCell id="adapter" value="〔整合介面〕&lt;br&gt;〔對接對象〕" style="rounded=1;whiteSpace=wrap;fillColor=#fff4e6;strokeColor=#e67700;" vertex="1" parent="1"><mxGeometry x="40" y="300" width="200" height="60" as="geometry"/></mxCell>
        <mxCell id="data" value="〔資料庫或儲存〕&lt;br&gt;〔用途〕" style="shape=cylinder3;whiteSpace=wrap;fillColor=#f8f9fa;strokeColor=#868e96;" vertex="1" parent="1"><mxGeometry x="320" y="300" width="180" height="70" as="geometry"/></mxCell>
        <mxCell id="ext" value="〔外部系統〕" style="rounded=1;whiteSpace=wrap;fillColor=#f3d9fa;strokeColor=#862e9c;" vertex="1" parent="1"><mxGeometry x="620" y="300" width="180" height="60" as="geometry"/></mxCell>
        <mxCell id="e1" style="edgeStyle=orthogonalEdgeStyle;rounded=0;" edge="1" parent="1" source="ui" target="svc"><mxGeometry relative="1" as="geometry"/></mxCell>
        <mxCell id="e2" value="〔資料流〕" style="edgeStyle=orthogonalEdgeStyle;rounded=0;" edge="1" parent="1" source="svc" target="adapter"><mxGeometry relative="1" as="geometry"/></mxCell>
        <mxCell id="e3" style="edgeStyle=orthogonalEdgeStyle;rounded=0;" edge="1" parent="1" source="adapter" target="ext"><mxGeometry relative="1" as="geometry"/></mxCell>
        <mxCell id="e4" style="edgeStyle=orthogonalEdgeStyle;rounded=0;dashed=1;" edge="1" parent="1" source="svc" target="data"><mxGeometry relative="1" as="geometry"/></mxCell>
      </root>
    </mxGraphModel>
  </diagram>
</mxfile>
```

- 顏色對應圖例：前端 `#e7f5ff`／`#1971c2`、後端 `#d3f9d8`／`#2f9e44`、整合 `#fff4e6`／`#e67700`、基建 `#f8f9fa`／`#868e96`、外部 `#f3d9fa`／`#862e9c`；可選路徑加 `dashed=1`
- 圖例：前端（藍）／後端（綠）／整合（橙）／基建（灰）／外部（紫）

### 2.2 Functional Design Solution（功能設計方案）

#### 2.2.1 User Surface（用戶介面）

- **<使用者類型 1>**：<入口／裝置>；<主要操作路徑>
- **<使用者類型 2>**：<入口／裝置>；<主要操作路徑>

- **圖 2 — 主要操作流程圖**（選做）

```mermaid
graph LR
    actor["〔使用者類型〕<br/>〔入口與裝置〕"] --> act1["〔主要操作 1〕"]
    act1 --> act2["〔主要操作 2〕"]
    act2 --> result["〔完成後狀態〕"]
```

#### 2.2.2 Functional Modules（功能模組）

| 模組 | 做咩（職責） | 包含功能 | 對應角色 |
|------|--------------|----------|----------|
| <模組名> | <一句話職責> | <功能 1>、<功能 2> | <角色> |
| <模組名> | <一句話職責> | <功能 1> | <角色> |

#### 2.2.3 Technical Stack and Framework（技術棧與框架）

- **<技術／框架>**：<點解揀佢>；<限制條件或適用邊界>

### 2.3 Non Functional Requirement（非功能需求）

- **效能**：<指標 ＋ 量度方式；未確認標「待確認」>
- **可用性**：<可用性目標、容災或降級安排>
- **安全**：<認證授權、傳輸與儲存加密、稽核要求>
- **可擴展**：<併發或數據量增長時嘅擴展方式>
- **合規**：<數據落地、跨境或行業監管要求>

### 2.4 Infrastructure Requirement（基礎設施需求）

- **環境類型**：<on-premise／cloud／混合>
- **資源規格**：<伺服器、儲存、網絡規格>
- **第三方服務**：<名稱、用途、授權由邊個負責>
- **提供方**：<環境與資源由客戶方抑或服務提供方負責>

- **圖 3 — 基礎設施拓撲圖**（draw.io；源檔存 `docs/proposal/assets/<client>-<project>/fig-3-infrastructure-topology.drawio`）

```xml
<mxfile host="app.diagrams.net">
  <diagram name="圖 3 基礎設施拓撲圖">
    <mxGraphModel dx="1422" dy="798" grid="1" page="1" pageWidth="1169" pageHeight="826">
      <root>
        <mxCell id="0"/><mxCell id="1" parent="0"/>
        <!-- 環境邊界用大 container；網絡區段（應用區／資料區）用嵌套 container -->
        <mxCell id="site" value="〔環境邊界〕" style="rounded=0;container=1;fillColor=none;strokeColor=#868e96;verticalAlign=top;" vertex="1" parent="1"><mxGeometry x="40" y="40" width="640" height="420" as="geometry"/></mxCell>
        <mxCell id="lb" value="〔入口或負載平衡〕" style="rounded=1;whiteSpace=wrap;fillColor=#f8f9fa;strokeColor=#868e96;" vertex="1" parent="site"><mxGeometry x="40" y="40" width="200" height="50" as="geometry"/></mxCell>
        <mxCell id="appZone" value="應用區" style="rounded=0;container=1;fillColor=none;strokeColor=#868e96;verticalAlign=top;" vertex="1" parent="site"><mxGeometry x="40" y="120" width="260" height="120" as="geometry"/></mxCell>
        <mxCell id="appNode" value="〔應用節點〕&lt;br&gt;〔規格〕" style="rounded=1;whiteSpace=wrap;fillColor=#f8f9fa;strokeColor=#868e96;" vertex="1" parent="appZone"><mxGeometry x="40" y="50" width="180" height="50" as="geometry"/></mxCell>
        <mxCell id="dataZone" value="資料區" style="rounded=0;container=1;fillColor=none;strokeColor=#868e96;verticalAlign=top;" vertex="1" parent="site"><mxGeometry x="340" y="120" width="260" height="240" as="geometry"/></mxCell>
        <mxCell id="dbNode" value="〔主庫〕&lt;br&gt;〔用途〕" style="shape=cylinder3;whiteSpace=wrap;fillColor=#f8f9fa;strokeColor=#868e96;" vertex="1" parent="dataZone"><mxGeometry x="40" y="50" width="180" height="60" as="geometry"/></mxCell>
        <mxCell id="fsNode" value="〔儲存〕&lt;br&gt;〔用途〕" style="rounded=1;whiteSpace=wrap;fillColor=#f8f9fa;strokeColor=#868e96;" vertex="1" parent="dataZone"><mxGeometry x="40" y="140" width="180" height="50" as="geometry"/></mxCell>
        <mxCell id="endUser" value="〔使用者〕" style="rounded=1;whiteSpace=wrap;fillColor=#f3d9fa;strokeColor=#862e9c;" vertex="1" parent="1"><mxGeometry x="40" y="500" width="160" height="50" as="geometry"/></mxCell>
        <mxCell id="third" value="〔外部或第三方服務〕" style="rounded=1;whiteSpace=wrap;fillColor=#f3d9fa;strokeColor=#862e9c;" vertex="1" parent="1"><mxGeometry x="560" y="500" width="180" height="50" as="geometry"/></mxCell>
        <mxCell id="e1" style="edgeStyle=orthogonalEdgeStyle;rounded=0;" edge="1" parent="1" source="endUser" target="lb"><mxGeometry relative="1" as="geometry"/></mxCell>
        <mxCell id="e2" style="edgeStyle=orthogonalEdgeStyle;rounded=0;" edge="1" parent="1" source="lb" target="appNode"><mxGeometry relative="1" as="geometry"/></mxCell>
        <mxCell id="e3" style="edgeStyle=orthogonalEdgeStyle;rounded=0;" edge="1" parent="1" source="appNode" target="dbNode"><mxGeometry relative="1" as="geometry"/></mxCell>
        <mxCell id="e4" style="edgeStyle=orthogonalEdgeStyle;rounded=0;" edge="1" parent="1" source="appNode" target="fsNode"><mxGeometry relative="1" as="geometry"/></mxCell>
        <mxCell id="e5" style="edgeStyle=orthogonalEdgeStyle;rounded=0;dashed=1;" edge="1" parent="1" source="appNode" target="third"><mxGeometry relative="1" as="geometry"/></mxCell>
      </root>
    </mxGraphModel>
  </diagram>
</mxfile>
```

- 環境邊界＋網絡區段用容器；基建類節點用灰色系、第三方用外部紫色；箭頭標資料流方向，可選路徑加 `dashed=1`

### 2.5 System Function Screenshots（系統功能畫面）

- **<介面名>**：<一句功能說明>；圖檔：<路徑或存放位置（只寫工作版）>

<!-- 冇原型或畫面時，改用以下寫法（唔准自己生成假圖）：
### 2.5 System Function Screenshots（系統功能畫面）

- **待補截圖清單**
  - <介面名 1>：截圖來源 <來源>；責任方 <角色>；期限 <日期>
  - <介面名 2>：截圖來源 <來源>；責任方 <角色>；期限 <日期>
-->

### 2.6 Data Migration（數據遷移）

<!-- 只喺涉及既有系統或舊數據時出現；唔涉及則整節改寫：
### 2.6 Data Migration（數據遷移）

- 不適用（本次交付不涉及既有數據遷移）。<原因>
-->

#### 2.6.1 Data Migration Strategy（遷移策略）

- <策略：全量／增量／一次性／分批；點解咁揀>

#### 2.6.2 Migration Scope（遷移範圍）

- <遷移嘅資料對象、記錄量級、來源系統>

#### 2.6.3 Migration Process（遷移流程）

1. <步驟 1：盤點與資料評估>
2. <步驟 2：清洗與轉換>
3. <步驟 3：試遷移與驗證>
4. <步驟 4：正式遷移與切換>
5. <步驟 5：對賬與回歸驗證>

- **圖 4 — 遷移流程圖**

```mermaid
graph LR
    step1["〔盤點與資料評估〕"] --> step2["〔清洗與轉換〕"]
    step2 --> step3["〔試遷移與驗證〕"]
    step3 --> step4["〔正式遷移與切換〕"]
    step4 --> step5["〔對賬與回歸驗證〕"]
    step5 --> check{"〔對賬結果〕"}
    check -->|有差異| step2
    check -->|通過| done["〔完成切換〕"]
```

#### 2.6.4 Migration Risk and Assumption（遷移風險與假設）

- **<風險>**：<影響>；<緩解措施>
- **假設**：<依賴前提>

#### 2.6.5 Data Migration Schedule（遷移排期）

- <時段：日期或週次>；<所需窗口時長>；<前提條件>

## 3. Implementation Plan（實施計劃）

### 3.1 Project Organization Structure（項目組織結構）

- **<角色>**：<職責>；<投入方式：全職／兼職>；<負責範圍>

### 3.2 Project Tentative Schedule（暫定排期）

| Phase | 起訖（暫定） | 交付內容 | 前提條件 |
|-------|--------------|----------|----------|
| Phase 1 — <名稱> | <週次或日期> | <交付內容> | <前提> |
| Phase 2 — <名稱> | <週次或日期> | <交付內容> | <前提> |

- **整體前提**：<排期依賴嘅前提，例如資料提供、第三方授權取得、客戶測試資源>

## 待確認（內部用，交付版刪走）

- <待確認問題 1> — 負責方：<角色>　期限：<日期>
- <待確認問題 2> — 負責方：<角色>　期限：<日期>
````

## 交付版差異：docs/proposal/<client>-<project>-<year>-technical-proposal-delivery.md

- 同工作版**同一結構、同一章節編號**，只差五樣：
  - 圖換成匯出 PNG 引用：`![圖 N — <圖名>](assets/<client>-<project>/fig-<N>-<slug>.png)`
    刪走 draw.io `.drawio` 源碼／mermaid code block 同所有「圖檔：／互動圖：」路徑文字（見 `diagrams.md` §4）
  - 刪走「待確認（內部用，交付版刪走）」整段
  - 刪走所有 `<!-- 內部：… -->` 註記 ＋ 所有 `<>` 括號位 ＋ 內部金額
  - 清走外部文件依賴（「詳見其他文件／參見附件／SOW Item N」式引用要改寫成正文內容）
  - 未確認但對客有風險者 → 改寫成 1.4 Assumption 條文（寫法見 `delivery.md` §1），唔係直接刪走
- **唔好因為「淨係對客」就剪走** 1.4 Assumption、1.5 Out of Scope、1.6 Glossary —— 前兩段保護自己，Glossary 係客戶讀正文嘅鑰匙
- 交付版仍然要保留章節編號（2.6 若不適用，保留標題 ＋ 「不適用 ＋ 原因」）
- 抬頭要改成交付版自己嘅說明（版本號、日期、對客定位），唔好留「交付版另存為 xxx.md」呢類工作版交叉說明
