# Golden Antelier EA — Standard Operating Procedure (SOP)

**Version:** 4.1 (9-Logic Confluence + Wave Cycles + Setup Classifier)
**Symbol:** XAUUSD (Gold) | **Timeframe:** M5 | **Magic:** 20260128

---

## 1. Tujuan EA
Golden Antelier EA adalah Expert Advisor automated trading untuk XAUUSD M5. Guna **9 logic indikator confluence**, **auto-trendline** (bounded, tidak panjang), **auto Supply/Demand zone**, visualisasi **3 cycle Elliott Wave** yang lepas, dan classifier **Scalping / Intraday / Swing** untuk setiap signal.

---

## 2. Definisi Pip
> **1 pip = 0.1 (price units)** untuk XAUUSD.
> Contoh: 4210.50 - 4200.05 = 10.45 = **104.5 pips**.
> Semua input `*_Pips` guna definisi ini.

---

## 3. 9 Logic Confluence

| # | Logic | Bullish (BUY) | Bearish (SELL) |
|---|-------|---------------|----------------|
| 1 | EMA Alignment | EMA8 > EMA21 > EMA50 | EMA8 < EMA21 < EMA50 |
| 2 | Support/Resistance | Price dekat swing low | Price dekat swing high |
| 3 | Price Action | Pin bar / engulfing bullish | Pin bar / engulfing bearish |
| 4 | RSI | RSI 35-65 (bullish bias) | RSI 35-65 (bearish bias) |
| 5 | Stochastic | %K > %D & tak OB, atau < OS | %K < %D & tak OS, atau > OB |
| 6 | Bollinger Bands | Price dekat lower band | Price dekat upper band |
| 7 | MACD | MACD main > signal | MACD main < signal |
| 8 | Trendline (auto, bounded) | Price respect bull TL | Price respect bear TL |
| 9 | Supply & Demand (auto) | Price masuk demand zone | Price masuk supply zone |

### Threshold
- Default `MinConfluence = 5/9`.
- **≥ 5/9** → Entry OK, dashboard HIJAU. **< 5/9** → NO ENTRY, dashboard MERAH.

---

## 4. Setup Type Classifier (BARU)

EA klasifikasi setiap signal / trade kepada **3 kategori** ikut projected TP distance:

| Setup Type | TP Distance | Duration Typical | Warna Dashboard |
|-----------|-------------|-------------------|-----------------|
| **SCALPING** | ≤ 50 pip | < 30 min | Biru (DeepSkyBlue) |
| **INTRADAY** | 51 – 150 pip | 1–4 jam | Emas (Gold) |
| **SWING** | > 150 pip | > 1 hari | Ungu (Magenta) |

### Rules klasifikasi:
- Strategy comment mengandungi "Scalp" → **SCALPING**
- TP ≤ 50 pip → **SCALPING**
- TP > 150 pip → **SWING**
- Lain-lain → **INTRADAY**

### Paparan:
- **Dashboard**: `Setup Type: SCALPING / INTRADAY / SWING` + info detail (score, TP, SL pip)
- **Chart**: Arrow entry + text label `BUY SCALPING 6/9`
- **Alert popup**: `BUY @4210.55 | EW [INTRADAY] | Score 6/9 | SL 80.0pip TP 125.0pip`

### Preview Mode
Bila **tiada trade open**, dashboard tunjuk **projected setup type** berdasarkan ATR semasa:
`Preview LONG proj TP 120 pip (ATR 12.50)` — membolehkan trader plan sebelum entry fire.

---

## 5. Strategy Engine (3 Strategi)

| Strategi | Comment | TP Method | Typical Setup |
|----------|---------|-----------|---------------|
| Elliott Wave | `EW_Buy/EW_Sell` | ATR × 2.5 | INTRADAY / SWING |
| Scalp | `Scalp_Buy/Scalp_Sell` | Fixed 40 pip | SCALPING |
| EMA Cross | `EMA_Buy/EMA_Sell` | ATR × 2.5 | INTRADAY |

Semua wajib lulus filter confluence ≥ 5/9.

---

## 6. Visual Markers Pada Chart (BARU)

| Object | Warna | Kegunaan |
|--------|-------|----------|
| **Bull Trendline** (bounded, +12 bars) | Lime | Connect 2 ascending swing lows (tak extend infinite lagi) |
| **Bear Trendline** (bounded, +12 bars) | Tomato | Connect 2 descending swing highs |
| **Demand Zone** | SeaGreen rectangle | Auto-detected base zone |
| **Supply Zone** | FireBrick rectangle | Auto-detected base zone |
| **Wave Cycle Lines** (past 3 cycles) | Dark Orchid dotted | Zigzag labelled W1 W2 W3 W4 W5 WA WB WC |
| **Wave Labels (current cycle)** | Yellow | W1-W5 / A-B-C terbaharu |
| **Wave Labels (older cycles)** | Dark Orchid | Cycle-2 & Cycle-3 |
| **Entry Line** | DodgerBlue (BUY) / Orange (SELL) | HLINE pada open price |
| **Entry Text** | Green/Red ikut P/L | `ENTRY BUY 0.02  INTRADAY 120 pip  P/L: +15.50 USD` |
| **SL Line** (BARU) | Red dashed | HLINE pada SL price |
| **SL Text** (BARU) | Red | `SL 4200.10 (-85 pip)` |
| **BUY Arrow** | Lime ▲ | Entry signal BUY |
| **SELL Arrow** | Red ▼ | Entry signal SELL |
| **Arrow Text** | Ikut warna arrow | `BUY SCALPING 6/9` |

---

## 7. Elliott Wave Cycles (BARU)

- EA scan sampai **400 bars** belakang, detect pivot points (lookback 4 bars).
- Draw zigzag line **dotted dark orchid** antara pivot berturutan.
- Label setiap pivot: **W1 → W2 → W3 → W4 → W5 → WA → WB → WC** (8 points per cycle).
- Tunjuk **3 cycles lepas** (~24 pivot points).
- **Cycle terbaharu** label warna **kuning** (senang nampak).
- **Cycle lebih lama** label warna **ungu**.

> Guna untuk forward-project: kalau current position Wave 2 end, possibility impulse Wave 3 pending.

---

## 8. Risk Management

| Parameter | Default | Purpose |
|-----------|---------|---------|
| `MaxDailyLossPct` | 5.0% | Stop trading jika daily DD ≥ 5% |
| `MaxOpenTrades` | 3 | Limit position serentak |
| `MaxSL_Pips` | 100 pip | Hard cap SL |
| `BreakevenPips` | 50 pip | Move SL ke BE |
| `TrailingPips` | 80 pip | Trail distance |
| `TrailingStep` | 30 pip | Trail step |

### 3-Phase Trade Management
- **Phase 1**: Entry — SL kat S/R + 10 pip buffer (cap 100 pip)
- **Phase 2**: Profit ≥ 50 pip → SL move ke BE + 0.5 pip
- **Phase 3**: Setiap +30 pip → trail SL 80 pip

---

## 9. Equity-Based Lot

| Equity (USD) | Lot |
|--------------|-----|
| < 500 | 0.01 |
| 500 – 899 | 0.01 |
| 900 – 1299 | 0.02 |
| 1300 – 1699 | 0.03 |
| Tambah 0.01 setiap +$400 | Max 0.15 |

---

## 10. Dashboard Fields

**Top-Left:**
- Account (Balance, Equity, Margin, Free Margin, Margin Level, Drawdown, Total/Daily P/L)
- Lot Sizing (Next Lot, Open/Today/Month Lots)
- EA Status (Session, Structure, Wave, **Confluence X/9 (HIJAU/MERAH)**, Min Conf, Trades)
- **Setup Type** (SCALPING / INTRADAY / SWING) + detail line
- 9-Logic Breakdown

**Bottom-Left:**
- Candle Timer (countdown next M5)
- USD High Impact News (2 next events)

---

## 11. Alert & Arrow Signal

Setiap entry:
1. **Popup alert**: `[Golden Antelier] BUY @4210.55 | EW [INTRADAY] | Score 6/9 | SL 80.0pip TP 125.0pip`
2. **Sound**: `alert.wav`
3. **Arrow** pada chart (lime ▲ / red ▼) + text label `BUY INTRADAY 6/9`
4. **Print log** di tab "Experts"

---

## 12. Input Parameters Penting

| Group | Key Inputs |
|-------|-----------|
| Confluence | `MinConfluence = 5` |
| Trendline | `TL_SwingLookback = 30`, `TL_ExtendBars = 12` (kawal panjang TL) |
| Elliott Wave Visual | `ShowWaveCycles = true`, `WaveCycles = 3`, `Wave_PivotLookback = 4` |
| SnD | `SnD_Impulse_Pips = 50`, `SnD_Buffer_Pips = 15` |
| Alert | `EnableAlertPopup`, `EnableAlertSound`, `AlertSoundFile = "alert.wav"` |

---

## 13. Install & Run

1. Copy `Golden_Antelier_EA.mq5` ke `MQL5/Experts/`.
2. MetaEditor → tekan **F7** untuk compile. Target: **0 errors, 0 warnings**.
3. Buka chart **XAUUSD M5**.
4. Drag EA ke chart. Enable AutoTrading (smiley face hijau).
5. Adjust inputs jika perlu. Tekan OK.

---

## 14. Pre-Flight Checklist

- [ ] Symbol XAUUSD (atau variant)
- [ ] TF M5
- [ ] Spread < 50 points
- [ ] Min equity $100
- [ ] AutoTrading ON
- [ ] News calendar updated dalam `LoadNews()`
- [ ] Sound file `alert.wav` ada di `MQL5/Files/Sounds/`
- [ ] Backtest 3 bulan dulu

---

## 15. Troubleshooting

| Issue | Fix |
|-------|-----|
| Trendline masih panjang | Kurangkan `TL_ExtendBars` ke 5 |
| Wave cycles bersepah | Naikkan `Wave_PivotLookback` ke 6 |
| Setup type sentiasa SCALPING | Naikkan `ATR_TP_Multi` ke 3.5 |
| Entry kerap tapi loss | Naikkan `MinConfluence` ke 6 |
| Trade terlalu jarang | Turunkan `MinConfluence` ke 4, enable Asian |

---

## 16. Performance Tuning

**Frequent Trading:** `MinConfluence=4`, `TradeAsianSession=true`, `ScalpMode=true`, `MaxOpenTrades=5`, `SwingLookback=10`
**Selective (Quality):** `MinConfluence=7`, `ScalpMode=false`, `MaxOpenTrades=1`, `UsePAFilter=true`

---

**END OF EA SOP v4.1**

*Trading XAUUSD bawa risiko tinggi. Backtest & demo dulu. Past performance ≠ future result.*
