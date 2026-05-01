# Golden Antelope EA v1.1 — PRD

## Original problem statement
Build standalone MT5 EA `Golden_Antelope.mq5` (XAUUSD M5) yang INLINE Smart Trendline + Smart SMC tanpa `iCustom`/`#resource`. 3-Phase Trailing (no fixed TP). User ingin tangkap semua entry retest opportunities. Bahasa: Malay/Indonesian.

---

## Architecture
- Single MQL5 file: `/app/output/Golden_Antelope.mq5` (1731 lines, 75KB)
- Indicator logic ported langsung — tiada dependency luar
- PDF generator: `build_pdf.py`

---

## Implemented (1 May 2026 — v1.2)

### EA — Golden_Antelope.mq5 (1892 lines, 82KB)
**Visuals:**
- Diagonal trendline + 7 Fib levels + Entry Zone Buy/Sell
- 4 Bullish + 4 Bearish OB (multiple)
- 4 Bullish + 4 Bearish FVG (multiple)
- BOS / CHoCH lines + labels
- PDH / PDL / Equilibrium
- Wave labels Elliott 1,2,3,4,5,A,B,C
- SWEEP label + Retest Zone box
- Top dashboard 9pt + Bottom info panel (countdown/spread/ATR/session)
- Entry/SL lines + live P/L

**Logic:**
- Hybrid AUTO/SCALPING/INTRADAY/SWING
- 3-Phase Trailing (NO TP)
- 10-logic Confluence
- 3 Entry Triggers: TL Fibo / SMC OB / Sweep+Retest
- Equity lot, 5% daily loss, 6 max trades

**Auto Trade Journal (NEW v1.2):**
- CSV auto-write on entry & exit via OnTradeTransaction
- Stored: MQL5/Files/Common/Golden_Antelope_Journal.csv
- 15 columns: EntryTime/ExitTime/Symbol/Direction/Mode/Trigger/Confluence/Lot/EntryPrice/SL/ExitPrice/Pips/ProfitUSD/DurationMin/Comment
- Trigger types tracked: TL_FIBO / SMC_OB / SWEEP_PDH / SWEEP_PDL
- Exit reason auto: SL_HIT / TP_HIT / EA_CLOSE / MANUAL

### SOPs
- Golden_Antelope_SOP.md/.pdf v1.2 (13 sections incl. Journal usage)
- Golden_Antelope_Manual_SOP.md/.pdf v1.1

### File audit
- 1892 lines | 82KB
- Braces 180/180 | Parens 1315/1315
- 50+ functions

---

## Final deliverables (`/app/output/`)
- `Golden_Antelope.mq5`
- `Golden_Antelope_SOP.md` + `.pdf`
- `Golden_Antelope_Manual_SOP.md` + `.pdf`
- `build_pdf.py`

---

## Iteration history
1. **v1.0:** Initial port — Smart TL + SMC inline, basic visuals (incomplete)
2. **v1.0a:** Visual port — Fib levels, Entry Zone, OB/FVG/PDH/PDL, BOS/CHoCH
3. **v1.0b:** Trendline shoot-off fix, bottom info box, OB sensitivity, SOP entry gate
4. **v1.0c:** Algorithm fix — absolute H/L anchor (was using small pivot pairs)
5. **v1.0d:** PDH/PDL Sweep + Retest Reversal trigger
6. **v1.1 (current):** Multiple OB/FVG (was just 1), bigger lookback (80→250 SMC, 200→400 TL), Wave labels (1,2,3,4,5,A,B,C), SOPs updated

---

## Known limitations
- Sandbox tiada MQL5 compiler — user compile sendiri di MetaEditor
- Audit dilakukan secara statik (brace/paren count, regex grep)
- Wave labels = pure alternating swing detection (bukan strict Elliott rule validation)

---

## Backlog
- HTF Bias Filter (H1/H4) untuk filter counter-trend trades
- Telegram alert integration
- News calendar integration (auto-pause sebelum/selepas news)
- Auto trade journal CSV export
- Strategy Tester optimizer-friendly inputs grouping
