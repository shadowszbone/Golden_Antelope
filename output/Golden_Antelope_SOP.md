# Golden Antelope EA — Standard Operating Procedure (SOP) v1.1

**Version:** 1.1 (updated dengan 3-trigger entry + Liquidity Sweep + Wave Labels)
**Symbol:** XAUUSD
**Timeframe:** M5
**Pip definition:** 1 pip = 0.10 (XAUUSD 2-digit broker)
**Magic Number:** 20260130

---

## 1. Konsep EA

Golden Antelope adalah EA hybrid yang INLINE Smart Trendline + Smart SMC dalam satu fail tunggal `Golden_Antelope.mq5`. Tiada `iCustom`, tiada `#resource`, tiada indicator file luar.

EA bekerja dalam 3 mod automatic:

| Mod | ATR (pip) | Min Confluence | Cooldown | Sasaran |
|-----|-----------|----------------|----------|---------|
| SCALPING | <= 8 | 4 / 10 | 30 saat | Entry pantas |
| INTRADAY | 9 - 20 | 5 / 10 | 60 saat | Setup harian utama |
| SWING | > 20 | 6 / 10 | 120 saat | Trend besar |

Pilihan: AUTO (default), atau force salah satu mod.

---

## 2. Risk Management

- **Max Daily Loss:** 5% dari balance harian
- **Max Open Trades:** 6 posisi serentak
- **Lot Sizing (equity-based):**
  - Base: 0.01 lot pada equity $500
  - Step: tambah 0.01 lot setiap +$400
  - Max: 0.15 lot
- **NO FIXED TP** — gunakan 3-Phase Trailing Stop

---

## 3. Smart Trendline (INLINED) + Elliott Wave Anchor

EA cari **Elliott Wave count yang sah** dahulu (3 mandatory rules):
1. **Wave 2** must NOT retrace 100% of Wave 1
2. **Wave 3** must NOT be shortest among W1, W3, W5
3. **Wave 4** must NOT overlap Wave 1 territory

ABC corrective: A break W5, B retrace, C extend beyond A.

### 🔄 Fib DINAMIK — Auto-update setiap candle baru
Fib **TIDAK fix** pada satu tempat. Setiap candle baru tutup, EA re-detect Wave count dan re-anchor Fib:

- **Wave 5 baru terbentuk** → Fib auto-move ke W4→W5 swing baru
- **Wave 3 belum complete** → Fib anchor pada W5 cycle sebelum (atau fallback absolute H/L)
- **Cycle baru bermula (Wave 1 keluar)** → Fib auto-shift ke W4→W5 dari cycle yang baru selesai
- **Pattern terganggu / invalidate** → Fallback ke absolute swing H/L 400 bar

Trigger update: setiap `OnTick` selepas candle M5 baru tutup. Jadi Fib sentiasa **hidup** dan ikut struktur terkini.

### Anchor selection
- **Priority 1:** W4→W5 leg dari most recent valid Elliott cycle (= leg impulse paling terkini)
- **Priority 2:** Fallback ke absolute H/L 400 bar kalau Elliott pattern tak detected

### Visual output
- **Trendline diagonal** = OLDER anchor → NEWER anchor (Bull=🔵 BIRU, Bear=🔴 MERAH)
- **7 Fibo levels** auto-draw: 0.0, 23.6, 38.2, 50.0, 61.8, 100.0, 161.8 + label harga
- **Entry Zone** rectangle 50-61.8
- **Setup invalid** kalau harga break Fib 100.0 → cycle anchor akan invalidate

**Trendline diagonal** = OLDER anchor → NEWER anchor (Wave 3 start → Wave 3 end):
- Bull = 🔵 BIRU
- Bear = 🔴 MERAH

**7 Fibo levels** auto-draw: 0.0, 23.6, 38.2, 50.0, 61.8, 100.0, 161.8 + label harga.
**Entry Zone** rectangle 50-61.8.
**Setup invalid** kalau harga break Fib 100.0.

---

## 4. Smart SMC (INLINED)

| Element | Description |
|---------|-------------|
| **BOS / CHoCH** | Garisan struktur dengan label "BOS" atau "CHoCH" |
| **Order Block** | Sehingga **4 Bullish OB + 4 Bearish OB** dengan label |
| **FVG** | Sehingga **4 Bullish FVG + 4 Bearish FVG** |
| **PDH / PDL** | Previous-day high/low dengan label dan price |
| **Equilibrium** | 50% antara PDH-PDL |
| **Wave labels** | Pure Elliott Wave: 1, 2, 3, 4, 5 + A, B, C dengan validasi (W2<100% W1, W3 not shortest, W4 no overlap W1) + zigzag wave line. Sehingga 2 cycle complete. |

---

## 5. **3 ENTRY TRIGGERS** (jangan miss apa-apa retest area)

EA fire entry kalau **MANA-MANA** trigger ini aktif **AND** Confluence Score >= MinConf:

### 🎯 Trigger A — Smart Trendline
- Direction (TL bull/bear) selari dengan setup
- Harga sentuh Fibo zone 50-61.8 dalam 3 bar terakhir
- Bullish/bearish PA candle (pin bar atau engulfing)
- Candle close balik keluar dari zone

### 🎯 Trigger B — Smart SMC
- SMC structure direction selari (BOS/CHoCH baru)
- Harga dalam Bullish OB / Bearish OB zone
- Bullish/bearish PA confirm

### 🎯 Trigger C — Liquidity Sweep + Reversal ⭐ NEW
- **PDH Sweep:** wick break atas PDH **TAPI** close balik bawah (failed breakout)
- **PDL Sweep:** wick break bawah PDL tapi close balik atas
- Confirm CHoCH dalam arah bertentangan
- Auto draw "**SWEEP**" label kuning + "**Retest SELL/BUY Zone**" box di level
- Harga retrace ke broken level (±10 pip) + PA confirm = entry

---

## 6. Confluence Score (10 Logik)

| # | Logik | Bull | Bear |
|---|-------|------|------|
| 1 | EMA Stack | EF>EM>ES | EF<EM<ES |
| 2 | EMA50 bias | close > EMA50 | close < EMA50 |
| 3 | RSI | 35-65 (neutral) | 35-65 |
| 4 | Stochastic | %K>%D & K<80 | %K<%D & K>20 |
| 5 | MACD | macd > signal | macd < signal |
| 6 | Smart TL | tlDir = +1 | tlDir = -1 |
| 7 | Fibo zone hit | inside 50-61.8 | inside 50-61.8 |
| 8 | SMC struct | bullish | bearish |
| 9 | OB / FVG hit | dalam Bullish OB/FVG | dalam Bearish OB/FVG |
| 10 | PA candle | pin bull/bull engulf | pin bear/bear engulf |

Min score: 4 (Scalp), 5 (Intraday), 6 (Swing).

---

## 7. Stop Loss

| Reference | Buy | Sell |
|-----------|-----|------|
| Smart TL | bawah Fib 100 + 12 pip | atas Fib 100 + 12 pip |
| SMC | bawah Bullish OB low + 12 pip | atas Bearish OB high + 12 pip |
| Hard cap | max 100 pip | max 100 pip |

---

## 8. 3-Phase Trailing Stop (NO FIXED TP)

**CORE rule** Golden Antelope:

| Phase | Trigger | Action |
|-------|---------|--------|
| **Phase 1** | Profit < 70 pip | SL kekal asal |
| **Phase 2** | Profit >= **70 pip** | SL pindah ke **Entry + 20 pip** (BE+20) |
| **Phase 3** | Profit >= **100 pip** | Trail SL **40 pip di belakang harga semasa** |

### Contoh BUY @ 2050.00
- 2050 → 2057 (+70): SL = 2052 (locked +20)
- 2050 → 2060 (+100): SL = 2056 (locked +60)
- 2050 → 2065 (+150): SL = 2061 (locked +110)

---

## 9. Visual / Dashboard

### Top-left (9pt uniform):
- Mode (SCALPING/INTRADAY/SWING)
- Account: Balance / Equity / Margin / Free / Drawdown / Total P/L / Daily P/L
- Lot: Next Lot / Open Lots / Today Lots
- Signal: Confluence (LONG/SHORT) / Min Conf / Trades
- Smart TL: arah BULL/BEAR + Fib setup
- SMC: struct + last break (BOS/CHoCH)
- **Sweep status:** PDH/PDL SWEPT + retest ARMED

### Bottom-left (NEW):
- Server Time
- **Next Candle countdown** mm:ss (warna berubah)
- Spread (pip)
- ATR(14) (pip)
- Session (ASIA/LONDON/NY/LATE NY)

### Chart elements:
- 🔵🔴 Diagonal trendline (BULL=biru, BEAR=merah)
- 7 Fibo levels berlabel
- Entry Zone box + label
- 4 Bullish OB + 4 Bearish OB berlabel
- 4 Bullish FVG + 4 Bearish FVG
- BOS / CHoCH label
- PDH / PDL / Equilibrium
- **🟡 SWEEP** label + Retest Zone box
- **Wave labels:** 1, 2, 3, 4, 5, A, B, C + **zigzag amber line** connecting pivots
- Entry/SL line + live P/L di kanan

---

## 10. Quick-Start Setup

1. Copy `Golden_Antelope.mq5` ke `MQL5/Experts/`
2. Compile (F7) — tiada dependency external
3. Buka chart **XAUUSD M5**
4. Drag EA ke chart → Allow algo trading → OK
5. Default mode = AUTO
6. Pantau dashboard — entry hanya bila:
   - Trigger A/B/C aktif **AND**
   - Confluence >= MinConf

---

## 11. Setting Disyorkan

| Input | Default | Catatan |
|-------|---------|---------|
| HybridMode | AUTO | Biar EA pilih |
| MaxDailyLossPct | 5.0 | Auto stop |
| MaxOpenTrades | 6 | Hadkan exposure |
| Phase2_TriggerPips | 70 | **Jangan ubah — SOP** |
| Phase2_SL_OffsetPips | 20 | BE+20 |
| Phase3_TriggerPips | 100 | Trigger trailing |
| Phase3_TrailStepPips | 40 | Step trailing |
| MaxSL_Pips | 100 | Hard cap |
| UseStrictSopEntry | true | Wajib SOP-style trigger |
| UseSweepReversal | true | Aktifkan retest entries |
| Sweep_RetestPips | 10 | Toleransi retest |
| Sweep_ValidBars | 50 | Sweep aktif berapa lama |
| SMC_OB_MaxBoxes | 4 | Bilangan OB dilukis |
| SMC_FVG_MaxBoxes | 4 | Bilangan FVG dilukis |
| TL_Lookback | 400 | Window cari major H/L |
| ShowWaveLabels | true | Tunjuk 1,2,3,4,5,A,B,C |
| ShowWaveLine | true | Zigzag amber connecting wave pivots |
| LotMax | 0.15 | Cap lot |
| **UseTradeJournal** | **true** | **Auto rekod CSV setiap trade** |
| **JournalFileName** | **Golden_Antelope_Journal.csv** | **Stored di MQL5/Files/Common** |

---

## 12. Auto Trade Journal (CSV)

EA auto-rekod setiap trade lengkap ke CSV file. Lokasi:
- Windows: `C:\Users\[user]\AppData\Roaming\MetaQuotes\Terminal\Common\Files\Golden_Antelope_Journal.csv`
- MetaEditor: File → Open Data Folder → MQL5 → Files (atau Common Files folder)

### Kolum CSV:
| Field | Description |
|-------|-------------|
| EntryTime | Tarikh/Masa entry |
| ExitTime | Tarikh/Masa exit |
| Symbol | XAUUSD |
| Direction | BUY / SELL |
| Mode | SCALPING / INTRADAY / SWING |
| **Trigger** | **TL_FIBO / SMC_OB / SWEEP_PDH / SWEEP_PDL** |
| Confluence | 4-10 score |
| Lot | Saiz position |
| EntryPrice | Harga buka |
| SL | Stop Loss |
| ExitPrice | Harga tutup |
| Pips | P/L dalam pip |
| ProfitUSD | P/L USD |
| DurationMin | Lama trade (minit) |
| Comment | SL_HIT / TP_HIT / EA_CLOSE / MANUAL |

### Cara guna untuk analysis:
- Buka di Excel / Google Sheets → pivot table
- Filter by `Trigger` → tengok mana yang highest win rate
- Filter by `Mode` → tengok performance Scalp vs Intraday vs Swing
- Filter by `Comment` → berapa banyak SL hit vs trailing close
- Plot `Pips` distribution untuk identify expectancy

---

## 13. Disclaimer

EA ini tool bantuan analisis. Trading XAUUSD berisiko tinggi. Demo minimum 2 minggu sebelum live. **JANGAN ubah Phase 2/3 trailing rule** — itu core SOP yang membezakan profit konsisten.

---

*Generated for Golden Antelope EA v1.1 — XAUUSD M5*
