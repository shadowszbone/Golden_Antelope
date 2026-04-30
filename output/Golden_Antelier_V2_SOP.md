# Golden Antelier V2 — Standard Operating Procedure (SOP)

**Version:** V2 v6.0 (Embedded Indicators + 11-Logic + Frequent Trade)
**Symbol:** XAUUSD | **Timeframe:** M5 | **Magic:** 20260128

---

## 1. Apa Baru di V2 (v6.0)
1. **Rename brand** → "Golden Antelier V2" (EA, dashboard, coding, SOP)
2. **Indicator embedded** via `#resource` directive — setelah compile, **ko tak perlu install indicator dalam Indicators/**. Semua bundled dalam 1 fail `.ex5` EA.
3. **Ganti Smart Auto Trendline → Adaptive Trend Lines** (fail ko bagi)
4. **Candle colors swap:** BULL = **BIRU** (DodgerBlue), BEAR = **MERAH**
5. Semua fitur v5.0 kekal: dashboard bold+outline, frequent mode, 11-logic, setup classifier, wave cycles, entry+SL lines, arrow+alert

---

## 2. PENTING — Cara Compile dengan Embedded Indicators

EA pakai `#resource` directive untuk embed 2 fail indicator:
```mql5
#resource "\\Indicators\\Adaptive Trend Lines.ex5"
#resource "\\Indicators\\SMC Analytics MT5.ex5"
```

### Langkah Compile (satu kali sahaja):
1. Buka MT5 → **File → Open Data Folder**
2. Masuk folder `MQL5/Indicators/`
3. Copy kedua-dua fail **WAJIB ada di sini masa compile**:
   - `Adaptive Trend Lines.ex5`
   - `SMC Analytics MT5.ex5`
4. Copy `Golden_Antelier_V2.mq5` ke `MQL5/Experts/`
5. Buka fail dalam **MetaEditor** → tekan **F7** untuk compile
6. Selepas compile berjaya (0 errors, 0 warnings), fail `Golden_Antelier_V2.ex5` dicipta dengan **kedua-dua indicator embedded**
7. ✅ Lepas ni ko boleh **hantar EA ke machine lain tanpa pasang indicator**

> **Kalau compile fail "cannot find resource file":** pastikan nama fail indicator EXACT sama (case-sensitive, space included) — **"Adaptive Trend Lines.ex5"** dan **"SMC Analytics MT5.ex5"**.

### Kenapa Embedded Lebih Baik?
- Distribusi 1 fail sahaja (EA .ex5)
- Tak kena tinggal fail indicator di user machine
- Lebih secure (indicator tak boleh edit)
- Versioning clear — EA ni lock indicator version masa compile

---

## 3. 11 Logic Confluence

| # | Logic | Bullish | Bearish |
|---|-------|---------|---------|
| 1 | EMA Alignment | EMA8 > 21 > 50 | EMA8 < 21 < 50 |
| 2 | Support/Resistance | Dekat swing low | Dekat swing high |
| 3 | Price Action | Pin/engulf bull | Pin/engulf bear |
| 4 | RSI | 35-65 bull bias | 35-65 bear bias |
| 5 | Stochastic | %K>%D & tak OB | %K<%D & tak OS |
| 6 | Bollinger Bands | Dekat lower | Dekat upper |
| 7 | MACD | Main > signal | Main < signal |
| 8 | Auto Trendline (built-in) | Respect bull TL | Respect bear TL |
| 9 | Supply & Demand (built-in) | Masuk demand | Masuk supply |
| **10** | **Adaptive Trend Lines** (embedded) | Buffer bull aktif | Buffer bear aktif |
| **11** | **SMC Analytics** (embedded) | Buffer bull aktif | Buffer bear aktif |

### Threshold
Default `MinConfluence = 5/11`. **≥5** = HIJAU [ENTRY OK], **<5** = MERAH [NO ENTRY].

---

## 4. Definisi Pip
> **1 pip = 0.1 (price units)**. Contoh: 4210.50 - 4200.05 = 10.45 = **104.5 pips**.

---

## 5. Candle Colors (v6.0)

| Direction | Color | Config |
|-----------|-------|--------|
| BULL (naik) | **Biru** (DodgerBlue) | `BullCandleColor` |
| BEAR (turun) | **Merah** | `BearCandleColor` |

Auto-apply on EA init via `CHART_COLOR_CANDLE_BULL/BEAR` + `CHART_COLOR_CHART_UP/DOWN`.

Nak off: `CustomCandleColor = false` (kekal warna default chart).

---

## 6. Dashboard (Top-Left, Outlined Panel)

```
┌──────────────────────────────────────┐
│ GOLDEN ANTELIER V2  v6.0  |  XAUUSD  │
│ ── ACCOUNT INFO ─────────────────────│
│ Balance / Equity / Margin / Free Mar │
│ Margin Lvl / Drawdown / T-PL / D-PL  │
│ ── LOT SIZING ───────────────────────│
│ Next Lot / Open / Today / Month      │
│ ── EA STATUS ────────────────────────│
│ Session / Structure / Wave           │
│ Confluence LONG 6/11 [ENTRY OK]      │
│ Min Conf 5/11 needed                 │
│ Trades 2 / 6                         │
│ Setup Type INTRADAY                  │
│ Preview LONG proj TP 110 pip         │
│ ── 11-LOGIC BREAKDOWN ───────────────│
│ EMA SR PA RSI Stoch BB MACD          │
│ TL SnD ATL SMC   Dir:LONG            │
│ ATL: BULL  |  SMC: BEAR              │← embedded indicator status
│ Updated: 14:32                       │
└──────────────────────────────────────┘
```

**Styling:** Arial Bold 10pt (header 12pt). Background hitam gelap, border emas 2px.

---

## 7. Adaptive Trend Lines — Guide

### Apa dia?
Adaptive Trend Lines adalah indicator yang draw trendline auto berdasarkan algorithm adaptif (adjust kepada volatility market). Biasanya plot 2 line: upper dan lower adaptive band.

### Buffer Index
Default assumption:
- **Buffer 0** = Upper/Bull line atau Bull signal
- **Buffer 1** = Lower/Bear line atau Bear signal

Kalau dashboard tunjuk signal **songsang**, swap input: `ATL_BufBull = 1`, `ATL_BufBear = 0`.

### Verify Buffer
1. Attach indicator manual pada chart lain
2. Check "Levels/Colors" tab → count buffers
3. Match dengan ATL_BufBull/BufBear
4. Kalau ada lebih dari 2 buffer (e.g., signal arrow + trend line), cuba buffer index yang connect ke arrow first

### Kalau tak pakai
Set `UseAdaptiveTL = false` → EA jadi 10-logic (Adaptive TL excluded). ATL kekal `OFFLINE` dalam dashboard.

---

## 8. SMC Analytics MT5 — Guide

### Apa dia?
Smart Money Concepts analytics: detect **BOS** (Break of Structure), **CHoCH** (Change of Character), **Order Block**, **Fair Value Gap**.

### Buffer
Default:
- **Buffer 0** = Bullish SMC signal (BOS bullish / demand OB / bullish FVG)
- **Buffer 1** = Bearish SMC signal

### Kalau tak pakai
Set `UseSMC = false` → EA jadi 10-logic.

---

## 9. Setup Type Classifier

| Setup | TP | Duration | Risk |
|-------|-----|----------|------|
| SCALPING | ≤50 pip | <30 min | 0.5% |
| INTRADAY | 51-150 pip | 1-4 jam | 1% |
| SWING | >150 pip | >1 hari | 1.5% |

Dashboard tunjuk preview mode bila tiada trade (projected dari ATR).

---

## 10. Frequent Trade Mode (default)

| Setting | Default | Impact |
|---------|---------|--------|
| UseSessionFilter | **false** | 24/7 |
| MaxOpenTrades | 6 | - |
| MinConfluence | 5/11 | - |
| ScalpTP_Pips | 25 | Quick close |
| MaxSL_Pips | 80 | Tight R:R |
| BreakevenPips | 30 | Early BE |
| EntryOnEveryBar | true | Tick-based |
| EntryCooldownSec | 60 | Anti-spam |

Expected: **8-20 trades/day**.

---

## 11. Visual Markers (kekal dari v4.1)

| Object | Color | Meaning |
|--------|-------|---------|
| Bull Trendline (bounded) | Lime | Ascending swing lows |
| Bear Trendline (bounded) | Tomato | Descending swing highs |
| Demand Zone | SeaGreen | Built-in auto |
| Supply Zone | FireBrick | Built-in auto |
| Wave Cycles (3 past) | Dark Orchid dots | W1-W5 A-B-C |
| Entry Line | DodgerBlue/Orange | HLINE at open |
| SL Line | Red dashed | HLINE at SL |
| Arrow BUY/SELL | Lime/Red | Entry marker |
| Arrow Label | Color match | `BUY INTRADAY 6/11` |

---

## 12. Risk Management

- `MaxDailyLossPct = 5%` — Stop bila DD ≥ 5%
- `MaxSL_Pips = 80` — Hard cap
- 3-Phase: Entry → BE(30) → Trail(60)
- Equity-based lot (0.01 → 0.15 max)

---

## 13. Alert System

Setiap entry:
1. Popup: `[Golden Antelier V2] BUY @4210.55 | EW [INTRADAY] | Score 7/11 | SL 65pip TP 120pip`
2. Sound: `alert.wav`
3. Arrow + label on chart
4. Log di tab Experts

---

## 14. Install & First Run Checklist

- [ ] 2 fail indicator (`Adaptive Trend Lines.ex5`, `SMC Analytics MT5.ex5`) dalam `MQL5/Indicators/`
- [ ] `Golden_Antelier_V2.mq5` dalam `MQL5/Experts/`
- [ ] Compile F7 → 0 error, 0 warning
- [ ] Verify `Golden_Antelier_V2.ex5` wujud dalam `MQL5/Experts/`
- [ ] Chart XAUUSD M5
- [ ] AutoTrading ON
- [ ] Dashboard tunjuk `ATL: BULL/BEAR/---` (bukan OFFLINE)
- [ ] Dashboard tunjuk `SMC: BULL/BEAR/---`
- [ ] Candle color biru (BULL) / merah (BEAR) confirmed
- [ ] Backtest 1 bulan dulu

---

## 15. Troubleshooting

| Issue | Fix |
|-------|-----|
| Compile error "resource not found" | Pastikan nama indicator EXACT, file ada dalam `MQL5/Indicators/` |
| ATL/SMC: OFFLINE | Recompile. Kalau masih, check buffer index |
| Signal songsang | Swap `BufBull` ↔ `BufBear` |
| Entry too frequent | Naikkan `EntryCooldownSec` ke 120, atau `MinConfluence` ke 6 |
| Entry too rare | Turunkan `MinConfluence` ke 4 |
| Candle color salah | Set `CustomCandleColor = true` dan restart EA |

---

## 16. Input Quick Reference

**Embedded Indicators:**
- `UseAdaptiveTL`, `ATL_BufBull`, `ATL_BufBear`
- `UseSMC`, `SMC_BufBull`, `SMC_BufBear`

**Candle:**
- `CustomCandleColor`, `BullCandleColor` (DodgerBlue), `BearCandleColor` (Red)

**Confluence:**
- `MinConfluence = 5` (out of 11)
- `EntryCooldownSec = 60`

**Dashboard:**
- `DashFont = "Arial Bold"`, `DashFontSize = 10`
- `ShowDashboardPanel`, `DashBgColor`, `DashBorderColor`

---

**END OF GOLDEN ANTELIER V2 EA SOP**

*Trading XAUUSD bawa risiko tinggi. Backtest + demo WAJIB sebelum live.*
