---
name: dav-think-sow-excel-format
description: dav-think-sow 的 SOW Excel 固定格式規格（版位、樣式常量、JSON 欄位、產生器用法、驗證清單）。
---

# SOW Excel 固定格式（跟 Boardware template）

> 本檔為 dav-think-sow 的參考附件。主檔在 `SKILL.md`。樣板檔：`templates/sow-xlsx-template.xlsx`（匿名）；產生器：`templates/build_sow_xlsx.py`。

## §1 Sheets 與用法

- **固定三張 sheet（順序）**：`Quotation`（報價支援頁，**跟用戶語言**）→ `SOW Details`（**永遠英文**）→ `SOW Details CN`（**永遠中文書面語**）。三張一定出，唔設可選。
- **語言先問**：觸發 skill 時（Step 1 定位交付格式）就要問用戶「交付語言」（中文／英文／雙語）；
  問完即定 `lang`，`Quotation` 嘅標籤、方案名、分類名、項目名、Ref. 註解、假設全文均跟該語言。答案未知 → 唔動筆寫（見同套 `reference.md` §7）。
- **產生方式**：一律用產生器（唔手改格），確保版位同樣式一致：

```bash
python3 templates/build_sow_xlsx.py <sow-data.json> docs/sow/<client>-<project>-<year>-sow.xlsx
python3 templates/build_sow_xlsx.py --sample templates/sow-xlsx-template.xlsx   # 重製匿名樣板（en）
```

- **唔寫金額**：只寫 man day（`Man day` 欄）同數量；單價、總價、折扣由報價流程處理。
- **`Optional`（E 欄）**留空；如客戶要標可選項，填 `Optional` 或留空待報價部填。
- **語言對照**：`lang` ＝ `"en"` 或 `"zh-Hant"`；中文標籤：`日期：`／`報價編號：`／`客戶：`／`負責業務：`／`銷售地區`／`幣別`／`項目`／`說明`／`人天`／`SKU`／`選項`／`人天合計 (Man-days)`／`假設：`／`說明`。
- **Ref. 標記不翻譯**：`<Ref. to SOW Detail - Item N>` 中英文版本一樣，方便同報價部對帳。

## §2 `Quotation` 版位（逐列）

| 列 | 內容 |
|---|---|
| 1 | `A1:D1` 合併，置中粗體 20：`<公司> - Quotation Supporting`／`<公司> - 報價支援表` |
| 3 | `A3` `Date:`／`日期：`（粗體 14）／`B3` 日期（`mm-dd-yy`） |
| 4 | `A4` `Reference Number:`／`報價編號：`／`B4` 編號（可留空） |
| 6 | `A6` `Customer:`／`客戶：`／`B6` 客戶名 |
| 7 | `A7` `Account Sale:`／`負責業務：`／`B7` 業務姓名 ＋ email；`C7` `Sale Region`／`銷售地區`／`D7` 地區 |
| 8 | `C8` `Currency`／`幣別`／`D8` 幣別 |
| 10 | 表頭（跟語言）：`Item`／`Description`／`Man day`／`SKU`／`Optional` 或 `項目`／`說明`／`人天`／`SKU`／`選項`（淺藍底、粗體、置中、自動換行） |
| 11 | `B` 欄＝方案一句總結（粗體 12，跟語言） |
| 12 | 空白分隔列（只留框線） |
| 13… | 分類列 →（子項列 ＋ Ref. 列）× N → 空白列，逐個分類重複 |
| … | `A:B` 合併、右對齊：`Grand Total (Man-days)`／`人天合計 (Man-days)`；`C` ＝ `=SUM(C<首子項>:<末子項>)` |
| … | 空 2 列後：`Assumption:`／`假設：`（粗體 12）→ 表頭 `#`／`Description`／`說明`（淺藍底）→ 逐條假設（自動換行、上對齊，跟語言） |

### 列語法

- **分類列**：`A` ＝ 分類號（`1`／`2`／`3`），`B` ＝ 分類名（粗體 12、**紅字**），`A:D` 淺灰底。
- **子項列**：`A` ＝ `1.1` 形式編號，`B` ＝ 子項名（粗體 12），`C` ＝ man day（數字或 `--`），`D` ＝ SKU code。
  - 授權行：`C` ＝ `--`、SKU 用 licence code；服務行：`C` ＝ 數字、SKU 用服務 code。
- **Ref. 列**：`B` ＝ `<Ref. to SOW Detail - Item N>`；有數量上限就第二行起寫 `Included N …`（或中文 `包含 N …`，跟 `lang`；11 號、灰字、換行；兩行以上列高 32）。
- **子項 ↔ `SOW Details` 編號必須一對一對齊**（每條 Ref. 都要對得上一個 Item）。

## §3 `SOW Details`／`SOW Details CN` 版位（同一個版位，只差語言）

- 表頭（列 1）：`#`／`Item`／`Description`（淺藍底、粗體、置中、換行）。**只有三欄，冇 `Module`／`Mandays` 欄**。
- **`SOW Details CN` 的 `Item`／`Description` 標題維持英文**（同 template 一致），內容用中文書面語；編號同英文版一對一。
- 一個 Item 一列：`A` ＝ 編號（置中、上對齊）、`B` ＝ Item 名、`C` ＝ Description（上對齊、儲存格內換行）。
- `Description` 寫法：`Responsibility: …` ＋ `A.`／`B.`／`C.` 分塊（塊內 `- <功能名> — <一句說明>`）＋ 尾段 `Quantity:`／`Deliverables:`／`Man-days:`。
  - 唔用 markdown 表格、唔用 `**` 粗體、唔寫金額。
  - man day 只出現在 `Quotation` 的 `Man day` 欄，唔喺本 sheet 重複。
- 列高由字數自動估算（產生器處理）；避免手改，改內容後重新產生。

## §4 樣式常量（產生器已內建，唔好改）

| 項目 | 值 |
|---|---|
| 內文字體 | `Microsoft YaHei UI` |
| 空白格預設字體 | `新細明體` 11 |
| 表頭填色 | `D9E1F2` |
| 分類列填色 | `F2F2F2`；分類名紅字 `FF0000` |
| Ref. 註解 | 11 號、`808080`、自動換行 |
| 框線 | 全表 `thin` |
| 欄寬 | Quotation `A20／B92.8／C19.8／D14／E22.2`；Details `A9.2／B48.8／C133` |
| 版面 | `SOW Details`：A4、直向 |

## §5 JSON 欄位（產生器輸入）

```json
{
  "lang": "en 或 zh-Hant（Quotation 語言；由用戶決定）",
  "company": "Barco", "date": "YYYY-MM-DD", "reference": "",
  "customer": "<客戶>", "account_sale": "<業務> <email>", "region": "<地區>", "currency": "<幣別>",
  "headline_en": "<方案一句總結>", "headline_cn": "<方案一句總結（中文）>",
  "groups": [{"no": "1", "name_en": "<分類名>", "name_cn": "<分類名（中文）>",
              "items": [{"no": "1.1", "name_en": "<子項名>", "name_cn": "<子項名（中文）>",
                         "manday": "--或數字", "sku": "<SKU>", "sow_no": 1,
                         "ref_note_en": "Included 4 Concurrent Users", "ref_note_cn": "包含 4 個並發用戶"}]}],
  "assumptions_en": ["<假設 1>", "..."],
  "assumptions_cn": ["<假設 1（中文書面語）>", "..."],
  "items": [{"no": 1, "item_en": "<Item 名>", "desc_en": "<Description>",
             "item_cn": "<Item 名（中文）>", "desc_cn": "<Description（中文書面語）>"}]
}
```

- **一個語言一份內容**：`_en` 同 `_cn` 都要齊（`Quotation` 攞 `lang` 那份；`SOW Details*` 各自固定攞 `en`／`cn`）。
- `sow_no` ＝ 對應 `SOW Details` 的 `#`；`ref_note_en`／`ref_note_cn` 可省（省＝只有 Ref. 一行）。
- `assumptions_*` 順序 ＝ Excel 內的 `#`；兩語版本條數、次序要一致；至少覆蓋環境與資源／範圍與計算基準／商業假設／未列明事項（見同套 `reference.md` §5）。

## §6 交付前驗證（逐項過）

- 三張 sheet 齊、次序正確（`Quotation`／`SOW Details`／`SOW Details CN`）。
- `Quotation` 語言同用戶確認嘅一致；EN／CN 兩份 `SOW Details` 的 `#`／Item 列數一對一相同。
- `Quotation` 每條 Ref. 對得上 `SOW Details` 的 `#`；冇孤兒 Item、冇重複 `sow_no`。
- `SOW Details*` 冇 `Module`／`Mandays` 欄；冇 markdown 粗體、冇金額。
- `Grand Total (Man-days)` 公式覆蓋所有子項列，同 `Man day` 欄加總一致。
- Assumption 段有通用排除條款（`Any services not specified above are excluded.` 或書面語對應），兩語版本都有。
- **匿名化**：樣板／範例檔唔准留真實客戶資料（客戶名、業務姓名 email、地區、幣別、產品名、真實 SKU、真實金額）→ 一律用 `<…>` 佔位。
