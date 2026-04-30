# Manual Trade SOP — Golden Antelier System

**Methodology:** 9-Logic Confluence | XAUUSD M5
**Pip Definition:** 1 pip = 0.1 (e.g., 4210.50 - 4200.05 = 10.45 = 104.5 pips)

---

## 1. Falsafah Trading

> **"Tunggu setup confluence ≥ 5/9. Tanpa confluence, tiada entry."**

Manual trader **mengikut logic yang sama** dengan EA tapi kerjakan secara discretionary. Boleh tambah pertimbangan macro/news/intuition yang EA tak ada.

---

## 2. Pre-Market Routine (Daily — 15 minit sebelum London Open)

1. **Buka chart XAUUSD M5 + H1 + H4** (multi-timeframe context).
2. **Semak news calendar** (forexfactory.com / investing.com) — tandakan high-impact USD news hari ini.
3. **Tarik trendline manual** pada H1 (high-low swing utama).
4. **Mark Supply/Demand zone** pada H4 (last untouched zone).
5. **Tentu bias harian:**
   - H4 trend bullish? → Cari setup BUY je.
   - H4 trend bearish? → Cari setup SELL je.
   - Range? → Trade dari zone ke zone.

---

## 3. Setup Identifikasi (M5)

### Step 1 — Structure Check
- [ ] Higher High + Higher Low → **BULLISH structure** → cari BUY
- [ ] Lower High + Lower Low → **BEARISH structure** → cari SELL
- [ ] CHoCH (Change of Character) baru? → bias bertukar, tunggu confirmation 2 candle

### Step 2 — Tunggu Price Sampai Zone
Hanya entry kalau price **sentuh** salah satu:
- Demand zone (untuk BUY)
- Supply zone (untuk SELL)
- Bull trendline (untuk BUY)
- Bear trendline (untuk SELL)
- Major S/R level

### Step 3 — Confluence Scoring (9 Logic)

Setiap logic yang TRUE = **1 mark**. Minimum **5/9** untuk entry.

#### Checklist BUY:
- [ ] (1) EMA8 > EMA21 > EMA50 ?
- [ ] (2) Price dekat support / swing low ?
- [ ] (3) Pin bar bullish / Bullish engulfing form ?
- [ ] (4) RSI antara 35–65 ?
- [ ] (5) Stochastic %K cross atas %D, atau dari OS area ?
- [ ] (6) Price dekat Bollinger lower band atau bawah middle ?
- [ ] (7) MACD main > signal line ?
- [ ] (8) Price respect bull trendline (ascending lows) ?
- [ ] (9) Price masuk/touch demand zone ?

**TOTAL: ___ /9**
- Jika ≥ 5/9 → **PROCEED ENTRY**
- Jika < 5/9 → **NO TRADE, tunggu setup lain**

#### Checklist SELL:
- [ ] (1) EMA8 < EMA21 < EMA50 ?
- [ ] (2) Price dekat resistance / swing high ?
- [ ] (3) Pin bar bearish / Bearish engulfing form ?
- [ ] (4) RSI antara 35–65 ?
- [ ] (5) Stochastic %K cross bawah %D, atau dari OB area ?
- [ ] (6) Price dekat Bollinger upper band atau atas middle ?
- [ ] (7) MACD main < signal line ?
- [ ] (8) Price respect bear trendline (descending highs) ?
- [ ] (9) Price masuk/touch supply zone ?

**TOTAL: ___ /9**

---

## 4. Entry Execution

### Order Type
- **Market order** kalau price sudah pada zone & confluence confirmed.
- **Limit order** kalau price masih jauh dari zone (set pending pada middle zone).

### Entry Price
- BUY: pada candle close yang confirm setup (open candle seterusnya).
- SELL: sama prinsip.

### Position Size
Ikut equity-based formula:

| Equity (USD) | Lot |
|--------------|-----|
| < 500 | 0.01 |
| 500 – 899 | 0.01 |
| 900 – 1299 | 0.02 |
| 1300 – 1699 | 0.03 |
| 1700 – 2099 | 0.04 |
| Tambah 0.01 setiap +$400 | Max 0.15 |

---

## 5. Stop Loss & Take Profit

### Stop Loss
- **BUY:** Letakkan SL **10 pip di bawah** swing low / demand zone bottom.
- **SELL:** Letakkan SL **10 pip di atas** swing high / supply zone top.
- **Hard cap maksimum: 100 pip** (10 USD pada chart).
- Jika SL natural > 100 pip → **batalkan trade** (R:R tak masuk akal).

### Take Profit
| Mode | TP Distance |
|------|-------------|
| Scalp | +40 pip (4 USD chart move) |
| Swing | ATR × 2.5 (auto compute) |
| Major Move | Next opposite zone |

### Risk:Reward Minimum
- **Scalp:** 1:1.5
- **Swing:** 1:2 atau lebih baik

---

## 6. Trade Management (3 Phase)

### Phase 1 — Entry → BE
- Biar trade run.
- **Tak boleh** move SL closer manual (no panic move).

### Phase 2 — Profit ≥ 50 pip → Move SL ke Breakeven
- Move SL ke entry + 5 pip (untuk cover spread).
- Risk = ZERO. Trade sekarang "free".

### Phase 3 — Profit ≥ 80 pip → Trailing
- Setiap +30 pip move ke arah TP, **trail SL 80 pip** belakang current price.
- Jangan trail terlalu rapat (kena noise/wick).

---

## 7. Risk Per Trade

| Account Size | Risk per Trade | Max Risk Daily |
|--------------|----------------|----------------|
| $100 – $500 | 1% ($1–$5) | 5% |
| $500 – $2000 | 1–2% | 5% |
| $2000+ | 0.5–1% | 5% |

> **STOP TRADING** kalau dah loss 5% dari equity hari tu. Tunggu esok.

---

## 8. Trading Journal Template (per trade)

```
Date / Time:    ____________________
Direction:      BUY / SELL
Entry Price:    ____________________
SL Price:       ____________________  (___ pip)
TP Price:       ____________________  (___ pip)
Lot Size:       ____________________
R:R:            ____________________

Confluence Score: ___ /9
Logic met:
  [ ] EMA  [ ] S/R  [ ] PA  [ ] RSI  [ ] Stoch
  [ ] BB   [ ] MACD [ ] TL  [ ] SnD

Setup type:     EW / Scalp / EMA Cross / Manual
Session:        Asian / London / NY

Result:         WIN +___ pip / LOSS -___ pip / BE
P/L (USD):      ____________________

Lesson learned:
________________________________________________
________________________________________________
```

---

## 9. Mistakes To Avoid

| ❌ Mistake | ✅ Correct |
|-----------|-----------|
| Entry tanpa confluence ≥ 5/9 | Wait for setup |
| Move SL further (averaging loss) | Cut loss & wait next setup |
| Revenge trade selepas loss | Take 30 min break |
| Over-leverage (lot > rule) | Stick to equity-based formula |
| Trade time news (±30 min) | Pause completely |
| Ignore H4 bias | Always trade with HTF trend |
| Take profit terlalu awal | Trust the system, follow trail |

---

## 10. Daily Discipline

- **Max 5 trade sehari** (manual). Quality > quantity.
- **Stop bila +3% profit harian** (lock in gains).
- **Stop bila -5% loss harian** (preserve capital).
- **Journal setiap trade** dalam Excel/Notion.
- **Review weekly** — analisa trade WIN vs LOSS pattern.

---

## 11. Multi-Timeframe Rule

| Timeframe | Purpose |
|-----------|---------|
| H4 | Trend bias utama (HTF direction) |
| H1 | Major S/R, trendline, zone identification |
| M15 | Confirmation structure |
| M5 | **Entry timeframe** (execution) |
| M1 | Optional — fine-tune entry timing |

> Jangan trade lawan H4 trend (counter-trend) kecuali confluence 7/9+.

---

## 12. Mental Discipline

1. **Sebelum entry:** ambil 3 napas dalam, baca semula checklist.
2. **Selepas entry:** tutup chart 30 minit, kerja benda lain. EA system bagi notification kalau perlu action.
3. **Selepas loss:** journal, jangan immediately re-enter. Tunggu next setup minimum 1 jam.
4. **Selepas big win:** stop trading hari tu. Greed = downfall.

---

## 13. Cheat Sheet (Print & Tampal Atas Meja)

```
========================================
  GOLDEN ANTELIER MANUAL TRADE
========================================
1. Check H4 bias        → BULL / BEAR / RANGE
2. Wait price → zone    → Demand / Supply / TL / S-R
3. Score 9 logics       → Min 5/9 untuk entry
4. Risk 1% per trade    → Lot ikut formula
5. SL: swing + 10 pip   → Cap 100 pip
6. TP: 1.5R minimum     → Trail bila +50 pip
7. Max 5 trade/day      → Stop bila ±5% daily
========================================
```

---

**END OF MANUAL TRADE SOP**

*Trade smart. Trade safe. Capital preservation > Profit chasing.*
