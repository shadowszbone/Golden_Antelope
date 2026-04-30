# Golden Antelier EA — Standard Operating Procedure (SOP)

**Version:** 4.0 (9-Logic Confluence Edition)
**Symbol:** XAUUSD (Gold)
**Timeframe:** M5
**Magic Number:** 20260128

---

## 1. Tujuan EA
Golden Antelier EA adalah Expert Advisor automated trading untuk pair XAUUSD pada M5. EA gunakan **9 logic indikator confluence** untuk filter signal entry, dengan **auto-trendline** dan **auto Supply/Demand zone**, plus **arrow signal + alert** setiap kali entry.

---

## 2. Definisi Pip (PENTING!)
> **1 pip = 0.1 (price units)** untuk XAUUSD.
>
> Contoh: 4210.50 - 4200.05 = 10.45 → bersamaan **104.5 pips**.
>
> Semua input parameter `*_Pips` dalam EA gunakan definisi ini (bukan broker "points").

---

## 3. 9 Logic Confluence (Background)

EA scan **9 indicator** semua dalam background (tak tunjuk pada chart, kecuali Trendline & SnD zone). Setiap logic yang dipenuhi = **+1 score**.

| # | Logic | Bullish (BUY) | Bearish (SELL) |
|---|-------|---------------|----------------|
| 1 | **EMA Alignment** | EMA8 > EMA21 > EMA50 | EMA8 < EMA21 < EMA50 |
| 2 | **Support/Resistance** | Price near swing low | Price near swing high |
| 3 | **Price Action** | Bullish pin bar / engulfing | Bearish pin bar / engulfing |
| 4 | **RSI** | RSI 35–65 (bullish bias) | RSI 35–65 (bearish bias) |
| 5 | **Stochastic** | %K > %D & < OB, atau %K < OS | %K < %D & > OS, atau %K > OB |
| 6 | **Bollinger Bands** | Price near lower band | Price near upper band |
| 7 | **MACD** | MACD main > signal | MACD main < signal |
| 8 | **Trendline** (auto) | Price respect bull TL (ascending lows) | Price respect bear TL (descending highs) |
| 9 | **Supply & Demand** (auto) | Price masuk demand zone | Price masuk supply zone |

### Threshold Entry
- Default `MinConfluence = 5` daripada 9.
- **Score ≥ 5/9** → Entry dibenarkan, dashboard **HIJAU**.
- **Score < 5/9** → Entry ditolak, dashboard **MERAH**.

---

## 4. Strategy Engine (3 Strategi)

EA tembak signal melalui 3 strategi berbeza, kesemuanya wajib lulus filter confluence ≥ 5/9:

1. **Elliott Wave Entry** — entry pada Wave 2 retrace (Fib 38.2%–61.8%) atau Wave 4 pullback.
2. **Scalp Mode** — entry rejection candle dekat S/R atau selepas CHoCH.
3. **EMA Cross** — entry bila EMA Fast cross EMA Med + trend filter.

---

## 5. Risk Management

| Parameter | Default | Kegunaan |
|-----------|---------|----------|
| `MaxDailyLossPct` | 5.0% | Stop trading bila daily DD ≥ 5% |
| `MaxOpenTrades` | 3 | Limit position serentak |
| `MaxSL_Pips` | 100 pip | Hard cap SL (~$10 chart move) |
| `BreakevenPips` | 50 pip | Move SL ke BE bila profit ≥ 50 pip |
| `TrailingPips` | 80 pip | Trail distance |
| `TrailingStep` | 30 pip | Trail step |
| `SR_Buffer_Pips` | 10 pip | Buffer beyond S/R |

### 3-Phase Trade Management
- **Phase 1:** Entry — SL pada S/R + buffer (capped 100 pip)
- **Phase 2:** +50 pip profit → SL move ke BE+0.5 pip
- **Phase 3:** Setiap +30 pip → trail SL 80 pip

---

## 6. Equity-Based Lot Sizing

Auto-scale lot ikut equity:

| Equity (USD) | Lot Size |
|--------------|----------|
| < 500 | 0.01 |
| 500 – 899 | 0.01 |
| 900 – 1299 | 0.02 |
| 1300 – 1699 | 0.03 |
| 1700 – 2099 | 0.04 |
| Setiap +400 | +0.01 |
| Max | 0.15 |

---

## 7. Session Filter

| Session | GMT Hours | Default |
|---------|-----------|---------|
| Asian | 0–7 | ✅ ON (high frequency) |
| London | 8–12 | ✅ ON |
| NY | 13–20 | ✅ ON |
| Closed | 21–23 | ❌ OFF |

> Untuk **frequent trading**, Asian session di-enable secara default.

---

## 8. Dashboard (Top-Left)

| Section | Info |
|---------|------|
| Account | Balance, Equity, Margin, Free Margin, Margin Level, Drawdown, Total/Daily P/L |
| Lot Sizing | Next Lot, Open Lots, Today/Month Lots |
| EA Status | Session, Structure, Wave, **Confluence X/9 (HIJAU/MERAH)**, Min Conf Required, Open Trades |
| 9-Logic Breakdown | EMA SR PA RSI Stoch BB MACD TL SnD |

> **Note:** Section "Candle BULL/BEAR" telah **dibuang** dari dashboard mengikut request.

### Bottom-Left
- Candle Timer (countdown next M5 bar)
- USD High Impact News (next 2 events)

---

## 9. Visual Markers Pada Chart

| Object | Color | Meaning |
|--------|-------|---------|
| Bull Trendline | Lime | Connect last 2 ascending swing lows |
| Bear Trendline | Tomato | Connect last 2 descending swing highs |
| Demand Zone | SeaGreen rectangle | Auto-detected demand base |
| Supply Zone | FireBrick rectangle | Auto-detected supply base |
| BUY Arrow | Lime ▲ | Entry signal BUY (anchor top) |
| SELL Arrow | Red ▼ | Entry signal SELL (anchor bottom) |
| H-Line | Lime/Tomato dash | Open position entry price + P/L label |

---

## 10. Alert System

Setiap kali EA buat entry:
1. **Popup alert** (dalam MT5): `[Golden Antelier] BUY @4210.55 | EW | Score 6/9 | SL 80.0 pip`
2. **Sound alert**: play `alert.wav`
3. **Print log**: tulis dalam tab "Experts"

> Push notification ke mobile MT5 = OFF by default. Kalau nak enable, tambah `SendNotification()` dalam `FireAlert()`.

---

## 11. News Filter

EA pause trading **30 minit sebelum & selepas** USD high-impact news (NFP, FOMC, CPI, PPI, dll). Senarai news hardcoded dalam fungsi `LoadNews()` — perlu update manual ikut bulan semasa.

---

## 12. Cara Pasang & Aktifkan

1. Copy `Golden_Antelier_EA.mq5` ke folder `MQL5/Experts/` MT5.
2. Buka MetaEditor → tekan **F7** untuk compile (mesti **0 errors, 0 warnings**).
3. Buka chart **XAUUSD M5**.
4. Drag EA ke chart.
5. Tab "Common" → tick **AutoTrading** + **Allow algorithmic trading**.
6. Tab "Inputs" → adjust parameter ikut keperluan.
7. Klik OK. Pastikan smiley face di top-right chart.

---

## 13. Pre-Flight Checklist

- [ ] Symbol: XAUUSD (atau XAUUSDm/XAUUSDc ikut broker)
- [ ] Timeframe: M5
- [ ] Spread broker < 50 points (0.5 USD)
- [ ] Equity sufficient (min $100 untuk start 0.01 lot)
- [ ] AutoTrading button GREEN
- [ ] News calendar updated dalam `LoadNews()`
- [ ] Sound file `alert.wav` exist dalam `MQL5/Files/Sounds/`
- [ ] Backtest 3 bulan lepas before live (Strategy Tester)

---

## 14. Troubleshooting

| Issue | Cause | Fix |
|-------|-------|-----|
| EA tak buka trade | Confluence < MinConf | Lower `MinConfluence` (cuba 4) |
| Trade terlalu kerap | MinConf terlalu rendah | Naikkan `MinConfluence` ke 6 |
| SL kena cepat | Spread besar / volatility tinggi | Naikkan `MaxSL_Pips` ke 150 |
| Trendline tak appear | Tak cukup swing point | Naikkan `TL_SwingLookback` |
| SnD zone tak appear | Tiada strong impulse recent | Lower `SnD_Impulse_Pips` ke 30 |
| Compile error | Versi MT5 lama | Update MT5 ke build 3815+ |

---

## 15. Performance Tuning Untuk Frequent Trade

Kalau nak trade **lagi kerap**, adjust:
- `MinConfluence = 4` (separuh — agresif)
- `TradeAsianSession = true`
- `ScalpMode = true`
- `MaxOpenTrades = 5`
- `SwingLookback = 10` (detect swing lebih cepat)

Kalau nak trade **lebih selektif** (kualiti tinggi):
- `MinConfluence = 7`
- `UsePAFilter = true`
- `MaxOpenTrades = 1`

---

**END OF EA SOP**

*Disclaimer: Trading XAUUSD bawa risiko tinggi. Backtest & forward test dalam demo sebelum live. Past performance bukan jaminan future result.*
