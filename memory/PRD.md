# Golden Antelier EA — PRD

## Original Problem Statement
Review existing MQL5 EA `GoldWaveStructure_EA.mq5` and:
- Add Stochastic, Bollinger Bands, MACD, Trendline, Supply & Demand to entry logic (background)
- Confluence: must satisfy more than half of total logics for entry
- Dashboard: show current confluence; RED if < half, GREEN if ≥ half
- Remove "candle bull merah / bear biru" section from dashboard
- Rename file & references to "Golden Antelier"
- Pip definition: 1 pip = 0.1 (e.g., 4210.50 - 4200.05 = 10.45 = 104.5 pips)
- High frequency trading
- Compile clean (no errors)
- Produce EA SOP and Manual Trade SOP in separate files
- Add Arrow signal + Alert (popup + sound)

## User Choices
- Min confluence = 5/9 (default, adjustable input)
- 1 pip = 0.1 price units (XAUUSD)
- Alert = popup + sound
- SOP format = .md + .pdf
- Trendline & SnD = auto-detect; used for both confluence logic and entry zone

## Implementation Summary
- File renamed: `Golden_Antelier_EA.mq5` (1244 lines)
- 9 confluence logics: EMA, S/R, PA, RSI, Stochastic, Bollinger, MACD, Trendline, SnD
- Pip helper `PipSize() = 10 * _Point` for XAUUSD 2-digit (= 0.1)
- All input params converted from `*_Points` to `*_Pips`
- Dashboard: `Confluence X/9` with green/red coloring + `[ENTRY OK]` / `[NO ENTRY]` tag
- Auto Trendline drawn on chart (lime/tomato)
- Auto SnD zones drawn as filled rectangles (sea green / fire brick)
- Arrow signals on entry (BUY ▲ lime / SELL ▼ red)
- Alert via `Alert()` popup + `PlaySound("alert.wav")`
- Removed candle bull/bear color customization & dashboard section
- Asian session enabled by default for higher trade frequency
- 8 USD news events placeholder (Feb–Mar 2026)

## Deliverables (in /app/output/)
1. `Golden_Antelier_EA.mq5` — main EA file
2. `Golden_Antelier_EA_SOP.md` + `.pdf` — EA Standard Operating Procedure
3. `Manual_Trade_SOP.md` + `.pdf` — Manual trader playbook (same 9-logic system)

## Backlog / Future
- P1: integrate live news API (instead of hardcoded `LoadNews()`)
- P1: add SendNotification() to FireAlert for mobile push
- P2: multi-symbol support (currently XAUUSD only)
- P2: backtesting parameter optimization preset

## Status
- [x] v6.0 / V2: Renamed everything to "Golden Antelier V2"
- [x] v6.0: Adaptive Trend Lines replaces Smart Auto Trendline (logic #10)
- [x] v6.0: Both indicators EMBEDDED via `#resource` (no separate install after compile)
- [x] v6.0: Candle colors — BULL=DodgerBlue, BEAR=Red via ApplyChartStyle
- [x] v5.0 features kekal: 11-logic, frequent mode, bold dashboard, outline panel, Setup Type
- [ ] User compile in MetaEditor F7 WITH indicator files in MQL5/Indicators/ (one-time)
- [ ] After compile: EA .ex5 standalone (no need to keep indicator files)
