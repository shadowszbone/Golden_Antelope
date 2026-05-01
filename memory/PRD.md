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

### EA — Golden_Antelope.mq5 (1459 baris, 62KB)
- ✅ Smart Trendline INLINE: swing pivot, **diagonal trendline (BIRU bull / MERAH bear)** dilukis dari 3 pivot pair, 7 level Fibo (0.0/23.6/38.2/50.0/61.8/100.0/161.8) setiap satu dengan label harga di hujung kanan, **"Entry Zone Buy/Sell"** rectangle berlabel di tengah zone 50-61.8.
- ✅ Smart SMC INLINE: BOS/CHoCH dilukis sebagai garis horizontal + label "BOS"/"CHoCH" pada setiap struktur swing, OB boxes dengan label "Bullish OB"/"Bearish OB" di tengah, FVG boxes dengan label "FVG", PDH/PDL/Equilibrium sebagai trend line + label di kanan chart.
- ✅ FIX: arah BUY/SELL impulse Fibo dibetulkan (sebelum ini terbalik — anchor low mestilah lebih tua dari anchor high untuk BUY).
- ✅ Hybrid mode AUTO/SCALPING/INTRADAY/SWING via ATR.
- ✅ 3-Phase Trailing (no fixed TP): Phase 2 @ 70pip → BE+20, Phase 3 @ 100pip → 40pip step trail.
- ✅ 10-logic Confluence scoring.
- ✅ Equity-based lot, daily loss 5%, max 6 trades, hard SL cap 100 pip.
- ✅ Dashboard 9pt Arial Bold uniform, panel outline, account/lot/signal/TL/SMC sections.
- ✅ Wave labels 1,2,3,4,5,A,B,C.
- ✅ Entry & SL lines (thick) + live P/L label anchored right.
- ✅ Custom candle colors (BULL=DodgerBlue, BEAR=Red).

### Helper architecture
- 3 fungsi generic drawing: `GA_Trend()`, `GA_Text()`, `GA_Box()`, `GA_DeletePrefix()` — disesuaikan dari Smart_SMC + Smart_Trendline source asli.

### SOPs
- ✅ `Golden_Antelope_SOP.md` + `.pdf`
- ✅ `Golden_Antelope_Manual_SOP.md` + `.pdf`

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
