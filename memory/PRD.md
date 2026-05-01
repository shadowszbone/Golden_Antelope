# Golden Antelope EA — Product Requirements

## Original problem statement
User minta overhaul EA MT5 (asalnya GoldWaveStructure → Golden Antelier V2) jadi **Golden Antelope v1.0** dengan keperluan:
1. Buang Bollinger Bands, Adaptive Trend Lines, SMC Analytics MT5 — guna Smart SMC.mq5 + Smart Trendline.mq5 sebagai sumber.
2. Logik kedua indicator mesti **INLINE** dalam EA (tiada `iCustom`, tiada `#resource`).
3. **No fixed TP** — guna 3-Phase Trailing:
   - +70 pip → SL = Entry + 20 pip (BE+20)
   - +100 pip → trail SL 40 pip di belakang harga semasa
4. Hybrid mode: Scalping / Intraday / Swing (AUTO via ATR).
5. Visual: dashboard 9pt, wave label 1,2,3,A,B,C, garisan Entry/SL + label P/L live di kanan.
6. SOP baru (EA + Manual) dengan nama Golden Antelope.

User language: **Malay/Indonesian**.

---

## Architecture
- Single MQL5 EA file: `/app/output/Golden_Antelope.mq5` (1196 baris, 49KB).
- Indicator logic ported langsung ke dalam EA — tiada dependency luar.
- PDF generator: `/app/output/build_pdf.py` (Markdown → PDF via fpdf2).

---

## What's been implemented (1 May 2026)

### EA — Golden_Antelope.mq5
- ✅ Smart Trendline INLINE: swing pivot detection, 3-swing trend confirm, Fib 50-61.8 zone draw, Fib 100 invalidation.
- ✅ Smart SMC INLINE: BOS/CHoCH detection, OB (with ATR displacement filter), FVG 3-bar, PDH/PDL/Equilibrium.
- ✅ Hybrid mode: AUTO/SCALPING/INTRADAY/SWING — auto-pick via ATR (8/20 pip thresholds).
- ✅ 3-Phase Trailing (no fixed TP): Phase 2 @ 70pip → BE+20, Phase 3 @ 100pip → 40pip step trail.
- ✅ 10-logic Confluence scoring (EMA stack, EMA50 bias, RSI, Stoch, MACD, TL dir, Fib zone, SMC struct, OB/FVG hit, PDH/PDL/EQ).
- ✅ Equity-based lot: base 0.01 @ $500, +0.01 per +$400, max 0.15.
- ✅ Risk: Daily loss 5%, max 6 open trades, hard SL cap 100 pip + 12 pip buffer.
- ✅ Dashboard: 9pt Arial Bold uniform, panel outline, account/lot/signal/TL/SMC sections.
- ✅ Wave labels 1,2,3,4,5,A,B,C (no "W" prefix).
- ✅ Entry & SL lines (thick, dashed SL) + live P/L label anchored right.
- ✅ Custom candle colors (BULL=DodgerBlue, BEAR=Red), grid hidden.

### SOPs
- ✅ `/app/output/Golden_Antelope_SOP.md` + `.pdf` — EA SOP (11 sections).
- ✅ `/app/output/Golden_Antelope_Manual_SOP.md` + `.pdf` — Manual trading SOP (11 sections, pre-trade checklist, daily routine).

### Cleanup
- ✅ Legacy `Golden_Antelier_V2.*` files removed.

---

## File audit
- Braces balanced: 128/128
- Parens balanced: 842/842
- Functions defined: 34
- No `iCustom` / `#resource` / Bollinger / Adaptive TL legacy traces.
- Only mention of "no iCustom/resource" is in header comment.

---

## Final deliverables (in /app/output/)
- `Golden_Antelope.mq5`
- `Golden_Antelope_SOP.md` + `.pdf`
- `Golden_Antelope_Manual_SOP.md` + `.pdf`
- `build_pdf.py` (utility)

---

## Known limitations
- Sandbox tiada MQL5 compiler — user perlu compile sendiri di MetaEditor (F7).
- Audit dilakukan secara statik (brace/paren count, regex grep) — bukan compile-time.

---

## Backlog / Next ideas (P2/P3)
- Backtest report template (Strategy Tester results CSV → PDF).
- Telegram alert integration (replace popup Alert with bot message).
- Multi-symbol support (sekarang fokus XAUUSD M5 sahaja).
- Optimizer-friendly input grouping for Strategy Tester.
- Trade journal export (auto-CSV log of every entry/exit).
