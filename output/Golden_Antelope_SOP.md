# Golden Antelope EA — Standard Operating Procedure (SOP)

**Version:** 1.0  
**Symbol:** XAUUSD  
**Timeframe:** M5  
**Pip definition:** 1 pip = 0.10 (XAUUSD 2-digit broker)  
**Magic Number:** 20260130

---

## 1. Konsep EA

Golden Antelope adalah EA hybrid yang menggabungkan **Smart Trendline** + **Smart SMC** secara INLINE (tiada `iCustom`, tiada `#resource`, tiada indicator file luar). Semua logik matematik di-port terus ke dalam satu fail `Golden_Antelope.mq5`.

EA bekerja dalam 3 mod:

| Mod | ATR (pip) | Min Confluence | Cooldown | Sasaran |
|-----|-----------|----------------|----------|---------|
| SCALPING | <= 8 | 4 / 10 | 30 saat | Entry pantas, gerakan kecil |
| INTRADAY | 9 - 20 | 5 / 10 | 60 saat | Setup harian utama |
| SWING | > 20 | 6 / 10 | 120 saat | Trend besar, hold lama |

Pilihan: AUTO (default — EA pilih ikut ATR), atau force SCALPING / INTRADAY / SWING dari input.

---

## 2. Risk Management

- **Max Daily Loss:** 5% dari balance harian (default).
- **Max Open Trades:** 6 posisi serentak (BUY + SELL gabungan).
- **Lot Sizing (equity-based):**
  - Base lot: 0.01 pada equity $500
  - Step: tambah 0.01 lot setiap +$400 equity
  - Max lot: 0.15
- **No fixed Take Profit** — semua trade dikawal oleh **3-Phase Trailing Stop**.

---

## 3. Logik Smart Trendline (INLINED)

EA detect swing high/low, kemudian:

- **Bullish trendline (BIRU)** = 3 swing low menaik → cari **BUY sahaja**.
- **Bearish trendline (MERAH)** = 3 swing high menurun → cari **SELL sahaja**.
- **Fibo zone 50.0 - 61.8** dilukis automatik dari impulse terakhir:
  - Buy zone = retracement zone selepas impulse naik
  - Sell zone = retracement zone selepas impulse turun
- **Setup invalid** kalau harga break Fib 100.0 (anchor) sebelum entry.

### Confirmation entry (Trendline)
- BUY: harga retrace masuk zone 50-61.8, rejection, candle close balik atas 61.8 / 50.0.
- SELL: harga retrace masuk zone 50-61.8, rejection, candle close balik bawah 61.8 / 50.0.

---

## 4. Logik Smart SMC (INLINED)

EA mengira terus dalam kod:

- **Swing pivot** (SwingLen=5)
- **Structure direction**: BOS (Break of Structure) atau CHoCH (Change of Character)
- **Order Block (OB)** Bullish & Bearish dengan filter displacement (ATR x 1.2)
- **Fair Value Gap (FVG)** 3-bar imbalance
- **PDH / PDL / Equilibrium** previous-day high / low / midpoint

### Confirmation entry (SMC)
- **BUY:** struct bullish (BOS naik atau CHoCH bullish) + harga retrace ke Bullish OB / FVG demand → reject / candle close bullish keluar zone.
- **SELL:** struct bearish (BOS turun atau CHoCH bearish) + harga retrace ke Bearish OB / FVG supply → reject / candle close bearish keluar zone.

---

## 5. Confluence Score (10 Logik)

Setiap entry dikira berdasarkan 10 syarat. Min score ditentukan oleh mod aktif (4 / 5 / 6).

| # | Logik | Bull | Bear |
|---|-------|------|------|
| 1 | EMA Fast > Medium > Slow | EF>EM>ES | EF<EM<ES |
| 2 | Harga atas/bawah EMA50 | close > EMA50 | close < EMA50 |
| 3 | RSI bias | RSI > 50 | RSI < 50 |
| 4 | Stochastic | %K > %D | %K < %D |
| 5 | MACD | macd > signal | macd < signal |
| 6 | Smart Trendline arah | tlDir = +1 | tlDir = -1 |
| 7 | Fibo zone aktif | tlSetupLong | tlSetupShort |
| 8 | SMC struct | bullish | bearish |
| 9 | OB / FVG dekat harga | bullish OB hit | bearish OB hit |
| 10 | PDH/PDL/EQ confluence | atas EQ atau dekat PDL | bawah EQ atau dekat PDH |

Confluence 5+ daripada 10 = ENTRY OK (mod INTRADAY).

---

## 6. Stop Loss (SL)

EA mencari SL paling konservatif antara:

- **Smart TL**: bawah/atas Fib 100 + buffer
- **SMC**: bawah Bullish OB low / atas Bearish OB high + buffer
- **Hard cap**: maksimum 100 pip dari entry

Buffer default: 12 pip. SL minimum: 5 pip (untuk elak SL terlalu rapat).

---

## 7. 3-Phase Trailing Stop (NO FIXED TP)

Ini adalah CORE rule Golden Antelope — gantikan TP tetap.

| Phase | Trigger | Action |
|-------|---------|--------|
| **Phase 1** | Profit < 70 pip | SL kekal di tempat asal |
| **Phase 2** | Profit >= **70 pip** | SL pindah ke **Entry + 20 pip** (Break Even + 20) |
| **Phase 3** | Profit >= **100 pip** | Trail SL **40 pip di belakang harga semasa** |

Phase 3 akan terus update setiap tick — SL akan ikut harga selagi harga bergerak ke arah profit. Kalau harga reverse 40 pip, SL hit dan trade tutup dengan profit dikunci.

### Contoh BUY pada 2050.00
- 2050.00 → 2057.00 (+70 pip): SL = 2050.00 + 2.00 = **2052.00** (locked +20 pip)
- 2050.00 → 2060.00 (+100 pip): SL = 2060.00 - 4.00 = **2056.00** (locked +60 pip)
- 2050.00 → 2065.00 (+150 pip): SL = 2065.00 - 4.00 = **2061.00** (locked +110 pip)

---

## 8. Visual / Dashboard

- **Dashboard 9pt uniform** (Arial Bold) di top-left:
  - Account: Balance / Equity / Margin / Free / Margin Lvl / Drawdown / Total P/L / Daily P/L
  - Lot: Next Lot / Open Lots / Today Lots
  - Signal: Confluence (LONG/SHORT) / Min Conf / Trades
  - Smart TL: arah BULL/BEAR + Fib setup
  - SMC: struct + last break (BOS/CHoCH)
- **Wave labels** Elliott: 1, 2, 3, 4, 5, A, B, C (tanpa prefix "W")
- **Entry & SL line** tebal di chart + label P/L LIVE di hujung kanan
- **Custom candle color**: BULL biru, BEAR merah (boleh tukar dari input)
- **Grid disembunyi** untuk chart bersih

---

## 9. Quick-Start Setup

1. Letak `Golden_Antelope.mq5` dalam `MQL5/Experts/`.
2. Compile dalam MetaEditor (F7). **Tiada dependency external** — fail tunggal.
3. Buka chart **XAUUSD M5**.
4. Drag EA ke chart, allow algo trading, klik OK.
5. Default mode = **AUTO**. Biarkan EA pilih SCALPING / INTRADAY / SWING ikut ATR.
6. Pantau dashboard — entry hanya berlaku bila Confluence >= Min.

---

## 10. Setting Yang Disyorkan

| Input | Default | Catatan |
|-------|---------|---------|
| HybridMode | AUTO | Biar EA pilih sendiri |
| MaxDailyLossPct | 5.0 | Stop trade hari itu kalau hit |
| MaxOpenTrades | 6 | Hadkan exposure |
| Phase2_TriggerPips | 70 | Jangan tukar — ini SOP |
| Phase2_SL_OffsetPips | 20 | BE + 20 pip |
| Phase3_TriggerPips | 100 | Trigger trailing |
| Phase3_TrailStepPips | 40 | Step trailing |
| MaxSL_Pips | 100 | Hard cap |
| MinConfluence | 5 | Override mod (set 0 utk biar AUTO) |
| LotMax | 0.15 | Sesuaikan ikut equity |

---

## 11. Disclaimer

EA ini adalah tool bantuan analisis. Trading XAUUSD adalah berisiko tinggi. Gunakan akaun demo dahulu sekurang-kurangnya 2 minggu sebelum live. Patuhi risk management — jangan ubah Phase 2/3 trailing kerana ia adalah core SOP.

---

*Generated for Golden Antelope EA v1.0 — XAUUSD M5*
