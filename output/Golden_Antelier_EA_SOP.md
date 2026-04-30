# Golden Antelier EA — Standard Operating Procedure (SOP)

**Version:** 5.0 (11-Logic + External Indicators + Frequent Trade Mode)
**Symbol:** XAUUSD | **Timeframe:** M5 | **Magic:** 20260128

---

## 1. Apa Baru di v5.0
1. **2 indikator luaran** di-integrate via `iCustom()`:
   - **Smart Auto Trendline** (logic ke-10)
   - **SMC Analytics MT5** (logic ke-11)
2. **Total 11 logic confluence** (dari 9)
3. **Dashboard bold + besar** — font "Arial Bold" size 10 (naik dari 8), ada **outline panel** hitam-emas
4. **Frequent Trade Mode** default:
   - `UseSessionFilter = false` (trade 24/7 — no session block)
   - `MaxOpenTrades = 6` (naik dari 3)
   - `ScalpTP_Pips = 25` (turun dari 40 — faster close)
   - `EntryOnEveryBar = true` (entry boleh fire setiap tick, bukan hanya new bar)
   - `EntryCooldownSec = 60` (safeguard — min 60s between entries)
   - `MaxSL_Pips = 80` (turun dari 100 — tighter SL = more R:R)
   - `BreakevenPips = 30` (BE lebih awal)

---

## 2. Definisi Pip
> **1 pip = 0.1 (price units)** untuk XAUUSD. Contoh: 4210.50 - 4200.05 = 10.45 = **104.5 pips**.

---

## 3. Pemasangan External Indicators (WAJIB baca!)

EA call 2 indikator luaran via `iCustom()`. Sebelum attach EA:

### Step 1: Copy fail .ex5 ke MQL5/Indicators/
Letak kedua-dua file ni dalam folder:
```
<Data Folder MT5>/MQL5/Indicators/
    ├── Smart Auto TrendLine.ex5
    └── SMC Analytics MT5.ex5
```
Buka Data Folder dari MT5: **File → Open Data Folder**.

### Step 2: Verify nama input
Dalam EA inputs, pastikan:
- `SmartTL_Name = "Smart Auto TrendLine"` ← tepat sama dengan nama file (tanpa .ex5)
- `SMC_Name     = "SMC Analytics MT5"`

Kalau nama fail berbeza (e.g., "Smart Auto TrendLine v2.ex5"), update input param tu.

### Step 3: Tweak Buffer Index (kalau perlu)
Default anggap:
- Buffer 0 = bullish signal (BUY arrow / bull line)
- Buffer 1 = bearish signal (SELL arrow / bear line)

Kalau dashboard tunjuk **"STL: OFFLINE"** atau **"SMC: OFFLINE"** walau fail ada, atau signal sentiasa neutral:
1. Buka indikator tu secara manual pada chart dulu.
2. Check "Color" tab — kira berapa buffer dan apa setiap buffer.
3. Update `SmartTL_BufBull / SmartTL_BufBear / SMC_BufBull / SMC_BufBear` ikut buffer sebenar.

Common buffer layouts:
| Indicator Type | Buf0 | Buf1 | Buf2 | Buf3 |
|----------------|------|------|------|------|
| Arrow signals | Buy arrow | Sell arrow | - | - |
| Trendline values | Up TL | Down TL | - | - |
| SMC full | BOS Bull | BOS Bear | OB Bull | OB Bear |

Kalau ragu, `UseSmartTL = false` atau `UseSMC = false` — EA akan fallback ke 9-logic tanpa 2 indikator tu.

---

## 4. 11 Logic Confluence

| # | Logic | Bullish | Bearish |
|---|-------|---------|---------|
| 1 | EMA Alignment | EMA8 > 21 > 50 | EMA8 < 21 < 50 |
| 2 | Support/Resistance | Dekat swing low | Dekat swing high |
| 3 | Price Action | Pin/engulf bull | Pin/engulf bear |
| 4 | RSI | 35-65 bullish | 35-65 bearish |
| 5 | Stochastic | %K>%D & tak OB | %K<%D & tak OS |
| 6 | Bollinger Bands | Dekat lower | Dekat upper |
| 7 | MACD | Main > signal | Main < signal |
| 8 | Auto Trendline | Respect bull TL | Respect bear TL |
| 9 | Supply & Demand | Masuk demand | Masuk supply |
| **10** | **Smart Auto Trendline** (iCustom) | Buf bull active | Buf bear active |
| **11** | **SMC Analytics MT5** (iCustom) | Buf bull active | Buf bear active |

### Threshold
Default `MinConfluence = 5/11` (frequent). **≥5** = hijau [ENTRY OK], **<5** = merah [NO ENTRY].

---

## 5. Dashboard Baru (v5.0)

### Visual Upgrade
- **Font**: Arial Bold, size 10 (configurable via `DashFontSize`)
- **Outline**: Background hitam gelap + border emas, 2px width
- **Header**: size +2 (12pt)
- **Confluence & Setup Type**: highlighted with larger font
- **External Indicator status**: baris bawah tunjuk `STL: BULL  |  SMC: BEAR`

### Fields (top-left, dalam panel)
```
┌──────────────────────────────────┐
│ GOLDEN ANTELIER EA v5.0 | XAUUSD │
│ ── ACCOUNT INFO ─────────────────│
│ Balance / Equity / Margin / etc  │
│ Drawdown / Total P/L / Daily P/L │
│ ── LOT SIZING ───────────────────│
│ Next Lot / Open / Today / Month  │
│ ── EA STATUS ────────────────────│
│ Session / Structure / Wave       │
│ Confluence LONG 6/11 [ENTRY OK]  │← besar & highlighted
│ Min Conf 5/11 needed             │
│ Trades 2 / 6                     │
│ Setup Type INTRADAY              │← besar & colored
│ Preview LONG proj TP 110 pip     │
│ ── 11-LOGIC BREAKDOWN ───────────│
│ EMA SR PA RSI Stoch BB MACD      │
│ TL SnD STL SMC  Dir:LONG         │
│ STL: BULL  |  SMC: ---           │← external indicators
│ Updated: 14:32                   │
└──────────────────────────────────┘
```

Boleh off panel outline: `ShowDashboardPanel = false`.

---

## 6. Frequent Trading Config

| Setting | v4.1 | v5.0 | Impact |
|---------|------|------|--------|
| UseSessionFilter | true | **false** | 24/7 trading |
| MaxOpenTrades | 3 | **6** | 2x more positions |
| MinConfluence | 5/9 | **5/11** | ~45% threshold |
| ScalpTP_Pips | 40 | **25** | Faster close |
| MaxSL_Pips | 100 | **80** | Better R:R |
| BreakevenPips | 50 | **30** | Lock profit earlier |
| EntryOnEveryBar | N/A | **true** | Tick-based, not bar-close |
| EntryCooldownSec | N/A | **60** | Throttle to prevent spam |

Expected: **8-20 trades/day** pada market aktif (London/NY overlap).

### Kalau nak lagi kerap:
- Turunkan `MinConfluence` ke 4
- Turunkan `EntryCooldownSec` ke 30
- Naikkan `MaxOpenTrades` ke 8
- Set `SmartTL` + `SMC` ke `UseSmartTL = false` (kurangkan strict filter) — tapi tidak recommended

### Kalau nak kurangkan (kualiti):
- Naikkan `MinConfluence` ke 7/11
- Enable session filter balik

---

## 7. Setup Type Classifier (dari v4.1)

| Type | TP Range | Duration | Color |
|------|----------|----------|-------|
| SCALPING | ≤ 50 pip | < 30 min | Biru |
| INTRADAY | 51-150 pip | 1-4 jam | Emas |
| SWING | > 150 pip | > 1 hari | Magenta |

Preview mode ditunjuk dalam dashboard bila tiada trade open (projected dari ATR).

---

## 8. Visual Markers (semua kekal dari v4.1)

- **Trendline bounded** (+12 bars, tak infinite)
- **Elliott Wave Cycles** (3 cycles belakang, W1-W5/A-B-C)
- **Entry line** (biru/orange) + **SL line** (merah dashed) + text pip
- **Arrow Buy/Sell** + text label `BUY INTRADAY 6/11`
- **Demand/Supply zones** (auto)

---

## 9. Risk Management

| Parameter | Default | Purpose |
|-----------|---------|---------|
| MaxDailyLossPct | 5% | Stop trading jika DD ≥ 5% |
| MaxOpenTrades | 6 | Limit position serentak |
| MaxSL_Pips | 80 | Hard cap SL |
| BreakevenPips | 30 | Move SL ke BE |
| TrailingPips | 60 | Trail distance |
| TrailingStep | 20 | Trail step |

### 3-Phase Management
- Phase 1: Entry — SL kat S/R + 8 pip
- Phase 2: Profit ≥ 30 pip → SL ke BE
- Phase 3: Setiap +20 pip → trail 60 pip

---

## 10. Alert System

- **Popup**: `[Golden Antelier] BUY @4210.55 | EW [INTRADAY] | Score 7/11 | SL 65pip TP 120pip`
- **Sound**: `alert.wav`
- **Arrow**: chart marker + label setup type + score

---

## 11. Install Checklist

- [ ] 2 file .ex5 (Smart Auto TrendLine, SMC Analytics MT5) dalam `MQL5/Indicators/`
- [ ] EA `Golden_Antelier_EA.mq5` dalam `MQL5/Experts/`
- [ ] Compile EA: MetaEditor F7 → 0 errors, 0 warnings
- [ ] Chart XAUUSD M5
- [ ] AutoTrading ON
- [ ] Dashboard tunjuk `STL: BULL/BEAR/---` dan `SMC: ...` (bukan OFFLINE)
- [ ] Backtest 1 bulan dulu (Strategy Tester dengan "Every tick based on real ticks")

---

## 12. Troubleshooting

| Issue | Fix |
|-------|-----|
| STL/SMC: OFFLINE | Check file name exact, dalam `MQL5/Indicators/`, restart MT5 |
| Signal wrong direction | Swap `BufBull` ↔ `BufBear` input |
| Confluence sentiasa 0/11 | Disable Smart TL + SMC dulu, verify 9-logic naik baru enable |
| Terlalu kerap (spam) | Naikkan `EntryCooldownSec` ke 120 |
| Terlalu jarang | Turunkan `MinConfluence` ke 4 |
| Broker reject order | Lower deviation, check spread (< 80 points) |
| Dashboard keluar screen | Turunkan `DashFontSize` ke 9 |

---

## 13. Performance Expectations

| Mode | Trades/Day | Win Rate Target | R:R Avg |
|------|------------|-----------------|---------|
| Frequent (default v5.0) | 8-20 | 50-55% | 1:1.5 |
| Selective (MinConf 7) | 3-6 | 60-65% | 1:2 |
| Scalp-only | 15-30 | 55-60% | 1:1 |

> Disclaimer: past performance ≠ future result. Always backtest & forward demo.

---

## 14. Input Parameters Quick Reference

**External Indicators:**
- `UseSmartTL / UseSMC` — on/off per indicator
- `SmartTL_Name / SMC_Name` — exact filename
- `SmartTL_BufBull / BufBear` — buffer indices
- `SMC_BufBull / BufBear` — same

**Confluence:**
- `MinConfluence = 5` (out of 11)
- `EntryCooldownSec = 60`
- `EntryOnEveryBar = true`

**Dashboard:**
- `ShowDashboardPanel = true`
- `DashBgColor`, `DashBorderColor`, `DashFont`, `DashFontSize`

---

**END OF EA SOP v5.0**

*Trading XAUUSD bawa risiko tinggi. Backtest + demo WAJIB sebelum live.*
