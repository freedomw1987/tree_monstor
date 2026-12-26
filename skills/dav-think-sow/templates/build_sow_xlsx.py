#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""dav-think-sow — SOW Excel 產生器（跟 Boardware SOW 固定格式）。

用法：
    python3 build_sow_xlsx.py <sow-data.json> <out.xlsx>    # 產出 SOW 工作簿
    python3 build_sow_xlsx.py --sample <out.xlsx>           # 重新產生匿名 template

輸出固定三張 sheet：`Quotation`（跟 `lang`）／`SOW Details`（英文）／`SOW Details CN`（中文書面語）。
格式規格見同目錄 excel-format.md；JSON 欄位見該檔 §5。
"""
import json
import math
import sys
import unicodedata
from datetime import datetime

import openpyxl
from openpyxl.styles import Alignment, Border, Font, PatternFill, Side
from openpyxl.utils import get_column_letter

FONT = "Microsoft YaHei UI"          # 內文字體（跟 template）
DEF_FONT = "新細明體"                 # 空白格預設字體（跟 template）
HEAD_FILL = PatternFill("solid", fgColor="FFD9E1F2")  # 表頭淺藍
GRP_FILL = PatternFill("solid", fgColor="FFF2F2F2")   # 分類列淺灰
RED = "FFFF0000"                     # 分類描述字色
GREY = "FF808080"                    # Ref. 註解字色
THIN = Side(style="thin")
BORDER = Border(left=THIN, right=THIN, top=THIN, bottom=THIN)
WRAP = Alignment(wrap_text=True, vertical="top")
WRAP_C = Alignment(wrap_text=True, vertical="center")
CENTER_TOP = Alignment(horizontal="center", vertical="top")

Q_COLS = {"A": 20.0, "B": 92.8, "C": 19.8, "D": 14.0, "E": 22.2}
D_COLS = {"A": 9.2, "B": 48.8, "C": 133.0}

# Quotation 表頭／標籤的語言對照（跟用戶語言）
LABELS = {
    "en": {
        "title": "{company} - Quotation Supporting",
        "date": "Date:", "reference": "Reference Number:", "customer": "Customer:",
        "account_sale": "Account Sale:", "region": "Sale Region", "currency": "Currency",
        "headers": ["Item", "Description", "Man day", "SKU", "Optional"],
        "grand_total": "Grand Total (Man-days)", "assumption": "Assumption:",
        "assumption_hdr": "Description",
    },
    "zh-Hant": {
        "title": "{company} - 報價支援表",
        "date": "日期：", "reference": "報價編號：", "customer": "客戶：",
        "account_sale": "負責業務：", "region": "銷售地區", "currency": "幣別",
        "headers": ["項目", "說明", "人天", "SKU", "選項"],
        "grand_total": "人天合計 (Man-days)", "assumption": "假設：",
        "assumption_hdr": "說明",
    },
}
DEF_LANG = "en"


def _pick(data, key, lang):
    """取語言版本欄位（`<key>_en`／`<key>_cn`）；唔存在就回退到 `<key>` 或另一語言。"""
    suffix = "cn" if lang == "zh-Hant" else "en"
    other = "en" if suffix == "cn" else "cn"
    for k in (f"{key}_{suffix}", key, f"{key}_{other}"):
        val = data.get(k)
        if val not in (None, "", []):
            return val
    return ""


def _labels(lang):
    return LABELS.get(lang) or LABELS[DEF_LANG]


def _w(text):
    return sum(2 if unicodedata.east_asian_width(c) in "WF" else 1 for c in str(text))


def _lines(text, cols):
    return sum(max(1, math.ceil(_w(seg) / cols)) for seg in str(text).split("\n"))


def _row_h(text, cols, per_line=15.5, pad=8, floor=60):
    return max(floor, round(_lines(text, cols) * per_line + pad, 1))


def _fill_default_font(ws):
    """把用唔到嘅格補上 template 預設字體（新細明體 11），令外觀同 template 一致。"""
    for row in ws.iter_rows():
        for cell in row:
            if cell.font is None or cell.font.name in (None, "Calibri"):
                cell.font = Font(name=DEF_FONT, sz=11)


def _head(ws, row, ncols):
    for c in range(1, ncols + 1):
        cell = ws.cell(row=row, column=c)
        cell.font = Font(name=FONT, sz=12, b=True)
        cell.fill = HEAD_FILL
        cell.alignment = WRAP_C
        cell.border = BORDER


# ---------------------------------------------------------------- Quotation --
def build_quotation(wb, data):
    lang = data.get("lang") or DEF_LANG
    L = _labels(lang)
    ws = wb.create_sheet("Quotation")
    for col, w in Q_COLS.items():
        ws.column_dimensions[col].width = w
    for r in (1, 3, 4, 5, 6, 7, 8, 9):
        ws.row_dimensions[r].height = 26 if r == 1 else 20

    ws["A1"] = L["title"].format(company=data["company"])
    ws["A1"].font = Font(name=FONT, sz=20, b=True)
    ws["A1"].alignment = Alignment(horizontal="center")
    ws["A1"].border = BORDER
    ws.merge_cells("A1:D1")

    ws["A3"] = L["date"]
    raw = data.get("date") or ""
    try:
        ws["B3"] = datetime.strptime(raw, "%Y-%m-%d")
        ws["B3"].number_format = "mm-dd-yy"
    except (ValueError, TypeError):
        ws["B3"] = raw
    ws["A4"] = L["reference"]
    ws["B4"] = data.get("reference") or ""
    ws["A6"] = L["customer"]
    ws["B6"] = data.get("customer") or ""
    ws["A7"] = L["account_sale"]
    ws["B7"] = data.get("account_sale") or ""
    ws["C7"] = L["region"]
    ws["D7"] = data.get("region") or ""
    ws["C8"] = L["currency"]
    ws["D8"] = data.get("currency") or ""

    for ref in ("A3", "A4", "A6", "A7", "C7", "C8"):
        ws[ref].font = Font(name=FONT, sz=14, b=True)
    for ref in ("B3", "B4", "B6", "B7", "D7", "D8"):
        ws[ref].font = Font(name=DEF_FONT, sz=14)

    hdr = 10
    ws.row_dimensions[hdr].height = 17
    for col, val in zip("ABCDE", L["headers"]):
        ws[f"{col}{hdr}"] = val
    _head(ws, hdr, 5)

    # 方案標題列（row 11）＋ 空白列（row 12）
    r = 11
    ws[f"B{r}"] = _pick(data, "headline", lang)
    ws[f"B{r}"].font = Font(name=FONT, sz=12, b=True)
    for col in "ABCDE":
        ws[f"{col}{r}"].border = BORDER
    ws.row_dimensions[r].height = 16
    ws.row_dimensions[12].height = 15
    for col in "ABCDE":
        ws["%s12" % col].border = BORDER

    r = 13
    first_item = last_item = None
    for grp in data["groups"]:
        ws[f"A{r}"] = grp["no"]
        ws[f"B{r}"] = _pick(grp, "name", lang)
        for col in "ABCD":
            ws[f"{col}{r}"].fill = GRP_FILL
            ws[f"{col}{r}"].border = BORDER
            ws[f"{col}{r}"].font = Font(name=FONT, sz=12, b=True)
            if col == "B":
                ws[f"{col}{r}"].font = Font(name=FONT, sz=12, b=True, color=RED)
        ws[f"E{r}"].border = BORDER
        ws.row_dimensions[r].height = 16
        r += 1

        for item in grp["items"]:
            ws[f"A{r}"] = item["no"]
            ws[f"B{r}"] = _pick(item, "name", lang)
            if item.get("manday") not in (None, ""):
                ws[f"C{r}"] = item["manday"]
            ws[f"D{r}"] = item.get("sku") or ""
            for col in "ABCDE":
                ws[f"{col}{r}"].border = BORDER
                ws[f"{col}{r}"].font = Font(name=FONT, sz=12, b=("B" == col))
            ws.row_dimensions[r].height = 16
            if first_item is None:
                first_item = r
            last_item = r
            r += 1

            note = f"<Ref. to SOW Detail - Item {item['sow_no']}>"
            extra = _pick(item, "ref_note", lang)
            if extra:
                note += "\n" + extra
            ws[f"B{r}"] = note
            ws[f"B{r}"].font = Font(name=FONT, sz=11, color=GREY)
            ws[f"B{r}"].alignment = Alignment(wrap_text=True)
            for col in "ABCDE":
                ws[f"{col}{r}"].border = BORDER
            ws.row_dimensions[r].height = 15 if "\n" not in note else 32
            r += 1

        for col in "ABCDE":                     # 分類之間留空行
            ws[f"{col}{r}"].border = BORDER
        ws.row_dimensions[r].height = 15
        r += 1

    total = r
    ws[f"A{total}"] = L["grand_total"]
    ws[f"A{total}"].font = Font(name=FONT, sz=12, b=True)
    ws[f"A{total}"].alignment = Alignment(horizontal="right")
    ws.merge_cells(f"A{total}:B{total}")
    ws[f"C{total}"] = f"=SUM(C{first_item}:C{last_item})"
    ws[f"C{total}"].font = Font(name=FONT, sz=12, b=True)
    for col in "ABCDE":
        ws[f"{col}{total}"].border = BORDER
    ws.row_dimensions[total].height = 16

    ar = total + 3
    ws.row_dimensions[ar].height = 16
    ws[f"A{ar}"] = L["assumption"]
    ws[f"A{ar}"].font = Font(name=FONT, sz=12, b=True)
    ws.row_dimensions[ar + 1].height = 17
    ws[f"A{ar + 1}"] = "#"
    ws[f"B{ar + 1}"] = L["assumption_hdr"]
    _head(ws, ar + 1, 2)
    for i, text in enumerate(_pick(data, "assumptions", lang), start=1):
        rr = ar + 1 + i
        ws[f"A{rr}"] = i
        ws[f"B{rr}"] = text
        for col in "AB":
            ws[f"{col}{rr}"].font = Font(name=FONT, sz=11)
            ws[f"{col}{rr}"].alignment = WRAP
            ws[f"{col}{rr}"].border = BORDER
        ws.row_dimensions[rr].height = _row_h(text, 88, per_line=15.5, pad=8, floor=32)
    _fill_default_font(ws)
    return ws


# ------------------------------------------------------------- SOW Details --
def build_details(wb, sheet, key, data):
    ws = wb.create_sheet(sheet)
    for col, w in D_COLS.items():
        ws.column_dimensions[col].width = w
    ws.page_setup.paperSize = 9          # A4
    ws.page_setup.orientation = "portrait"

    for col, val in zip("ABC", ["#", "Item", "Description"]):
        ws[f"{col}1"] = val
    _head(ws, 1, 3)
    ws.row_dimensions[1].height = 17

    r = 2
    for item in data["items"]:
        ws[f"A{r}"] = item["no"]
        ws[f"B{r}"] = item.get(f"item_{key}") or item.get("item_en") or ""
        ws[f"C{r}"] = item.get(f"desc_{key}") or item.get("desc_en") or ""
        for col in "ABC":
            ws[f"{col}{r}"].font = Font(name=FONT, sz=12)
            ws[f"{col}{r}"].alignment = WRAP
            ws[f"{col}{r}"].border = BORDER
        ws[f"A{r}"].alignment = CENTER_TOP
        ws.row_dimensions[r].height = _row_h(ws[f"C{r}"].value, 110, per_line=15.5, pad=10)
        r += 1
    _fill_default_font(ws)
    return ws


def build(data, out):
    wb = openpyxl.Workbook()
    wb.remove(wb.active)
    build_quotation(wb, data)
    build_details(wb, "SOW Details", "en", data)
    build_details(wb, "SOW Details CN", "cn", data)
    wb.save(out)
    return out


# ------------------------------------------------------------------ sample --
# 匿名樣板：真實客戶資料（客戶／業務／地區／幣別／產品／SKU／金額）一律用 <…> 佔位。
# `lang` 決定 `Quotation` 語言；`SOW Details` 永遠英文、`SOW Details CN` 永遠中文書面語。
SAMPLE = {
    "lang": "en",
    "company": "<Company>",
    "date": "<YYYY-MM-DD>",
    "reference": "",
    "customer": "<Customer Name>",
    "account_sale": "<Account Sale Name> <sales@example.com>",
    "region": "<Sale Region>",
    "currency": "<Currency>",
    "headline_en": "<Solution Name> (one-off)",
    "headline_cn": "<方案名稱>（一次性）",
    "groups": [
        {"no": "1", "name_en": "<Product Name>", "name_cn": "<產品名稱>", "items": [
            {"no": "1.1", "name_en": "<Product Name> Licence (1 Year)", "name_cn": "<產品名稱> 授權（一年）",
             "manday": "--", "sku": "<SKU-LIC>", "sow_no": 1,
             "ref_note_en": "Included <N> Concurrent Users", "ref_note_cn": "包含 <N> 個並發用戶"},
            {"no": "1.2", "name_en": "<Product Name> System Deployment", "name_cn": "<產品名稱> 系統部署",
             "manday": "<N>", "sku": "<SKU-PS>", "sow_no": 2},
        ]},
        {"no": "2", "name_en": "AI Model and Compute", "name_cn": "AI 模型與算力", "items": [
            {"no": "2.1", "name_en": "AI Model and Compute Deployment", "name_cn": "AI 模型與算力部署",
             "manday": "<N>", "sku": "<SKU-PS>", "sow_no": 3},
        ]},
        {"no": "3", "name_en": "On-Site Services", "name_cn": "駐場服務", "items": [
            {"no": "3.1", "name_en": "On-Site Support Service (Man-days)", "name_cn": "駐場支援服務（人天）",
             "manday": "<N>", "sku": "<SKU-PS>", "sow_no": 4,
             "ref_note_en": "- Included <N> man-days per event.", "ref_note_cn": "- 每場活動包含 <N> 人天。"},
        ]},
    ],
    "assumptions_en": [
        "Office hours are Monday to Friday, 09:00-18:00, excluding Saturdays, Sundays and public holidays.",
        "All systems are deployed on-premise at the client-designated site; the client provides servers, GPU, storage and network equipment.",
        "<Assumption 3 — client responsibilities: accounts, audio equipment, test material>",
        "<Assumption 4 — calculation basis: licence count, concurrency cap, effort per event>",
        "<Assumption 5 — commercial assumption: licence term, upgrade and renewal policy>",
        "<Assumption 6 — third-party licences and dependencies provided by the client>",
        "All requirement changes must be submitted in writing and are subject to impact assessment and re-quotation.",
        "Any deliverables, modules or work items not explicitly specified in this Statement of Work are excluded.",
        "<Assumption 9 — out-of-scope items: hardware, fit-out, power and cooling>",
    ],
    "assumptions_cn": [
        "辦公時間為星期一至五 09:00-18:00，不包括星期六、日及公眾假期。",
        "所有系統以 on-premise 方式部署於客戶指定場地；伺服器、GPU、儲存及網絡設備由客戶提供。",
        "<假設 3 — 客戶責任：帳號、音頻設備、測試素材>",
        "<假設 4 — 計算基準：授權數量、並發上限、每場活動人力>",
        "<假設 5 — 商業假設：授權年期、升級及續約政策>",
        "<假設 6 — 第三方授權及依賴由客戶提供>",
        "任何需求變更須以書面提出，並經影響評估後另行報價。",
        "任何未於本工作說明書中明確列明之交付物、模組或工作項目，均不包含於本次範圍。",
        "<假設 9 — 範圍外項目：硬件採購、場地裝修、電力及製冷>",
    ],
    "items": [
        {"no": 1,
         "item_en": "<Item 1 name — Licence / recurring service>",
         "item_cn": "<項目 1 名稱 — 授權／周期服務>",
         "desc_cn": ("職責：<一句說明本項涵蓋範圍>。\n"
                     "A. <能力分塊>\n"
                     "- <功能> — <一句完整書面語說明>。\n"
                     "- <功能> — <一句完整書面語說明>。\n"
                     "B. <範圍分塊>\n"
                     "- <用戶與角色> — 並發用戶 <N> 個，涵蓋 <角色>。\n"
                     "- <交付方式> — <on-premise／版本庫／雲端說明>。\n"
                     "C. <數量與年期分塊>\n"
                     "- <數量> — <N> 個用戶。\n"
                     "- <年期> — 自驗收日起 <N> 個月。\n"
                     "數量：<授權上限>。\n"
                     "費用：授權費用於報價表以獨立行項列示。"),
         "desc_en": ("Responsibility: <one sentence on what this item covers>.\n"
                     "A. <Capability block>\n"
                     "- <Feature> — <one sentence in full written English>.\n"
                     "- <Feature> — <one sentence in full written English>.\n"
                     "B. <Scope block>\n"
                     "- <Users and roles> — <N> concurrent users, including <roles>.\n"
                     "- <Delivery method> — <on-premise / repository / cloud note>.\n"
                     "C. <Quantity and term block>\n"
                     "- <Quantity> — <N> users.\n"
                     "- <Term> — <N> months from the date of acceptance.\n"
                     "Quantity: <licence cap>.\n"
                     "Fee: The licence fee is listed as a separate line item in the quotation.")},
        {"no": 2,
         "item_en": "<Item 2 name — Deployment & Setup>",
         "item_cn": "<項目 2 名稱 — 部署與調試>",
         "desc_cn": ("職責：<安裝、配置、調校及交接範圍>。\n"
                     "A. <安裝分塊>\n"
                     "- <工作> — <安裝哪些服務、安裝於何處>。\n"
                     "- <工作> — <資料庫、知識庫及系統設定初始化>。\n"
                     "B. <調試與驗收分塊>\n"
                     "- <工作> — <於客戶環境進行測試>。\n"
                     "- <工作> — <驗收測試及交接>。\n"
                     "交付物：<部署紀錄>、<調校報告>、<驗收報告>。\n"
                     "工作量：<N> 人天。"),
         "desc_en": ("Responsibility: <installation, configuration, tuning and handover scope>.\n"
                     "A. <Installation block>\n"
                     "- <Task> — <what is installed and where>.\n"
                     "- <Task> — <initialisation of database, knowledge base and settings>.\n"
                     "B. <Tuning and acceptance block>\n"
                     "- <Task> — <testing in the client environment>.\n"
                     "- <Task> — <acceptance testing and handover>.\n"
                     "Deliverables: <deployment record>, <tuning report>, <acceptance report>.\n"
                     "Man-days: <N> man-days.")},
        {"no": 3,
         "item_en": "<Item 3 name — Model / compute enablement>",
         "item_cn": "<項目 3 名稱 — 模型／算力開通>",
         "desc_cn": ("職責：<於客戶提供之算力部署模型及推理服務>。\n"
                     "A. <模型部署分塊>\n"
                     "- <模型> — <涵蓋之能力及條件>。\n"
                     "- <接口> — <提供標準推理接口供應用調用>。\n"
                     "B. <配置與調校分塊>\n"
                     "- <資源配置> — <使用哪些資源>。\n"
                     "- <驗證> — <準確度及效能驗證基準>。\n"
                     "數量：<1 套模型>。\n"
                     "交付物：<部署紀錄>、<效能調校報告>、<驗證報告>。"),
         "desc_en": ("Responsibility: <deployment of models and inference services on client-provided compute>.\n"
                     "A. <Model deployment block>\n"
                     "- <Model> — <capability and conditions covered>.\n"
                     "- <Interface> — <standard inference interface for the application>.\n"
                     "B. <Configuration and tuning block>\n"
                     "- <Resource configuration> — <which resources are used>.\n"
                     "- <Validation> — <accuracy and performance validation basis>.\n"
                     "Quantity: <one (1) model set>.\n"
                     "Deliverables: <deployment record>, <performance tuning report>, <validation report>.")},
        {"no": 4,
         "item_en": "<Item 4 name — On-site service>",
         "item_cn": "<項目 4 名稱 — 駐場服務>",
         "desc_cn": ("職責：<於指定活動期間提供現場支援>。\n"
                     "A. <支援活動分塊>\n"
                     "- <會前準備> — <系統檢查及設備測試>。\n"
                     "- <會中支援> — <現場監控及即時處理問題>。\n"
                     "- <會後交付> — <確認輸出內容>。\n"
                     "B. <服務範圍與限制分塊>\n"
                     "- <每場人力> — 每場 <N> 人天。\n"
                     "- <服務地點> — <指定場地>。\n"
                     "數量：每年 <N> 場，合共 <N> 人天。\n"
                     "交付物：<駐場支援紀錄>、<會後交付確認>。"),
         "desc_en": ("Responsibility: <on-site support during designated events>.\n"
                     "A. <Support activities block>\n"
                     "- <Pre-event preparation> — <checks and device testing>.\n"
                     "- <During-event support> — <monitoring and issue handling>.\n"
                     "- <Post-event delivery> — <confirmation of outputs>.\n"
                     "B. <Service scope and limits block>\n"
                     "- <Effort per event> — <N> man-days per event.\n"
                     "- <Service location> — <designated venues>.\n"
                     "Quantity: <N> events per year, <N> man-days in total.\n"
                     "Deliverables: <support record>, <post-event delivery confirmation>.")},
    ],
}


def main(argv):
    if len(argv) < 3:
        print(__doc__)
        return 2
    if argv[1] == "--sample":
        build(SAMPLE, argv[2])
        print("template saved:", argv[2])
        return 0
    with open(argv[1], encoding="utf-8") as fh:
        data = json.load(fh)
    build(data, argv[2])
    print("saved:", argv[2])
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
