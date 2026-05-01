# Golden Antelope — Manual Trading SOP v1.1

**Untuk:** Trader manual yang nak ikut logik Golden Antelope EA
**Symbol:** XAUUSD
**TF utama:** M5 (konfirm M15/H1)
**Pip:** 1 pip = 0.10

---

## 1. Mindset Asas

- **5+ confluence dari 10** sebelum entry
- Trend (Smart TL) + Struktur (SMC) MESTI selari
- **Patuhi 3-Phase Trailing** — JANGAN move SL ke arah loss
- **Sekarang ada 3 jenis entry trigger** — pilih yang sesuai

---

## 2. Step-by-Step Manual

### Step 1 — Identifikasi Smart Trendline
- Cari major swing **HIGH + LOW** dalam 400 bar terakhir
- Tarik trendline dari pivot lama → pivot baru
- Bull (L lama → H baru) = 🔵 cari **BUY**
- Bear (H lama → L baru) = 🔴 cari **SELL**
- Sideways → **NO TRADE**

### Step 2 — Lukis Fibo zone (50 - 61.8)
- Anchor: swing HIGH + swing LOW dari Step 1
- Zone 50-61.8 = entry zone
- Fib 100.0 = invalidation level
- Fib 161.8 = TP extension target

### Step 3 — Konfirmasi SMC
- BOS naik / CHoCH bullish baru → bias bull
- BOS turun / CHoCH bearish baru → bias bear
- Tunggu retrace ke OB / FVG yang relevan

### Step 4 — Wave Count (Elliott)
EA auto-tunjuk 2 cycles wave (8 labels setiap cycle: 1,2,3,4,5,A,B,C) dengan validation rules:
- Wave 2 < 100% retrace W1
- Wave 3 NOT shortest
- Wave 4 NOT overlap W1

**Cycle terkini** (warna terang) + **Cycle sebelum** (amber dim, font kecil) untuk konteks.

Gunakan ini untuk:
- Wave 2 retraces W1 → entry continuation arah W1
- Wave 4 retraces W3 → entry continuation arah W3
- Wave B retraces A → entry C arah counter-correction
- **Fib auto-anchor pada W4→W5 swing** = leg terkini, **bergerak dinamik** ikut wave baru terbentuk

### Step 5 — Confluence Check (5+ dari 10)
- [ ] Smart TL arah selari (BIRU/MERAH)
- [ ] Harga dalam Fibo zone 50-61.8
- [ ] SMC struktur selari (BOS/CHoCH baru)
- [ ] Harga sentuh OB / FVG yang relevan
- [ ] EMA8 > 21 > 50 (BUY) atau songsang
- [ ] Harga atas/bawah EMA50
- [ ] RSI bias selari
- [ ] Stochastic bias selari
- [ ] MACD bias selari
- [ ] Confluence dengan PDH/PDL/Equilibrium

### Step 6 — TIGA jenis Trigger Entry

#### 🎯 Trigger A — Trendline Fibo Bounce
- Harga sentuh zone 50-61.8
- Pin bar / engulfing dalam zone
- Candle close balik keluar zone (ke 50.0 untuk BUY, 61.8 untuk SELL)

#### 🎯 Trigger B — SMC Order Block
- Harga dalam Bullish OB / Bearish OB box
- Pin bar / engulfing confirm
- Struct bias selari

#### 🎯 Trigger C — Liquidity Sweep + Retest ⭐ NEW
- Wick break PDH/PDL **TAPI** close balik (failed breakout = liquidity grab)
- CHoCH dalam arah bertentangan muncul
- Tunggu harga retrace balik ke PDH/PDL (±10 pip)
- Pin bar / engulfing confirm di level
- Entry SELL kat retest PDH (selepas sweep + bear CHoCH)
- Entry BUY kat retest PDL (selepas sweep + bull CHoCH)

> Gunakan **TRIGGER C** untuk capture reversal moves yang biasanya terlepas — high R/R setup di key liquidity levels.

---

## 3. Stop Loss

| Setup | SL placement |
|-------|--------------|
| BUY (TL Fibo) | Bawah swing low / Fib 100 + buffer (spread + 5-10 pip) |
| SELL (TL Fibo) | Atas swing high / Fib 100 + buffer |
| BUY (SMC OB) | Bawah Bullish OB low + 1-3 candle wick atau 0.1-0.25 ATR |
| SELL (SMC OB) | Atas Bearish OB high + buffer |
| BUY (Sweep PDL) | Bawah swept candle low + 5 pip |
| SELL (Sweep PDH) | Atas swept candle high + 5 pip |

**Hard cap: max 100 pip.** Kalau SL > 100 pip, refine LTF atau **skip**.

---

## 4. NO FIXED TP — GUNA TRAILING

| Phase | Trigger | Tindakan |
|-------|---------|----------|
| Phase 1 | Profit < 70 pip | **JANGAN sentuh SL** |
| Phase 2 | Profit >= **70 pip** | Move SL ke **Entry + 20 pip** |
| Phase 3 | Profit >= **100 pip** | Trail SL **40 pip belakang harga** |

### Phase 3 Manual Method:
- Setiap 10-20 pip baru, geser SL agar 40 pip dari current price
- JANGAN tarik balik SL
- Kalau SL hit, terima — profit dah locked

### TP Reference (kalau mahu close awal):
- TP1: Equilibrium / mid-range
- TP2: Previous high (BUY) / previous low (SELL)
- TP3: Bearish OB (BUY) / Bullish OB (SELL) atau PDH/PDL
- TP4: Fib 161.8 extension

> Tip: Close 50% di TP1, baki guna trailing.

---

## 5. Zone Invalidation

- **Bullish OB invalid** kalau candle close BAWAH zone low
- **Bearish OB invalid** kalau candle close ATAS zone high
- **Trendline invalid** kalau harga break Fib 100.0
- **Sweep invalid** kalau >50 bar lepas tanpa retest
- Zone disentuh 3+ kali = quality drop. Best: **first/second tap**

---

## 6. Mod Manual

| Mod | ATR | Min Conf | Hold |
|-----|-----|----------|------|
| Scalping | <=8 pip | 4/10 | 20-50 pip |
| Intraday | 9-20 pip | 5/10 | 70-150 pip |
| Swing | >20 pip | 6/10 | 200+ pip |

---

## 7. Risk Per Trade

- **1-2% modal max** per trade
- **6 posisi serentak** max
- **5% daily loss limit** — stop trading hari itu

---

## 8. Pre-Trade Checklist

Sebelum klik BUY/SELL:

1. [ ] Smart TL arah jelas?
2. [ ] Mana trigger anda guna? (A: Fibo / B: OB / C: Sweep)
3. [ ] Confluence 5+ dari 10?
4. [ ] Trigger candle confirm dah keluar?
5. [ ] SL clear (<= 100 pip)?
6. [ ] Lot size = 1-2% risk?
7. [ ] Tiada news high-impact 30 min lagi?
8. [ ] Wave count masuk akal?

Semua YA → entry. Ada satu TIDAK → **skip atau tunggu**.

---

## 9. Common Mistakes

- ❌ Entry blind sebab nampak zone (no trigger)
- ❌ Move SL ke loss bila trade nearing SL
- ❌ Greedy — close awal sebelum Phase 2 (70 pip)
- ❌ Re-enter selepas SL hit pada zone yang sama
- ❌ Trade masa news tanpa rancangan
- ❌ Ubah Phase 2/3 trailing ikut perasaan
- ❌ Skip Trigger C — banyak terlepas reversal opportunities

---

## 10. Daily Routine

- **Pre-London:** Mark PDH/PDL, identify zone H4/H1, scan untuk Wave structure
- **London:** Cari A+ setup, max 2-3 trade
- **NY:** Manage trades, cari setup tambahan ikut momentum
- **Asia:** Reduce size, kalau ATR rendah → scalping mod sahaja
- **End-day:** Journal trades — Trigger mana yang win/lose, refine

---

## 11. Disclaimer

SOP ini panduan strategi. Trading XAUUSD berisiko tinggi. Demo minimum 2 minggu. **Patuhi risk management & trailing rule** — itu yang membezakan profit konsisten dengan account blow-up.

---

*Manual Trading SOP — Golden Antelope v1.1 — XAUUSD M5*
