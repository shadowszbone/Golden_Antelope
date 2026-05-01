# Golden Antelope EA v1.1 — PRD

## Original problem statement
Build standalone MT5 EA `Golden_Antelope.mq5` (XAUUSD M5) yang INLINE Smart Trendline + Smart SMC tanpa `iCustom`/`#resource`. 3-Phase Trailing (no fixed TP). User ingin tangkap semua entry retest opportunities. Bahasa: Malay/Indonesian.

---

## Architecture
- Single MQL5 file: `/app/output/Golden_Antelope.mq5` (1731 lines, 75KB)
- Indicator logic ported langsung — tiada dependency luar
- PDF generator: `build_pdf.py`

---

## Implemented (1 May 2026 — v1.1)

### EA — Golden_Antelope.mq5
**Visuals:**
- ✅ Diagonal trendline (BIRU/MERAH) anchor ke major H/L 400 bar (= "previous structure")
- ✅ 7 Fib levels (0.0/23.6/38.2/50.0/61.8/100.0/161.8) berlabel
- ✅ Entry Zone Buy/Sell box 50-61.8
- ✅ **Multiple Bullish/Bearish OB** (sehingga 4 setiap satu) berlabel
- ✅ **Multiple Bullish/Bearish FVG** (sehingga 4 setiap satu)
- ✅ BOS / CHoCH lines + labels
- ✅ PDH / PDL / Equilibrium dengan label
- ✅ **Wave labels Elliott 1,2,3,4,5,A,B,C** (auto chronological alternating)
- ✅ **SWEEP** label kuning + Retest Zone box (PDH/PDL liquidity grab)
- ✅ Top-left 9pt dashboard (Account/Lot/Signal/TL/SMC/Sweep status)
- ✅ Bottom-left info panel (Server Time/Candle countdown/Spread/ATR/Session)
- ✅ Entry/SL lines tebal + live P/L label di kanan
- ✅ Custom candle colors (BULL=DodgerBlue, BEAR=Red), grid hidden

**Logic:**
- ✅ Hybrid AUTO/SCALPING/INTRADAY/SWING via ATR
- ✅ 3-Phase Trailing (NO fixed TP): 70pip→BE+20, 100pip→trail 40
- ✅ 10-logic Confluence scoring
- ✅ **3 Entry Triggers (OR logic):**
  - **Trigger A:** Smart TL Fibo zone bounce + PA + close keluar zone
  - **Trigger B:** SMC OB hit + struct selari + PA
  - **Trigger C:** PDH/PDL Liquidity Sweep + CHoCH + retest + PA ⭐
- ✅ Equity-based lot, daily loss 5%, max 6 trades, hard SL cap 100 pip

### SOPs
- ✅ `Golden_Antelope_SOP.md/.pdf` v1.1 (12 sections — 3 triggers, sweep+retest, wave labels)
- ✅ `Golden_Antelope_Manual_SOP.md/.pdf` v1.1 (11 sections — pre-trade checklist, daily routine)

### File audit
- Lines: 1731 | Size: 75KB
- Braces 172/172 ✅ | Parens 1195/1195 ✅
- Functions: 46
- 9/9 key modules verified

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
