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
- [x] EA rewritten with 9-logic confluence
- [x] Dashboard updated (red/green confluence display)
- [x] Candle bull/bear section removed
- [x] Pip math standardized to 1 pip = 0.1
- [x] Arrow + alert system added
- [x] Both SOPs delivered (.md + .pdf)
- [x] v4.1: Trendline ray bounded (+12 bars, not infinite)
- [x] v4.1: Entry line (colored) + SL line (red dashed) with pip labels per position
- [x] v4.1: Elliott Wave cycle visualization (3 past cycles with W1-W5/A-B-C labels)
- [x] v4.1: Setup Type classifier (SCALPING/INTRADAY/SWING) on dashboard, arrow, and alert
- [x] v4.1: Preview setup type shown when no trade open (ATR-based)
- [x] v5.0: Smart Auto Trendline + SMC Analytics via iCustom (logic #10 & #11)
- [x] v5.0: 11-logic confluence (was 9)
- [x] v5.0: Bold + larger dashboard font (Arial Bold 10pt default) with outline panel
- [x] v5.0: Frequent trade mode — session filter off, cooldown 60s, more open trades, tick entry
- [x] v5.0: External indicator status line on dashboard (STL/SMC bull/bear/offline)
- [ ] User to compile in MetaEditor F7 (no MQL5 compiler in sandbox)
- [ ] User to place 2 .ex5 indicators in MQL5/Indicators/ before attach EA
