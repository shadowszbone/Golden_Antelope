# Golden Antelope — Manual Trading SOP

**Untuk:** Trader yang nak trade manual menggunakan logik yang sama macam EA Golden Antelope  
**Symbol:** XAUUSD  
**Timeframe utama:** M5 (boleh konfirm di M15 / H1)  
**Pip:** 1 pip = 0.10

---

## 1. Mindset Asas

- Jangan entry semata-mata sebab nampak satu signal. Cari **5+ confluence dari 10**.
- Trend (Smart TL) + Struktur (SMC) MESTI selari sebelum cari entry.
- Patuhi 3-Phase Trailing — JANGAN move SL ke arah loss bila trade running.

---

## 2. Step-by-Step Manual Setup

### Step 1 — Tentukan arah dari Smart Trendline
- Tarik trendline dari 3 swing low naik = **BULL (cari BUY sahaja)**.
- Tarik trendline dari 3 swing high turun = **BEAR (cari SELL sahaja)**.
- Kalau struktur tak jelas (sideways) → **NO TRADE**.

### Step 2 — Lukis Fibo zone (50 - 61.8)
- Dari impulse terakhir (anchor swing high & low).
- Zone 50-61.8 = **entry zone**. 100.0 = invalidation level.

### Step 3 — Konfirmasi SMC
- **Bull bias:** kena ada BOS naik atau CHoCH bullish baru.
- **Bear bias:** kena ada BOS turun atau CHoCH bearish baru.
- Tunggu price retrace ke OB / FVG yang relevan.

### Step 4 — Confluence Check (5+ dari 10)
- [ ] Trendline arah selari (Smart TL Biru/Merah)
- [ ] Harga dalam Fibo zone 50-61.8
- [ ] SMC struktur selari (BOS / CHoCH baru)
- [ ] Harga sentuh OB / FVG demand (BUY) atau supply (SELL)
- [ ] EMA8 > EMA21 > EMA50 (BUY) atau songsang (SELL)
- [ ] Harga atas EMA50 (BUY) atau bawah (SELL)
- [ ] RSI > 50 (BUY) atau < 50 (SELL)
- [ ] Stochastic %K > %D (BUY) atau < (SELL)
- [ ] MACD bias selari
- [ ] Confluence dengan PDH / PDL / Equilibrium

### Step 5 — Tunggu Trigger Candle
- **BUY:**
  - Bullish pin bar / engulfing dalam zone, ATAU
  - Mini CHoCH bullish di M1/M5 dalam zone, ATAU
  - Sweep low kecil + reject + candle close atas 61.8 / 50.0
- **SELL:**
  - Bearish pin bar / engulfing dalam zone, ATAU
  - Mini CHoCH bearish di M1/M5 dalam zone, ATAU
  - Sweep high kecil + reject + candle close bawah 61.8 / 50.0

---

## 3. Stop Loss

| Setup | SL placement |
|-------|--------------|
| BUY (Trendline) | Bawah swing low / Fib 100.0 + buffer (spread + sedikit ruang) |
| SELL (Trendline) | Atas swing high / Fib 100.0 + buffer |
| BUY (SMC) | Bawah low Bullish OB + 1-3 candle wick atau 0.1-0.25 ATR |
| SELL (SMC) | Atas high Bearish OB + buffer yang sama |

**Hard cap: maksimum 100 pip.** Kalau SL keluar dari range ini, refine zone di lower TF atau **skip setup**.

---

## 4. Take Profit — TIADA TP TETAP, GUNA TRAILING

Ini perbezaan utama Golden Antelope dengan SOP biasa:

| Phase | Trigger | Tindakan |
|-------|---------|----------|
| Phase 1 | Profit < 70 pip | **JANGAN sentuh SL.** Biar trade jalan. |
| Phase 2 | Profit >= **70 pip** | Move SL ke **Entry + 20 pip** (Break Even + 20). |
| Phase 3 | Profit >= **100 pip** | Mula trail manual: SL = harga semasa - **40 pip** (BUY) atau + 40 pip (SELL). |

### Cara trail Phase 3 manual:
- Setiap kali harga bergerak ke arah profit lebih jauh, geser SL agar sentiasa **40 pip di belakang harga semasa**.
- JANGAN tarik SL ke arah loss.
- Kalau SL hit, terima — trade ditutup dengan profit terkunci.

### Reference TP (kalau anda mahu manual close awal)
- TP1: Equilibrium / mid-range
- TP2: Previous high (BUY) / low (SELL) atau liquidity pool
- TP3: Bearish OB (BUY) / Bullish OB (SELL) atau PDH/PDL

> Tip: Kalau guna TP berlapis, close 50% di TP1 dan biar baki guna trailing.

---

## 5. Zone Invalidation

- **Bullish OB invalid** kalau candle close BAWAH zone low.
- **Bearish OB invalid** kalau candle close ATAS zone high.
- Trendline **invalid** kalau harga break Fib 100.0 sebelum entry.
- Zone yang dah disentuh **3 kali atau lebih** = quality turun. Best entry biasanya **first tap atau second tap** sahaja.
- Zone terlalu besar sampai SL > 100 pip = **skip**.

---

## 6. Mod Trading Manual

| Mod | Bila guna | Confluence min | Hold target |
|-----|-----------|----------------|-------------|
| **Scalping** | ATR rendah (<=8 pip), session sepi | 4 / 10 | 20-50 pip |
| **Intraday** | ATR sederhana (9-20 pip), London/NY | 5 / 10 | 70-150 pip |
| **Swing** | ATR tinggi (>20 pip), news / berita besar | 6 / 10 | 200+ pip |

Mod scalping SL pendek (15-30 pip), mod swing SL lebar (60-100 pip).

---

## 7. Risk Per Trade

- Max risk per trade: **1-2% modal**.
- Max trade serentak: **6 posisi** (sama macam EA).
- Daily loss limit: **5%** — stop trading hari itu kalau hit.

---

## 8. Pre-Trade Checklist

Sebelum klik BUY / SELL, tanya diri:

1. [ ] Trendline arah jelas (BIRU atau MERAH)?
2. [ ] Harga dalam Fibo zone 50-61.8?
3. [ ] SMC struktur selari (BOS/CHoCH baru)?
4. [ ] Confluence 5+ dari 10?
5. [ ] Trigger candle confirm dah keluar?
6. [ ] SL clear (<= 100 pip), buffer dah masuk?
7. [ ] Lot size ikut risk 1-2%?
8. [ ] Tiada news high-impact dalam 30 minit?

Kalau **YA semua** → entry. Kalau ada satu **TIDAK** → skip atau tunggu.

---

## 9. Common Mistakes (Elakkan)

- Entry blind sebab nampak zone — TIADA confirmation.
- Move SL ke arah loss bila trade nearing SL.
- Greedy — tutup awal sebelum Phase 2 (70 pip).
- Re-enter selepas SL hit pada setup yang sama (zone dah invalid).
- Trade masa news tanpa rancangan.
- Ubah Phase 2/3 trailing rule ikut perasaan.

---

## 10. Daily Routine

- **Sebelum London open:** Mark PDH / PDL / Equilibrium, identify zone H4 / H1.
- **Masa London:** Cari setup A+ confluence, max 2-3 trade.
- **Masa NY:** Manage open trade, cari setup tambahan ikut momentum.
- **Asia:** Reduce size atau no trade kalau ATR rendah.
- **Akhir hari:** Review trade, journal setup yang berjaya & gagal.

---

## 11. Disclaimer

SOP ini adalah panduan strategi. Trading XAUUSD berisiko tinggi. Demo minimum 2 minggu sebelum live. Patuhi risk management dan trailing rule — itu yang membezakan profit konsisten dengan account blow-up.

---

*Manual Trading SOP — Golden Antelope v1.0 — XAUUSD M5*
