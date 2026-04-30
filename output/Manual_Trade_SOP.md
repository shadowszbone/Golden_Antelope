# Manual Trade SOP — Golden Antelier System v4.1

**Methodology:** 9-Logic Confluence + Wave Cycle + Setup Classifier | XAUUSD M5
**Pip:** 1 pip = 0.1 (4210.50 - 4200.05 = 10.45 = 104.5 pips)

---

## 1. Falsafah Trading

> **"Tiada confluence ≥ 5/9 → tiada entry. Classify dulu setup sebelum risk capital."**

---

## 2. Setup Type Classification (BARU)

**Sebelum entry**, tentukan setup ini **SCALPING, INTRADAY, atau SWING** dengan formula:

### Decision Tree
```
TP projected (pips) = ?
├── ≤ 50 pip  → SCALPING   (holding < 30 min)
├── 51-150    → INTRADAY   (holding 1-4 jam)
└── > 150     → SWING      (holding > 1 hari)
```

### Guide Klasifikasi per Market Condition

| Market Condition | Best Setup Type | TP Target |
|------------------|-----------------|-----------|
| Low volatility (ATR < 8) | **SCALPING** | 30-50 pip |
| Normal trend (ATR 8-20) | **INTRADAY** | 80-150 pip |
| Strong breakout / news aftermath | **SWING** | 200-400 pip |
| Range-bound | **SCALPING** zone-to-zone | 30-50 pip |
| Elliott Wave 3 impulse | **SWING** | 1.618× Wave 1 |
| Elliott Wave 2/4 pullback entry | **INTRADAY** | Fib 100% extension |

### Rules
- **SCALPING**: Entry minimum confluence 5/9, RR 1:1.5, exit selepas 30 min atau kena TP 40 pip.
- **INTRADAY**: Entry minimum 5/9, RR 1:2, hold sampai session end (NY close).
- **SWING**: Entry minimum **6/9** (selektif), RR 1:3 atau lebih, hold > 1 hari.

---

## 3. Pre-Market Routine (Daily)

1. Buka chart XAUUSD **M5 + M15 + H1 + H4** (multi-TF).
2. Check news calendar (forexfactory). Tandakan high-impact USD news.
3. **H4 bias**: BULL / BEAR / RANGE?
4. **H1**: mark major S/R, major trendline, supply/demand zone.
5. **M15**: identify current Elliott Wave position (W1-W5 atau ABC?)
6. **Plan session**:
   - Asian → Scalping je (low volatility)
   - London open (08:00 GMT) → Breakout setup, INTRADAY
   - NY overlap (13:00-16:00 GMT) → Max opportunity, any type
   - NY close (20:00 GMT) → Avoid

---

## 4. Setup Identification (M5)

### Step 1 — Structure Check
- Higher High + Higher Low → **BULLISH**, cari BUY
- Lower High + Lower Low → **BEARISH**, cari SELL
- CHoCH baru? → bias bertukar, confirmation 2 candle

### Step 2 — Tunggu Price Sampai Zone
Entry hanya bila price touch:
- Demand zone (BUY)
- Supply zone (SELL)
- Bull/bear trendline (respect)
- Major S/R dari HTF
- Fib 38.2-61.8% Wave 2/4 retrace

### Step 3 — Score 9 Logic Confluence

#### BUY Checklist
- [ ] (1) EMA8 > EMA21 > EMA50 ?
- [ ] (2) Price dekat support / swing low ?
- [ ] (3) Pin bar bullish / engulfing ?
- [ ] (4) RSI 35-65 ?
- [ ] (5) Stoch %K > %D, atau dari OS ?
- [ ] (6) Price near BB lower / bawah middle ?
- [ ] (7) MACD main > signal ?
- [ ] (8) Price respect bull trendline ?
- [ ] (9) Price masuk demand zone ?

**TOTAL: ___ /9** → Min 5/9 untuk entry

#### SELL Checklist
- [ ] (1) EMA8 < EMA21 < EMA50
- [ ] (2) Price dekat resistance / swing high
- [ ] (3) Pin bar bearish / engulfing
- [ ] (4) RSI 35-65
- [ ] (5) Stoch %K < %D, atau dari OB
- [ ] (6) Price near BB upper / atas middle
- [ ] (7) MACD main < signal
- [ ] (8) Price respect bear trendline
- [ ] (9) Price masuk supply zone

**TOTAL: ___ /9**

### Step 4 — Classify Setup
Kira projected TP (dari ATR atau next S/R). Tentukan SCALPING / INTRADAY / SWING. Sesuaikan lot size & psychological preparation.

---

## 5. Entry Execution

| Step | Detail |
|------|--------|
| Order | Market (price on zone) / Pending limit (price jauh) |
| Entry price | Candle close confirm setup, execute next candle open |
| Lot size | Ikut equity table (Section 9 EA SOP) |
| SL | Swing + 10 pip buffer (cap 100 pip) |
| TP | Ikut setup type table below |

### TP Table
| Setup | TP |
|-------|-----|
| SCALPING | +40 pip fixed |
| INTRADAY | ATR × 2.5 (biasa 80-150 pip) |
| SWING | Next opposite major zone / fib 1.618 extension |

---

## 6. Stop Loss — WAJIB

- **BUY**: SL **10 pip di bawah** swing low / demand zone bottom.
- **SELL**: SL **10 pip di atas** swing high / supply zone top.
- **Max 100 pip**. Kalau natural > 100 → **CANCEL TRADE**, R:R tak masuk akal.
- **Draw SL line** manual pada chart (horizontal merah dashed) sebagai reminder visual.

---

## 7. Trade Management (3 Phase)

| Phase | Trigger | Action |
|-------|---------|--------|
| 1 — Entry | Trade open | Biar run, **jangan** touch SL |
| 2 — BE | Profit ≥ 50 pip | Move SL ke entry + 5 pip |
| 3 — Trail | Setiap +30 pip | Trail SL 80 pip belakang price |

---

## 8. Risk Per Trade (by Setup Type)

| Setup Type | Risk % Account | Max per Day |
|-----------|-----------------|-------------|
| SCALPING | 0.5% | 2% (max 4 scalps) |
| INTRADAY | 1% | 3% (max 3 trades) |
| SWING | 1.5% | 3% (max 2 trades) |
| **Global cap** | - | **5% daily** |

---

## 9. Journal Template

```
Date/Time:      ___________________
Direction:      BUY / SELL
Setup Type:     SCALPING / INTRADAY / SWING
Entry Price:    ___________________
SL Price:       ________ (___ pip)
TP Price:       ________ (___ pip)
Lot Size:       ___________________
R:R:            ___________________

Confluence:     ___ /9
Logic met:
  [ ] EMA  [ ] S/R  [ ] PA  [ ] RSI  [ ] Stoch
  [ ] BB   [ ] MACD [ ] TL  [ ] SnD

Wave position: W1/W2/W3/W4/W5/A/B/C
HTF bias (H4): BULL / BEAR / RANGE
Session:       Asian / London / NY

Result:         WIN +___ pip / LOSS -___ pip / BE
Hold duration: ___ min
P/L (USD):     ___________________

Did I follow SOP? YES / NO
Lesson:
_________________________________
```

---

## 10. Mistakes To Avoid

| ❌ Mistake | ✅ Correct |
|-----------|-----------|
| Entry tanpa confluence ≥ 5/9 | Tunggu setup confirmed |
| Tak classify setup type | Selalu label SCALPING/INTRADAY/SWING |
| Move SL further (averaging) | Cut loss, tunggu setup baru |
| Revenge trade | Break 30 min |
| SCALPING hold > 1 jam | Close kalau over time |
| SWING tapi risk 3% | Stick risk table |
| Ignore H4 bias | Trade WITH HTF trend |
| TP terlalu awal (cut winner) | Trust trailing system |

---

## 11. Multi-Timeframe Responsibilities

| TF | Role |
|----|------|
| H4 | Macro bias + major zone |
| H1 | Structure + trendline + zone |
| M15 | Elliott Wave count + confirmation |
| **M5** | **Execution** (entry timeframe) |
| M1 | Fine-tune entry candle |

---

## 12. Setup Type Workflow Summary

```
┌─────────────────────────────────────────────┐
│ 1. Check H4 bias                           │
│ 2. M5 wait price → zone/TL                 │
│ 3. Score 9 logics → Min 5/9                │
│ 4. Project TP (pips) → CLASSIFY setup:     │
│      ≤50   → SCALPING (risk 0.5%)          │
│      51-150 → INTRADAY (risk 1%)           │
│      >150  → SWING (risk 1.5%, min 6/9)    │
│ 5. Set SL ≤100 pip                         │
│ 6. Execute                                 │
│ 7. 3-phase management (Entry→BE→Trail)     │
│ 8. Journal                                 │
└─────────────────────────────────────────────┘
```

---

## 13. Cheat Sheet (Print)

```
===============================================
  GOLDEN ANTELIER — MANUAL TRADE v4.1
===============================================
1. H4 bias        → BULL / BEAR / RANGE
2. Price → zone   → Demand/Supply/TL/S-R/Fib
3. 9 logic score  → Min 5/9 (SWING min 6/9)
4. CLASSIFY       → SCALP/INTRA/SWING
5. Risk           → 0.5/1/1.5%
6. SL             → swing + 10 pip (cap 100)
7. TP             → 40/ATRx2.5/fib-1.618
8. Manage         → Entry→BE(50)→Trail(80)
9. Max 5% daily   → STOP kalau kena
10. Journal ALL   → Review mingguan
===============================================
```

---

## 14. Daily Discipline

- **Max 5 trade sehari** (manual). Quality > quantity.
- **Stop +3% profit** → lock in.
- **Stop -5% loss** → preserve capital.
- **Journal setiap trade**.
- **Review weekly** — pattern WIN vs LOSS.

---

## 15. Mental Rules

1. Sebelum klik Buy/Sell: 3 napas dalam, baca cheat sheet.
2. Selepas entry: tutup chart 30 min (kalau SCALPING, 15 min).
3. Selepas loss: journal, **tunggu 1 jam** sebelum re-enter.
4. Selepas big win: stop hari tu. Greed = downfall.
5. Setup type tak match market? **Skip** — bukan setiap hari kena trade.

---

**END OF MANUAL TRADE SOP v4.1**

*Trade smart. Classify first. Preserve capital. Journal always.*
