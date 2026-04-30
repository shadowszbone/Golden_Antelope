//+------------------------------------------------------------------+
//|           GOLDEN ANTELIER V2 — v6.0 | 11-LOGIC CONFLUENCE        |
//|  Elliott Wave + Market Structure + Multi-Indicator Confluence    |
//|  Embedded Indicators (via #resource):                            |
//|     - Adaptive Trend Lines   (replaces Smart Auto Trendline)     |
//|     - SMC Analytics MT5                                          |
//|  Core Indicators: EMA | S/R | PA | RSI | Stoch | BB | MACD | TL  |
//|                   Supply & Demand                                |
//|  Symbol: XAUUSD M5 | Pip: 1 pip = 0.1 (price units)              |
//|  Candle colors: BULL = Blue  |  BEAR = Red                       |
//+------------------------------------------------------------------+
#property copyright   "Golden Antelier V2 v6.0"
#property version     "6.00"
#property description "Golden Antelier V2 | 11-Logic Confluence | Embedded Indicators"
#property strict

// Embed external indicators into EA binary — NO need to install separately
// after EA is compiled. Files MUST exist in MQL5/Indicators/ at COMPILE TIME.
#resource "\\Indicators\\Adaptive Trend Lines.ex5"
#resource "\\Indicators\\SMC Analytics MT5.ex5"

#include <Trade\Trade.mqh>
#include <Trade\PositionInfo.mqh>
#include <Trade\SymbolInfo.mqh>

CTrade         trade;
CPositionInfo  posInfo;
CSymbolInfo    symInfo;

//============================================================
//  INPUT PARAMETERS
//============================================================

input group "=== RISK MANAGEMENT ==="
input double   MaxDailyLossPct    = 5.0;
input int      MaxOpenTrades      = 6;     // v5.0: raised for frequent trade

input group "=== TRAILING STOP (in PIPS) ==="
input bool     UseTrailingStop    = true;
input int      TrailingPips       = 60;    // v5.0: tighter for scalp
input int      TrailingStep       = 20;
input int      BreakevenPips      = 30;    // v5.0: BE earlier

input group "=== SL SETTINGS (in PIPS) ==="
input int      MaxSL_Pips         = 80;    // v5.0: tighter
input int      SR_Buffer_Pips     = 8;

input group "=== EQUITY LOT SIZING ==="
input double   LotBase_Equity     = 500.0;
input double   LotStep_Equity     = 400.0;
input double   LotBase_Size       = 0.01;
input double   LotStep_Size       = 0.01;
input double   LotMax             = 0.15;

input group "=== CONFLUENCE FILTER (11 logics) ==="
input int      MinConfluence      = 5;     // Min signals required (out of 11) — frequent
input int      EntryCooldownSec   = 60;    // v5.0: min seconds between entries (any direction)

input group "=== ELLIOTT WAVE ==="
input int      SwingLookback      = 15;
input int      WaveMinBars        = 5;
input double   FibLevel_382       = 0.382;
input double   FibLevel_500       = 0.500;
input double   FibLevel_618       = 0.618;
input double   FibExtend_1618     = 1.618;

input group "=== MARKET STRUCTURE ==="
input int      StructureLookback  = 50;
input int      CHoCH_Bars         = 10;
input double   StructureBuffer_Pips = 8.0;

input group "=== EMA / RSI / ATR ==="
input int      EMA_Fast           = 8;
input int      EMA_Medium         = 21;
input int      EMA_Slow           = 50;
input int      RSI_Period         = 14;
input int      RSI_OB             = 65;
input int      RSI_OS             = 35;
input int      ATR_Period         = 14;
input double   ATR_SL_Multi       = 1.5;
input double   ATR_TP_Multi       = 2.5;

input group "=== STOCHASTIC ==="
input int      Stoch_K            = 14;
input int      Stoch_D            = 3;
input int      Stoch_Slow         = 3;
input int      Stoch_OB           = 80;
input int      Stoch_OS           = 20;

input group "=== BOLLINGER BANDS ==="
input int      BB_Period          = 20;
input double   BB_Dev             = 2.0;
input int      BB_Buffer_Pips     = 15;    // Tolerance from band

input group "=== MACD ==="
input int      MACD_Fast          = 12;
input int      MACD_Slow          = 26;
input int      MACD_Signal        = 9;

input group "=== TRENDLINE (Auto) ==="
input int      TL_SwingLookback   = 30;
input int      TL_Buffer_Pips     = 20;    // Distance tolerance from trendline
input int      TL_ExtendBars      = 12;    // Extend trendline X bars into future

input group "=== ELLIOTT WAVE VISUAL ==="
input bool     ShowWaveCycles     = true;
input int      WaveCycles         = 3;     // Number of past cycles to draw
input int      Wave_PivotLookback = 4;     // Bars either side to qualify as pivot
input int      Wave_MaxBars       = 400;   // Scan range for pivots

input group "=== SUPPLY & DEMAND (Auto) ==="
input int      SnD_Lookback       = 80;
input double   SnD_Impulse_Pips   = 50;    // Min impulse to mark zone
input int      SnD_Buffer_Pips    = 15;

input group "=== PRICE ACTION ==="
input bool     UsePAFilter        = true;
input double   PinBarWickRatio    = 2.0;

input group "=== SESSION FILTER ==="
input bool     UseSessionFilter   = false; // v5.0: OFF — trade 24/7 for max frequency
input int      LondonOpen         = 8;
input int      NYOpen             = 13;
input int      SessionClose       = 21;
input bool     TradeAsianSession  = true;

input group "=== SCALP MODE ==="
input bool     ScalpMode          = true;
input int      ScalpTP_Pips       = 25;    // v5.0: smaller TP for faster close
input int      ScalpRSI_Long      = 45;
input int      ScalpRSI_Short     = 55;
input bool     EntryOnEveryBar    = true;  // v5.0: allow tick-based entry (not only new bar)

input group "=== EMBEDDED INDICATORS (resource) ==="
input bool     UseAdaptiveTL      = true;  // Adaptive Trend Lines (embedded)
input int      ATL_BufBull        = 0;     // Buffer index for bullish line/arrow
input int      ATL_BufBear        = 1;     // Buffer index for bearish line/arrow
input bool     UseSMC             = true;  // SMC Analytics MT5 (embedded)
input int      SMC_BufBull        = 0;
input int      SMC_BufBear        = 1;

input group "=== DASHBOARD & VISUALS ==="
input bool     ShowDashboard      = true;
input bool     ShowCandleTimer    = true;
input bool     ShowNewsPanel      = true;
input bool     ShowPLOnChart      = true;
input bool     HideGridLines      = true;
input bool     ShowSnDZones       = true;
input bool     ShowTrendlines     = true;
input bool     ShowDashboardPanel = true;
input color    DashBgColor        = C'18,18,25';
input color    DashBorderColor    = clrGold;
input string   DashFont           = "Arial Bold";
input int      DashFontSize       = 9;      // v6.1: uniform 9pt across dashboard

input group "=== CANDLE COLORS ==="
input bool     CustomCandleColor  = true;
input color    BullCandleColor    = clrDodgerBlue;   // v6.0: BULL = BLUE
input color    BearCandleColor    = clrRed;          // v6.0: BEAR = RED

input group "=== ARROW SIGNAL & ALERT ==="
input bool     ShowArrowSignal    = true;
input bool     EnableAlertPopup   = true;
input bool     EnableAlertSound   = true;
input string   AlertSoundFile     = "alert.wav";
input color    BuyArrowColor      = clrLime;
input color    SellArrowColor     = clrRed;

input group "=== NEWS FILTER ==="
input bool     PauseOnHighImpact  = true;
input int      NewsBufferMins     = 30;

input int      MagicNumber        = 20260128;

//============================================================
//  GLOBALS
//============================================================

int      handleEMA_Fast, handleEMA_Med, handleEMA_Slow;
int      handleRSI, handleATR;
int      handleStoch, handleBB, handleMACD;
int      handleATL         = INVALID_HANDLE;  // Adaptive Trend Lines (embedded)
int      handleSMC         = INVALID_HANDLE;
datetime lastEntryTime     = 0;

double   dailyStartBalance  = 0;
datetime lastBarTime        = 0;

double   lastSwingHigh      = 0;
double   lastSwingLow       = 0;
double   prevSwingHigh      = 0;
double   prevSwingLow       = 0;
bool     bullishStructure   = false;
bool     bearishStructure   = false;
bool     chochDetected      = false;

int      waveCount          = 0;
bool     inCorrection       = false;
double   fibHigh = 0, fibLow = 0;

string   PRE                = "GAE_";

double   dailyLots          = 0;
double   monthlyLots        = 0;
datetime lastDayReset       = 0;
datetime lastMonthReset     = 0;

// Auto Trendline globals
double   tlBullStart = 0, tlBullEnd = 0; datetime tlBullStartT = 0, tlBullEndT = 0;
double   tlBearStart = 0, tlBearEnd = 0; datetime tlBearStartT = 0, tlBearEndT = 0;

// Auto SnD globals
double   demandZoneTop    = 0, demandZoneBot   = 0;
double   supplyZoneTop    = 0, supplyZoneBot   = 0;
datetime demandZoneTime   = 0, supplyZoneTime  = 0;

// Last confluence (for dashboard)
int      lastConfLong  = 0;
int      lastConfShort = 0;
int      lastConfShown = 0;
bool     lastConfIsLong = true;

// Setup type tracking
string   lastSetupType = "---";
string   lastSetupInfo = "Waiting for signal...";

struct NewsEvent { string title; datetime eventTime; };
NewsEvent newsArr[20];
int       newsCnt = 0;

//============================================================
//  PIP HELPER  (1 pip = 0.1 for XAUUSD 2-digit ; 10 * _Point)
//============================================================

double PipSize()
{
   int digits = (int)SymbolInfoInteger(_Symbol, SYMBOL_DIGITS);
   if(digits == 3 || digits == 5) return 10.0 * _Point;
   if(digits == 2) return 10.0 * _Point;   // XAUUSD: _Point=0.01, pip=0.1
   return _Point;
}

double PipsToPrice(double pips) { return pips * PipSize(); }
double PriceToPips(double pr)   { return pr / PipSize(); }

//============================================================
//  EQUITY-BASED LOT
//============================================================

double EquityLot()
{
   double equity = AccountInfoDouble(ACCOUNT_EQUITY);
   double lot    = LotBase_Size;
   if(equity >= LotBase_Equity)
   {
      double steps = MathFloor((equity - LotBase_Equity) / LotStep_Equity) + 1;
      lot = LotBase_Size + steps * LotStep_Size;
   }
   lot = MathMin(lot, LotMax);
   double ls = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_STEP);
   double mn = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN);
   double mx = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MAX);
   lot = MathFloor(lot / ls) * ls;
   lot = MathMax(lot, mn);
   lot = MathMin(lot, mx);
   return lot;
}

//============================================================
//  SL CALCULATOR
//============================================================

double CalcSL_Long(double entryPrice)
{
   double buf     = PipsToPrice(SR_Buffer_Pips);
   double hardCap = PipsToPrice(MaxSL_Pips);
   double srSL    = (lastSwingLow > 0) ? lastSwingLow - buf : entryPrice - hardCap;
   double sl      = MathMax(srSL, entryPrice - hardCap);
   return NormalizeDouble(sl, _Digits);
}

double CalcSL_Short(double entryPrice)
{
   double buf     = PipsToPrice(SR_Buffer_Pips);
   double hardCap = PipsToPrice(MaxSL_Pips);
   double srSL    = (lastSwingHigh > 0) ? lastSwingHigh + buf : entryPrice + hardCap;
   double sl      = MathMin(srSL, entryPrice + hardCap);
   return NormalizeDouble(sl, _Digits);
}

//============================================================
//  PRICE ACTION
//============================================================

bool IsPinBarBull(int shift = 1)
{
   double o = iOpen(_Symbol,  PERIOD_M5, shift);
   double h = iHigh(_Symbol,  PERIOD_M5, shift);
   double l = iLow(_Symbol,   PERIOD_M5, shift);
   double c = iClose(_Symbol, PERIOD_M5, shift);
   double body = MathAbs(c - o);
   if(body == 0) return false;
   double lowerWick = MathMin(o, c) - l;
   double upperWick = h - MathMax(o, c);
   return (lowerWick >= body * PinBarWickRatio && upperWick <= body * 0.5);
}

bool IsPinBarBear(int shift = 1)
{
   double o = iOpen(_Symbol,  PERIOD_M5, shift);
   double h = iHigh(_Symbol,  PERIOD_M5, shift);
   double l = iLow(_Symbol,   PERIOD_M5, shift);
   double c = iClose(_Symbol, PERIOD_M5, shift);
   double body = MathAbs(c - o);
   if(body == 0) return false;
   double upperWick = h - MathMax(o, c);
   double lowerWick = MathMin(o, c) - l;
   return (upperWick >= body * PinBarWickRatio && lowerWick <= body * 0.5);
}

bool IsBullEngulfing(int shift = 1)
{
   double o1 = iOpen(_Symbol,  PERIOD_M5, shift);
   double c1 = iClose(_Symbol, PERIOD_M5, shift);
   double o2 = iOpen(_Symbol,  PERIOD_M5, shift + 1);
   double c2 = iClose(_Symbol, PERIOD_M5, shift + 1);
   return (c1 > o1 && c2 < o2 && c1 > o2 && o1 < c2);
}

bool IsBearEngulfing(int shift = 1)
{
   double o1 = iOpen(_Symbol,  PERIOD_M5, shift);
   double c1 = iClose(_Symbol, PERIOD_M5, shift);
   double o2 = iOpen(_Symbol,  PERIOD_M5, shift + 1);
   double c2 = iClose(_Symbol, PERIOD_M5, shift + 1);
   return (c1 < o1 && c2 > o2 && c1 < o2 && o1 > c2);
}

bool PAConfirmLong()  { if(!UsePAFilter) return true; return (IsPinBarBull()  || IsBullEngulfing()); }
bool PAConfirmShort() { if(!UsePAFilter) return true; return (IsPinBarBear() || IsBearEngulfing()); }

//============================================================
//  AUTO TRENDLINE — connect last 2 swing lows / highs
//============================================================

void UpdateTrendlines()
{
   double h[], l[];
   ArraySetAsSeries(h, true); ArraySetAsSeries(l, true);
   int copied = CopyHigh(_Symbol, PERIOD_M5, 0, TL_SwingLookback + 5, h);
   if(copied < TL_SwingLookback) return;
   CopyLow(_Symbol, PERIOD_M5, 0, TL_SwingLookback + 5, l);

   // Bull trendline: last 2 swing lows
   double sl1 = 0, sl2 = 0; int sl1b = -1, sl2b = -1;
   for(int i = 2; i < TL_SwingLookback; i++)
   {
      if(l[i] < l[i+1] && l[i] < l[i-1] && l[i] < l[i+2] && l[i] < l[i-2])
      {
         if(sl1b < 0) { sl1 = l[i]; sl1b = i; }
         else if(sl2b < 0 && i - sl1b >= 3) { sl2 = l[i]; sl2b = i; break; }
      }
   }
   if(sl1b > 0 && sl2b > 0 && sl2 > sl1) // ascending lows = bull TL
   {
      tlBullStart = sl2; tlBullStartT = iTime(_Symbol, PERIOD_M5, sl2b);
      tlBullEnd   = sl1; tlBullEndT   = iTime(_Symbol, PERIOD_M5, sl1b);
   }
   else { tlBullStart = 0; tlBullEnd = 0; }

   // Bear trendline: last 2 swing highs
   double sh1 = 0, sh2 = 0; int sh1b = -1, sh2b = -1;
   for(int i = 2; i < TL_SwingLookback; i++)
   {
      if(h[i] > h[i+1] && h[i] > h[i-1] && h[i] > h[i+2] && h[i] > h[i-2])
      {
         if(sh1b < 0) { sh1 = h[i]; sh1b = i; }
         else if(sh2b < 0 && i - sh1b >= 3) { sh2 = h[i]; sh2b = i; break; }
      }
   }
   if(sh1b > 0 && sh2b > 0 && sh2 < sh1) // descending highs = bear TL
   {
      tlBearStart = sh2; tlBearStartT = iTime(_Symbol, PERIOD_M5, sh2b);
      tlBearEnd   = sh1; tlBearEndT   = iTime(_Symbol, PERIOD_M5, sh1b);
   }
   else { tlBearStart = 0; tlBearEnd = 0; }

   if(ShowTrendlines) DrawTrendlines();
}

double TrendlineValueAt(double startPr, datetime startT, double endPr, datetime endT, datetime atT)
{
   if(startT == endT) return endPr;
   double slope = (endPr - startPr) / ((double)(endT - startT));
   return startPr + slope * (double)(atT - startT);
}

void DrawTrendlines()
{
   string nbull = PRE + "TL_BULL";
   string nbear = PRE + "TL_BEAR";
   datetime extT = iTime(_Symbol, PERIOD_M5, 0) + PeriodSeconds(PERIOD_M5) * TL_ExtendBars;

   if(tlBullStart > 0 && tlBullEnd > 0)
   {
      // Project TL value at extended time
      double slope   = (tlBullEnd - tlBullStart) / ((double)(tlBullEndT - tlBullStartT));
      double extPr   = tlBullStart + slope * (double)(extT - tlBullStartT);
      if(ObjectFind(0, nbull) < 0) ObjectCreate(0, nbull, OBJ_TREND, 0, tlBullStartT, tlBullStart, extT, extPr);
      ObjectSetInteger(0, nbull, OBJPROP_TIME,  0, tlBullStartT);
      ObjectSetDouble (0, nbull, OBJPROP_PRICE, 0, tlBullStart);
      ObjectSetInteger(0, nbull, OBJPROP_TIME,  1, extT);
      ObjectSetDouble (0, nbull, OBJPROP_PRICE, 1, extPr);
      ObjectSetInteger(0, nbull, OBJPROP_COLOR, clrLime);
      ObjectSetInteger(0, nbull, OBJPROP_WIDTH, 2);
      ObjectSetInteger(0, nbull, OBJPROP_STYLE, STYLE_SOLID);
      ObjectSetInteger(0, nbull, OBJPROP_RAY_LEFT,  false);
      ObjectSetInteger(0, nbull, OBJPROP_RAY_RIGHT, false);
      ObjectSetInteger(0, nbull, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, nbull, OBJPROP_BACK, false);
   }
   else ObjectDelete(0, nbull);

   if(tlBearStart > 0 && tlBearEnd > 0)
   {
      double slope   = (tlBearEnd - tlBearStart) / ((double)(tlBearEndT - tlBearStartT));
      double extPr   = tlBearStart + slope * (double)(extT - tlBearStartT);
      if(ObjectFind(0, nbear) < 0) ObjectCreate(0, nbear, OBJ_TREND, 0, tlBearStartT, tlBearStart, extT, extPr);
      ObjectSetInteger(0, nbear, OBJPROP_TIME,  0, tlBearStartT);
      ObjectSetDouble (0, nbear, OBJPROP_PRICE, 0, tlBearStart);
      ObjectSetInteger(0, nbear, OBJPROP_TIME,  1, extT);
      ObjectSetDouble (0, nbear, OBJPROP_PRICE, 1, extPr);
      ObjectSetInteger(0, nbear, OBJPROP_COLOR, clrTomato);
      ObjectSetInteger(0, nbear, OBJPROP_WIDTH, 2);
      ObjectSetInteger(0, nbear, OBJPROP_STYLE, STYLE_SOLID);
      ObjectSetInteger(0, nbear, OBJPROP_RAY_LEFT,  false);
      ObjectSetInteger(0, nbear, OBJPROP_RAY_RIGHT, false);
      ObjectSetInteger(0, nbear, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, nbear, OBJPROP_BACK, false);
   }
   else ObjectDelete(0, nbear);
}

//============================================================
//  AUTO SUPPLY & DEMAND ZONES
//  Demand zone : last bearish/doji base candle before strong bullish impulse
//  Supply zone : last bullish/doji base candle before strong bearish impulse
//============================================================

void UpdateSnDZones()
{
   double o[], h[], l[], c[];
   ArraySetAsSeries(o, true); ArraySetAsSeries(h, true);
   ArraySetAsSeries(l, true); ArraySetAsSeries(c, true);
   int n = MathMin(SnD_Lookback, 200);
   if(CopyOpen (_Symbol, PERIOD_M5, 0, n, o) < n) return;
   if(CopyHigh (_Symbol, PERIOD_M5, 0, n, h) < n) return;
   if(CopyLow  (_Symbol, PERIOD_M5, 0, n, l) < n) return;
   if(CopyClose(_Symbol, PERIOD_M5, 0, n, c) < n) return;

   double impulse = PipsToPrice(SnD_Impulse_Pips);

   // Demand: scan recent → find strong bullish candle, take base candle (i+1) as zone
   for(int i = 1; i < n - 2; i++)
   {
      double range = c[i] - o[i];
      if(range >= impulse) // strong bull impulse at i
      {
         // Base candle = i+1 (the one that started the move)
         double bo = o[i+1], bc = c[i+1], bh = h[i+1], bl = l[i+1];
         double bodyB = MathAbs(bc - bo);
         if(bc <= bo + impulse * 0.3) // base is small/bear/doji
         {
            demandZoneTop  = MathMax(bo, bc);
            demandZoneBot  = bl;
            demandZoneTime = iTime(_Symbol, PERIOD_M5, i+1);
            break;
         }
      }
   }

   // Supply: scan recent → find strong bearish candle
   for(int i = 1; i < n - 2; i++)
   {
      double range = o[i] - c[i];
      if(range >= impulse)
      {
         double bo = o[i+1], bc = c[i+1], bh = h[i+1], bl = l[i+1];
         if(bc >= bo - impulse * 0.3)
         {
            supplyZoneTop  = bh;
            supplyZoneBot  = MathMin(bo, bc);
            supplyZoneTime = iTime(_Symbol, PERIOD_M5, i+1);
            break;
         }
      }
   }

   if(ShowSnDZones) DrawSnDZones();
}

void DrawSnDZones()
{
   string nd = PRE + "SND_DEM";
   string ns = PRE + "SND_SUP";
   datetime tEnd = TimeCurrent() + PeriodSeconds(PERIOD_M5) * 30;

   if(demandZoneTop > 0 && demandZoneBot > 0)
   {
      if(ObjectFind(0, nd) < 0) ObjectCreate(0, nd, OBJ_RECTANGLE, 0, demandZoneTime, demandZoneTop, tEnd, demandZoneBot);
      ObjectSetInteger(0, nd, OBJPROP_TIME,  0, demandZoneTime);
      ObjectSetDouble (0, nd, OBJPROP_PRICE, 0, demandZoneTop);
      ObjectSetInteger(0, nd, OBJPROP_TIME,  1, tEnd);
      ObjectSetDouble (0, nd, OBJPROP_PRICE, 1, demandZoneBot);
      ObjectSetInteger(0, nd, OBJPROP_COLOR, clrSeaGreen);
      ObjectSetInteger(0, nd, OBJPROP_FILL,  true);
      ObjectSetInteger(0, nd, OBJPROP_BACK,  true);
      ObjectSetInteger(0, nd, OBJPROP_SELECTABLE, false);
   }
   if(supplyZoneTop > 0 && supplyZoneBot > 0)
   {
      if(ObjectFind(0, ns) < 0) ObjectCreate(0, ns, OBJ_RECTANGLE, 0, supplyZoneTime, supplyZoneTop, tEnd, supplyZoneBot);
      ObjectSetInteger(0, ns, OBJPROP_TIME,  0, supplyZoneTime);
      ObjectSetDouble (0, ns, OBJPROP_PRICE, 0, supplyZoneTop);
      ObjectSetInteger(0, ns, OBJPROP_TIME,  1, tEnd);
      ObjectSetDouble (0, ns, OBJPROP_PRICE, 1, supplyZoneBot);
      ObjectSetInteger(0, ns, OBJPROP_COLOR, clrFireBrick);
      ObjectSetInteger(0, ns, OBJPROP_FILL,  true);
      ObjectSetInteger(0, ns, OBJPROP_BACK,  true);
      ObjectSetInteger(0, ns, OBJPROP_SELECTABLE, false);
   }
}

//============================================================
//  EXTERNAL INDICATOR HELPERS (iCustom)
//  Returns: +1 = bullish signal, -1 = bearish, 0 = neutral/none
//============================================================

int ReadBuffer01Signal(int handle, int bufBull, int bufBear)
{
   if(handle == INVALID_HANDLE) return 0;
   double bull[], bear[];
   ArraySetAsSeries(bull, true); ArraySetAsSeries(bear, true);
   bool okB = (CopyBuffer(handle, bufBull, 0, 1, bull) == 1);
   bool okS = (CopyBuffer(handle, bufBear, 0, 1, bear) == 1);

   bool hasBull = okB && bull[0] != 0.0 && bull[0] != EMPTY_VALUE;
   bool hasBear = okS && bear[0] != 0.0 && bear[0] != EMPTY_VALUE;

   if(hasBull && !hasBear) return +1;
   if(hasBear && !hasBull) return -1;
   if(hasBull && hasBear)
   {
      // Both active — tie-break by comparing values (arrow markers often
      // place signal on the candle opposite to direction)
      return (bull[0] > bear[0]) ? +1 : -1;
   }
   return 0;
}

int ATLSignal()  { return UseAdaptiveTL ? ReadBuffer01Signal(handleATL, ATL_BufBull, ATL_BufBear) : 0; }
int SMCSignal()  { return UseSMC        ? ReadBuffer01Signal(handleSMC, SMC_BufBull, SMC_BufBear) : 0; }

//============================================================
//  CONFLUENCE SCORING — 11 LOGICS
//  1-9: as before  10: Adaptive Trend Lines  11: SMC Analytics
//============================================================

int ConfluenceScore(bool isLong, double ef, double em, double es,
                    double rsi, double stochK, double stochD,
                    double bbUpper, double bbLower, double bbMid,
                    double macdMain, double macdSig,
                    double bid, double ask)
{
   int    score = 0;
   double buf   = PipsToPrice(StructureBuffer_Pips);
   double bbBuf = PipsToPrice(BB_Buffer_Pips);
   double tlBuf = PipsToPrice(TL_Buffer_Pips);
   double sndBuf= PipsToPrice(SnD_Buffer_Pips);

   if(isLong)
   {
      // 1. EMA
      if(ef > em && em > es) score++;
      // 2. S/R near support
      if(lastSwingLow > 0 && bid <= lastSwingLow + buf*4 && bid >= lastSwingLow - buf) score++;
      // 3. Price Action bullish
      if(PAConfirmLong()) score++;
      // 4. RSI bullish zone
      if(rsi > 35 && rsi < RSI_OB) score++;
      // 5. Stochastic — K above D & not overbought, OR K rising from OS
      if((stochK > stochD && stochK < Stoch_OB) || stochK < Stoch_OS) score++;
      // 6. Bollinger — price near lower band or below mid
      if(bbLower > 0 && bid <= bbLower + bbBuf) score++;
      else if(bbMid > 0 && bid < bbMid && bbLower > 0 && bid <= bbMid - bbBuf) score++;
      // 7. MACD — main above signal OR histogram turning up
      if(macdMain > macdSig) score++;
      // 8. Trendline — price near or above bull trendline
      if(tlBullStart > 0 && tlBullEnd > 0)
      {
         double tlNow = TrendlineValueAt(tlBullStart, tlBullStartT, tlBullEnd, tlBullEndT, TimeCurrent());
         if(bid >= tlNow - tlBuf && bid <= tlNow + tlBuf*3) score++;
         else if(bid > tlNow) score++; // respecting trendline
      }
      // 9. Supply/Demand — price inside or near demand zone
      if(demandZoneTop > 0 && demandZoneBot > 0 &&
         bid >= demandZoneBot - sndBuf && bid <= demandZoneTop + sndBuf) score++;
   }
   else
   {
      if(ef < em && em < es) score++;
      if(lastSwingHigh > 0 && ask >= lastSwingHigh - buf*4 && ask <= lastSwingHigh + buf) score++;
      if(PAConfirmShort()) score++;
      if(rsi < 65 && rsi > RSI_OS) score++;
      if((stochK < stochD && stochK > Stoch_OS) || stochK > Stoch_OB) score++;
      if(bbUpper > 0 && ask >= bbUpper - bbBuf) score++;
      else if(bbMid > 0 && ask > bbMid && bbUpper > 0 && ask >= bbMid + bbBuf) score++;
      if(macdMain < macdSig) score++;
      if(tlBearStart > 0 && tlBearEnd > 0)
      {
         double tlNow = TrendlineValueAt(tlBearStart, tlBearStartT, tlBearEnd, tlBearEndT, TimeCurrent());
         if(ask <= tlNow + tlBuf && ask >= tlNow - tlBuf*3) score++;
         else if(ask < tlNow) score++;
      }
      if(supplyZoneTop > 0 && supplyZoneBot > 0 &&
         ask >= supplyZoneBot - sndBuf && ask <= supplyZoneTop + sndBuf) score++;
   }

   // 10. Adaptive Trend Lines (embedded indicator)
   int atl = ATLSignal();
   if(isLong  && atl == +1) score++;
   if(!isLong && atl == -1) score++;

   // 11. SMC Analytics (embedded indicator)
   int smc = SMCSignal();
   if(isLong  && smc == +1) score++;
   if(!isLong && smc == -1) score++;

   return score;
}

//============================================================
//  CHART STYLE
//============================================================

void ApplyChartStyle()
{
   if(HideGridLines) ChartSetInteger(0, CHART_SHOW_GRID, false);
   // v6.0: Hide MT5 default "Expert Name" label at top-right
   ChartSetInteger(0, CHART_SHOW_OHLC, true);
   ChartSetInteger(0, CHART_SHOW_ONE_CLICK, false);
   if(CustomCandleColor)
   {
      ChartSetInteger(0, CHART_COLOR_CHART_UP,    BullCandleColor);
      ChartSetInteger(0, CHART_COLOR_CHART_DOWN,  BearCandleColor);
      ChartSetInteger(0, CHART_COLOR_CANDLE_BULL, BullCandleColor);
      ChartSetInteger(0, CHART_COLOR_CANDLE_BEAR, BearCandleColor);
      ChartSetInteger(0, CHART_COLOR_CHART_LINE,  clrGray);
   }
   ChartRedraw();
}

//============================================================
//  HIDE EMBEDDED INDICATOR LABELS (top-right noise from ATL)
//  Adaptive Trend Lines draws its own OBJ_LABEL info panel —
//  we delete any non-EA label at CORNER_RIGHT_UPPER to clean up.
//============================================================

void CleanupExternalLabels()
{
   int total = ObjectsTotal(0, 0, OBJ_LABEL);
   for(int i = total - 1; i >= 0; i--)
   {
      string nm = ObjectName(0, i, 0, OBJ_LABEL);
      if(nm == "") continue;
      // Skip our own dashboard labels
      if(StringFind(nm, PRE) == 0) continue;
      long corner = ObjectGetInteger(0, nm, OBJPROP_CORNER);
      // Delete anything docked to the right side (ATL labels live there)
      if(corner == CORNER_RIGHT_UPPER || corner == CORNER_RIGHT_LOWER)
      {
         ObjectDelete(0, nm);
         continue;
      }
      // Also purge labels matching known ATL keywords
      string txt = ObjectGetString(0, nm, OBJPROP_TEXT);
      if(StringFind(txt, "Trendline ") >= 0 ||
         StringFind(txt, "lr angle")   >= 0 ||
         StringFind(txt, "lr accel")   >= 0 ||
         StringFind(txt, "lr stddev")  >= 0 ||
         StringFind(txt, "TLH")        == 0 ||
         StringFind(txt, "TLL")        == 0)
      {
         ObjectDelete(0, nm);
      }
   }
}

//============================================================
//  LABEL HELPER
//============================================================

void Lbl(string name, string text, int x, int y, int sz, color clr, ENUM_BASE_CORNER corner)
{
   if(ObjectFind(0, name) < 0) ObjectCreate(0, name, OBJ_LABEL, 0, 0, 0);
   ObjectSetString(0,  name, OBJPROP_TEXT,       text);
   ObjectSetInteger(0, name, OBJPROP_XDISTANCE,  x);
   ObjectSetInteger(0, name, OBJPROP_YDISTANCE,  y);
   ObjectSetInteger(0, name, OBJPROP_COLOR,      clr);
   ObjectSetInteger(0, name, OBJPROP_FONTSIZE,   sz);
   ObjectSetString(0,  name, OBJPROP_FONT,       "Consolas");
   ObjectSetInteger(0, name, OBJPROP_CORNER,     corner);
   ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
   ObjectSetInteger(0, name, OBJPROP_HIDDEN,     true);
}

//============================================================
//  LABEL HELPER with configurable font
//============================================================

void LblF(string name, string text, int x, int y, int sz, color clr, ENUM_BASE_CORNER corner)
{
   if(ObjectFind(0, name) < 0) ObjectCreate(0, name, OBJ_LABEL, 0, 0, 0);
   ObjectSetString(0,  name, OBJPROP_TEXT,       text);
   ObjectSetInteger(0, name, OBJPROP_XDISTANCE,  x);
   ObjectSetInteger(0, name, OBJPROP_YDISTANCE,  y);
   ObjectSetInteger(0, name, OBJPROP_COLOR,      clr);
   ObjectSetInteger(0, name, OBJPROP_FONTSIZE,   sz);
   ObjectSetString(0,  name, OBJPROP_FONT,       DashFont);
   ObjectSetInteger(0, name, OBJPROP_CORNER,     corner);
   ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
   ObjectSetInteger(0, name, OBJPROP_HIDDEN,     true);
}

void DrawDashPanel(int x, int y, int w, int h, ENUM_BASE_CORNER corner)
{
   if(!ShowDashboardPanel) return;
   string nm = PRE + "PANEL";
   if(ObjectFind(0, nm) < 0) ObjectCreate(0, nm, OBJ_RECTANGLE_LABEL, 0, 0, 0);
   ObjectSetInteger(0, nm, OBJPROP_XDISTANCE,  x);
   ObjectSetInteger(0, nm, OBJPROP_YDISTANCE,  y);
   ObjectSetInteger(0, nm, OBJPROP_XSIZE,      w);
   ObjectSetInteger(0, nm, OBJPROP_YSIZE,      h);
   ObjectSetInteger(0, nm, OBJPROP_CORNER,     corner);
   ObjectSetInteger(0, nm, OBJPROP_BGCOLOR,    DashBgColor);
   ObjectSetInteger(0, nm, OBJPROP_BORDER_COLOR, DashBorderColor);
   ObjectSetInteger(0, nm, OBJPROP_BORDER_TYPE, BORDER_FLAT);
   ObjectSetInteger(0, nm, OBJPROP_WIDTH,      2);
   ObjectSetInteger(0, nm, OBJPROP_BACK,       false);
   ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, false);
   ObjectSetInteger(0, nm, OBJPROP_HIDDEN,     true);
}

//============================================================
//  DASHBOARD — TOP LEFT
//============================================================

void DrawTopLeft()
{
   if(!ShowDashboard) return;

   double bal     = AccountInfoDouble(ACCOUNT_BALANCE);
   double equ     = AccountInfoDouble(ACCOUNT_EQUITY);
   double mar     = AccountInfoDouble(ACCOUNT_MARGIN);
   double freeMar = AccountInfoDouble(ACCOUNT_MARGIN_FREE);
   double marLvl  = (mar > 0) ? equ / mar * 100.0 : 0;
   double dd      = (dailyStartBalance > 0) ? (dailyStartBalance - equ) / dailyStartBalance * 100.0 : 0;
   double dailyPL = equ - dailyStartBalance;
   double totalPL = equ - bal;
   double curLot  = EquityLot();

   double openLots = 0;
   for(int i = PositionsTotal()-1; i >= 0; i--)
      if(posInfo.SelectByIndex(i) && posInfo.Symbol() == _Symbol) openLots += posInfo.Volume();

   string cur  = AccountInfoString(ACCOUNT_CURRENCY);
   color  vc   = clrWhite;
   color  hc   = clrGold;
   color  gc   = clrSilver;
   color  plC  = (totalPL  >= 0) ? clrLimeGreen : clrTomato;
   color  dplC = (dailyPL  >= 0) ? clrLimeGreen : clrTomato;
   color  ddC  = (dd <= 2) ? clrLimeGreen : (dd <= 4) ? clrOrange : clrTomato;
   string ses  = IsSessionActive() ? "ACTIVE" : "CLOSED";
   color  sesC = IsSessionActive() ? clrLimeGreen : clrTomato;
   string str  = bullishStructure ? "BULLISH" : bearishStructure ? "BEARISH" : "NEUTRAL";
   color  strC = bullishStructure ? clrLimeGreen : bearishStructure ? clrTomato : clrGray;

   int    confShow = lastConfShown;
   string confDir  = lastConfIsLong ? "LONG" : "SHORT";
   bool   canEntry = (confShow >= MinConfluence);
   color  confC    = canEntry ? clrLimeGreen : clrTomato;
   string confTxt  = StringFormat("Confluence   %s %d/11 %s", confDir, confShow,
                                   canEntry ? "[ENTRY OK]" : "[NO ENTRY]");

   int fs     = DashFontSize;   // v6.1: uniform size
   int fsBig  = DashFontSize;
   int fsSm   = DashFontSize;
   int step   = fs + 6;
   int x1     = 15;
   int y      = 15;
   int panelW = 330;

   // Draw outline panel first (behind) — estimate height dynamically
   DrawDashPanel(10, 10, panelW, 490, CORNER_LEFT_UPPER);

   LblF(PRE+"H0",  "GOLDEN ANTELIER V2  v6.0  |  XAUUSD M5",    x1,y,fsBig,hc,CORNER_LEFT_UPPER); y+=step+2;

   LblF(PRE+"H1",  "── ACCOUNT INFO ───────────────",            x1,y,fsSm,gc,CORNER_LEFT_UPPER); y+=step;
   LblF(PRE+"S1",  StringFormat("%-12s %s","Balance",     cur+" "+DoubleToString(bal,2)),     x1,y,fs,vc,CORNER_LEFT_UPPER); y+=step;
   LblF(PRE+"S2",  StringFormat("%-12s %s","Equity",      cur+" "+DoubleToString(equ,2)),     x1,y,fs,vc,CORNER_LEFT_UPPER); y+=step;
   LblF(PRE+"S3",  StringFormat("%-12s %s","Margin",      cur+" "+DoubleToString(mar,2)),     x1,y,fs,vc,CORNER_LEFT_UPPER); y+=step;
   LblF(PRE+"S4",  StringFormat("%-12s %s","Free Mar",    cur+" "+DoubleToString(freeMar,2)), x1,y,fs,vc,CORNER_LEFT_UPPER); y+=step;
   LblF(PRE+"S5",  StringFormat("%-12s %.1f%%","Margin Lvl",marLvl),                          x1,y,fs,vc,CORNER_LEFT_UPPER); y+=step;
   LblF(PRE+"DD",  StringFormat("%-12s %.2f%%","Drawdown",  dd),                              x1,y,fs,ddC,CORNER_LEFT_UPPER); y+=step;
   LblF(PRE+"TPL", StringFormat("%-12s %s%s %s","Total P/L",(totalPL>=0?"+":""),DoubleToString(totalPL,2),cur), x1,y,fs,plC, CORNER_LEFT_UPPER); y+=step;
   LblF(PRE+"DPL", StringFormat("%-12s %s%s %s","Daily P/L",(dailyPL>=0?"+":""),DoubleToString(dailyPL,2),cur), x1,y,fs,dplC,CORNER_LEFT_UPPER); y+=step;

   LblF(PRE+"G1",  "── LOT SIZING ────────────────",             x1,y,fsSm,gc,CORNER_LEFT_UPPER); y+=step;
   LblF(PRE+"CL",  StringFormat("%-12s %.2f lot","Next Lot",curLot),                 x1,y,fs,clrYellow,CORNER_LEFT_UPPER); y+=step;
   LblF(PRE+"OL",  StringFormat("%-12s %.2f","Open Lots",  openLots),                x1,y,fs,clrAqua,  CORNER_LEFT_UPPER); y+=step;
   LblF(PRE+"DL",  StringFormat("%-12s %.2f","Today Lots", dailyLots),               x1,y,fs,clrAqua,  CORNER_LEFT_UPPER); y+=step;
   LblF(PRE+"ML",  StringFormat("%-12s %.2f","Month Lots", monthlyLots),             x1,y,fs,clrAqua,  CORNER_LEFT_UPPER); y+=step;

   LblF(PRE+"G2",  "── EA STATUS ─────────────────",             x1,y,fsSm,gc,CORNER_LEFT_UPPER); y+=step;
   LblF(PRE+"SS",  StringFormat("%-12s %s","Session",   ses),                        x1,y,fs,sesC,CORNER_LEFT_UPPER); y+=step;
   LblF(PRE+"ST",  StringFormat("%-12s %s","Structure", str),                        x1,y,fs,strC,CORNER_LEFT_UPPER); y+=step;
   LblF(PRE+"WV",  StringFormat("%-12s W%d","Wave",waveCount),                       x1,y,fs,clrGold,CORNER_LEFT_UPPER); y+=step;
   LblF(PRE+"CF",  confTxt,                                                          x1,y,fsBig,confC, CORNER_LEFT_UPPER); y+=step;
   LblF(PRE+"CFM", StringFormat("%-12s %d/11 needed","Min Conf",MinConfluence),      x1,y,fs,clrSilver,CORNER_LEFT_UPPER); y+=step;
   LblF(PRE+"TR",  StringFormat("%-12s %d / %d","Trades",CountOpenTrades(),MaxOpenTrades), x1,y,fs,vc,CORNER_LEFT_UPPER); y+=step;

   // Setup type
   color setC = clrWhite;
   if(lastSetupType == "SCALPING") setC = clrDeepSkyBlue;
   else if(lastSetupType == "INTRADAY") setC = clrGold;
   else if(lastSetupType == "SWING")    setC = clrMagenta;
   LblF(PRE+"SETUP", StringFormat("%-12s %s","Setup Type", lastSetupType),           x1,y,fsBig,setC, CORNER_LEFT_UPPER); y+=step;
   LblF(PRE+"SETINF", lastSetupInfo,                                                 x1,y,fsSm,clrSilver,CORNER_LEFT_UPPER); y+=step;

   // Logic breakdown — now 11 logics (ATL = Adaptive Trend Lines, SMC = SMC Analytics)
   LblF(PRE+"G3",  "── 11-LOGIC BREAKDOWN ─────────", x1,y,fsSm,gc,CORNER_LEFT_UPPER); y+=step;
   string logicsTxt1 = "EMA SR PA RSI Stoch BB MACD";
   string logicsTxt2 = StringFormat("TL SnD ATL SMC   Dir:%s", confDir);
   LblF(PRE+"LX1", logicsTxt1, x1, y, fsSm, clrSilver, CORNER_LEFT_UPPER); y+=step;
   LblF(PRE+"LX2", logicsTxt2, x1, y, fsSm, clrSilver, CORNER_LEFT_UPPER); y+=step;

   // Embedded indicator status
   string atlTxt = (handleATL == INVALID_HANDLE) ? "ATL: OFFLINE" : (ATLSignal()==+1?"ATL: BULL":(ATLSignal()==-1?"ATL: BEAR":"ATL: ---"));
   string smcTxt = (handleSMC == INVALID_HANDLE) ? "SMC: OFFLINE" : (SMCSignal()==+1?"SMC: BULL":(SMCSignal()==-1?"SMC: BEAR":"SMC: ---"));
   color atlC    = (handleATL == INVALID_HANDLE) ? clrGray : (ATLSignal()==+1?clrLimeGreen:(ATLSignal()==-1?clrTomato:clrSilver));
   color smcC    = (handleSMC == INVALID_HANDLE) ? clrGray : (SMCSignal()==+1?clrLimeGreen:(SMCSignal()==-1?clrTomato:clrSilver));
   LblF(PRE+"EXT", StringFormat("%s  |  %s", atlTxt, smcTxt), x1, y, fs, (atlC == smcC) ? atlC : clrYellow, CORNER_LEFT_UPPER); y+=step;
   LblF(PRE+"TS",  "Updated: " + TimeToString(TimeCurrent(),TIME_MINUTES), x1,y,fsSm,C'120,120,120',CORNER_LEFT_UPPER);

   ChartRedraw();
}

//============================================================
//  DASHBOARD — BOTTOM LEFT  (Candle BULL/BEAR section REMOVED)
//============================================================

void DrawBottomLeft()
{
   int fs = DashFontSize; // v6.1: uniform 9pt
   if(ShowCandleTimer)
   {
      datetime nextBar  = iTime(_Symbol,PERIOD_M5,0) + PeriodSeconds(PERIOD_M5);
      int      secsLeft = (int)(nextBar - TimeCurrent());
      if(secsLeft < 0) secsLeft = 0;
      int m = secsLeft / 60, s = secsLeft % 60;
      LblF(PRE+"BL0", "── CANDLE TIMER ──────────", 10, 60, fs, clrSilver,  CORNER_LEFT_LOWER);
      LblF(PRE+"BL1", StringFormat("Next Candle  %02d:%02d", m, s), 10, 46, fs, clrYellow, CORNER_LEFT_LOWER);
   }
   if(ShowNewsPanel)
   {
      LblF(PRE+"NW0", "── USD HIGH IMPACT NEWS ──", 10, 30, fs, clrSilver, CORNER_LEFT_LOWER);
      datetime now = TimeCurrent(); int shown = 0;
      for(int i = 0; i < newsCnt && shown < 2; i++)
      {
         if(newsArr[i].eventTime < now) continue;
         int    diff = (int)((newsArr[i].eventTime - now) / 60);
         string ln; color nc;
         if(diff < 60) { ln = StringFormat("! %-14s in %dm", newsArr[i].title, diff); nc = (diff <= NewsBufferMins) ? clrTomato : clrOrange; }
         else          { ln = StringFormat("  %-14s %s", newsArr[i].title, TimeToString(newsArr[i].eventTime, TIME_DATE|TIME_MINUTES)); nc = clrSilver; }
         LblF(PRE+"NW"+IntegerToString(shown+1), ln, 10, 16-(shown*14), fs, nc, CORNER_LEFT_LOWER);
         shown++;
      }
      if(shown == 0) LblF(PRE+"NW1", "  No high impact news (4h)", 10, 16, fs, clrLimeGreen, CORNER_LEFT_LOWER);
   }
   ChartRedraw();
}

//============================================================
//  P/L LABELS
//============================================================

void DrawPLLabels()
{
   if(!ShowPLOnChart) return;
   // Clean all position-related objects each pass (we redraw fresh)
   for(int k = ObjectsTotal(0)-1; k >= 0; k--)
   { string nm = ObjectName(0,k);
     if(StringFind(nm, PRE+"PL_")    >= 0 || StringFind(nm, PRE+"LN_")   >= 0 ||
        StringFind(nm, PRE+"SL_")    >= 0 || StringFind(nm, PRE+"SLT_")  >= 0 ||
        StringFind(nm, PRE+"ENT_")   >= 0 || StringFind(nm, PRE+"PLTAG_")>= 0)
        ObjectDelete(0, nm); }

   for(int i = PositionsTotal()-1; i >= 0; i--)
   {
      if(!posInfo.SelectByIndex(i)) continue;
      if(posInfo.Magic() != MagicNumber || posInfo.Symbol() != _Symbol) continue;
      ulong  tkt   = posInfo.Ticket();
      double op    = posInfo.PriceOpen();
      double slpr  = posInfo.StopLoss();
      double pl    = posInfo.Profit() + posInfo.Swap() + posInfo.Commission();
      double lots  = posInfo.Volume();
      bool   isBuy = (posInfo.PositionType() == POSITION_TYPE_BUY);
      color  plC   = (pl >= 0) ? clrLimeGreen : clrTomato;
      color  entC  = isBuy ? clrDodgerBlue : clrOrange;
      string cur   = AccountInfoString(ACCOUNT_CURRENCY);

      // Derive setup type from current trade
      string cmt    = posInfo.Comment();
      double tpPr   = posInfo.TakeProfit();
      double tpPips = (tpPr > 0) ? MathAbs(tpPr - op) / PipSize() : 0;
      string stype  = ClassifySetup(cmt, tpPips);

      // ---------- ENTRY LINE (horizontal, thicker, visible) ----------
      string lnName = PRE+"LN_"+IntegerToString((int)tkt);
      if(ObjectFind(0,lnName) < 0) ObjectCreate(0, lnName, OBJ_HLINE, 0, 0, op);
      ObjectSetDouble(0,  lnName, OBJPROP_PRICE,      op);
      ObjectSetInteger(0, lnName, OBJPROP_COLOR,      entC);
      ObjectSetInteger(0, lnName, OBJPROP_STYLE,      STYLE_SOLID);
      ObjectSetInteger(0, lnName, OBJPROP_WIDTH,      2);
      ObjectSetInteger(0, lnName, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, lnName, OBJPROP_HIDDEN,     true);
      ObjectSetInteger(0, lnName, OBJPROP_BACK,       false);

      // ---------- ENTRY INFO label (near candle, left side) ----------
      string   entName   = PRE+"ENT_"+IntegerToString((int)tkt);
      datetime leftTime  = iTime(_Symbol, PERIOD_M5, 0) + PeriodSeconds(PERIOD_M5) * 3;
      string   infoTxt   = StringFormat("%s %.2f  %s  TP %d pip",
                                         isBuy?"BUY":"SELL", lots, stype, (int)tpPips);
      if(ObjectFind(0,entName) < 0) ObjectCreate(0, entName, OBJ_TEXT, 0, leftTime, op);
      ObjectSetInteger(0, entName, OBJPROP_TIME,      leftTime);
      ObjectSetDouble(0,  entName, OBJPROP_PRICE,     op);
      ObjectSetString(0,  entName, OBJPROP_TEXT,      infoTxt);
      ObjectSetInteger(0, entName, OBJPROP_COLOR,     entC);
      ObjectSetInteger(0, entName, OBJPROP_FONTSIZE,  DashFontSize);
      ObjectSetString(0,  entName, OBJPROP_FONT,      DashFont);
      ObjectSetInteger(0, entName, OBJPROP_ANCHOR,    ANCHOR_LEFT);
      ObjectSetInteger(0, entName, OBJPROP_SELECTABLE,false);
      ObjectSetInteger(0, entName, OBJPROP_HIDDEN,    true);

      // ---------- LIVE P/L label at FAR RIGHT of entry line ----------
      // Place at current bar + 30 bars so it appears at chart right edge.
      string   plTag    = PRE+"PLTAG_"+IntegerToString((int)tkt);
      datetime rightTime= iTime(_Symbol, PERIOD_M5, 0) + PeriodSeconds(PERIOD_M5) * 30;
      string   plTxt    = StringFormat(" P/L: %s%.2f %s ",
                                        (pl>=0?"+":""), pl, cur);
      if(ObjectFind(0,plTag) < 0) ObjectCreate(0, plTag, OBJ_TEXT, 0, rightTime, op);
      ObjectSetInteger(0, plTag, OBJPROP_TIME,      rightTime);
      ObjectSetDouble(0,  plTag, OBJPROP_PRICE,     op);
      ObjectSetString(0,  plTag, OBJPROP_TEXT,      plTxt);
      ObjectSetInteger(0, plTag, OBJPROP_COLOR,     plC);
      ObjectSetInteger(0, plTag, OBJPROP_FONTSIZE,  DashFontSize + 1);
      ObjectSetString(0,  plTag, OBJPROP_FONT,      DashFont);
      ObjectSetInteger(0, plTag, OBJPROP_ANCHOR,    ANCHOR_RIGHT);
      ObjectSetInteger(0, plTag, OBJPROP_SELECTABLE,false);
      ObjectSetInteger(0, plTag, OBJPROP_HIDDEN,    true);

      // ---------- SL LINE (red dashed) ----------
      if(slpr > 0)
      {
         string slName = PRE+"SL_"+IntegerToString((int)tkt);
         if(ObjectFind(0,slName) < 0) ObjectCreate(0, slName, OBJ_HLINE, 0, 0, slpr);
         ObjectSetDouble(0,  slName, OBJPROP_PRICE,      slpr);
         ObjectSetInteger(0, slName, OBJPROP_COLOR,      clrRed);
         ObjectSetInteger(0, slName, OBJPROP_STYLE,      STYLE_DASH);
         ObjectSetInteger(0, slName, OBJPROP_WIDTH,      2);
         ObjectSetInteger(0, slName, OBJPROP_SELECTABLE, false);
         ObjectSetInteger(0, slName, OBJPROP_HIDDEN,     true);

         double slPips = MathAbs(op - slpr) / PipSize();
         string slTxt  = StringFormat("SL %.2f (-%d pip)", slpr, (int)slPips);
         string sltn   = PRE+"SLT_"+IntegerToString((int)tkt);
         if(ObjectFind(0,sltn) < 0) ObjectCreate(0, sltn, OBJ_TEXT, 0, leftTime, slpr);
         ObjectSetInteger(0, sltn, OBJPROP_TIME,     leftTime);
         ObjectSetDouble(0,  sltn, OBJPROP_PRICE,    slpr);
         ObjectSetString(0,  sltn, OBJPROP_TEXT,     slTxt);
         ObjectSetInteger(0, sltn, OBJPROP_COLOR,    clrRed);
         ObjectSetInteger(0, sltn, OBJPROP_FONTSIZE, DashFontSize);
         ObjectSetString(0,  sltn, OBJPROP_FONT,     DashFont);
         ObjectSetInteger(0, sltn, OBJPROP_ANCHOR,   ANCHOR_LEFT);
         ObjectSetInteger(0, sltn, OBJPROP_SELECTABLE, false);
      }

      // Remove legacy PL_ label
      string plName = PRE+"PL_"+IntegerToString((int)tkt);
      ObjectDelete(0, plName);
   }
   ChartRedraw();
}

//============================================================
//  NEWS
//============================================================

void LoadNews()
{
   newsCnt = 0;
   AddN("NFP",           D'2026.02.06 13:30');
   AddN("FOMC Minutes",  D'2026.02.18 19:00');
   AddN("US CPI",        D'2026.02.11 13:30');
   AddN("Retail Sales",  D'2026.02.17 13:30');
   AddN("FOMC Decision", D'2026.03.18 18:00');
   AddN("PPI",           D'2026.02.12 13:30');
   AddN("Jobless Claims",D'2026.02.05 13:30');
   AddN("PCE Price Idx", D'2026.02.27 13:30');
}

void AddN(string t, datetime dt)
{
   if(newsCnt >= 20) return;
   newsArr[newsCnt].title     = t;
   newsArr[newsCnt].eventTime = dt;
   newsCnt++;
}

bool IsNearNews()
{
   if(!PauseOnHighImpact) return false;
   datetime now = TimeCurrent();
   for(int i = 0; i < newsCnt; i++)
   { int diff = (int)MathAbs((double)(newsArr[i].eventTime - now)); if(diff <= NewsBufferMins * 60) { Print("News pause: ", newsArr[i].title); return true; } }
   return false;
}

//============================================================
//  LOT TRACKING
//============================================================

void TrackLots(double lots)
{
   MqlDateTime dt, ld, lm;
   TimeToStruct(TimeCurrent(), dt); TimeToStruct(lastDayReset, ld); TimeToStruct(lastMonthReset, lm);
   if(dt.day != ld.day || dt.mon != ld.mon) { dailyLots = 0; lastDayReset = TimeCurrent(); }
   if(dt.mon != lm.mon)                     { monthlyLots = 0; lastMonthReset = TimeCurrent(); }
   dailyLots += lots; monthlyLots += lots;
}

//============================================================
//  TRAILING STOP + BE
//============================================================

void ManageTrailingStop()
{
   for(int i = PositionsTotal()-1; i >= 0; i--)
   {
      if(!posInfo.SelectByIndex(i)) continue;
      if(posInfo.Magic()  != MagicNumber) continue;
      if(posInfo.Symbol() != _Symbol)    continue;

      ulong  tkt = posInfo.Ticket();
      double sl  = posInfo.StopLoss();
      double op  = posInfo.PriceOpen();
      double tp  = posInfo.TakeProfit();
      double trl = PipsToPrice(TrailingPips);
      double stp = PipsToPrice(TrailingStep);
      double be  = PipsToPrice(BreakevenPips);

      if(posInfo.PositionType() == POSITION_TYPE_BUY)
      {
         double bid    = SymbolInfoDouble(_Symbol, SYMBOL_BID);
         double profit = bid - op;
         if(profit >= be && sl < op)
         { trade.PositionModify(tkt, NormalizeDouble(op + PipsToPrice(0.5), _Digits), tp); continue; }
         double newSL = bid - trl;
         if(newSL > sl + stp && newSL > op)
            trade.PositionModify(tkt, NormalizeDouble(newSL, _Digits), tp);
      }
      else
      {
         double ask    = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
         double profit = op - ask;
         if(profit >= be && (sl > op || sl == 0))
         { trade.PositionModify(tkt, NormalizeDouble(op - PipsToPrice(0.5), _Digits), tp); continue; }
         double newSL = ask + trl;
         if((sl == 0 || newSL < sl - stp) && newSL < op)
            trade.PositionModify(tkt, NormalizeDouble(newSL, _Digits), tp);
      }
   }
}

//============================================================
//  MARKET STRUCTURE
//============================================================

void UpdateMarketStructure()
{
   double h[], l[];
   ArraySetAsSeries(h, true); ArraySetAsSeries(l, true);
   CopyHigh(_Symbol, PERIOD_M5, 0, StructureLookback, h);
   CopyLow(_Symbol,  PERIOD_M5, 0, StructureLookback, l);

   double nsh = 0;
   for(int i = SwingLookback; i >= 2; i--)
      if(h[i]>h[i+1]&&h[i]>h[i-1]&&h[i]>h[i+2]&&h[i]>h[i-2]) { nsh = h[i]; break; }

   double nsl = DBL_MAX;
   for(int i = SwingLookback; i >= 2; i--)
      if(l[i]<l[i+1]&&l[i]<l[i-1]&&l[i]<l[i+2]&&l[i]<l[i-2]) { nsl = l[i]; break; }

   if(nsh > lastSwingHigh && nsh > 0) { prevSwingHigh = lastSwingHigh; lastSwingHigh = nsh; }
   if(nsl != DBL_MAX && nsl > lastSwingLow && lastSwingLow > 0) { prevSwingLow = lastSwingLow; lastSwingLow = nsl; bullishStructure = true; bearishStructure = false; }
   if(nsl != DBL_MAX && nsl < lastSwingLow) { prevSwingLow = lastSwingLow; lastSwingLow = nsl; }
   if(nsh > 0 && nsh < lastSwingHigh && lastSwingHigh > 0) { prevSwingHigh = lastSwingHigh; lastSwingHigh = nsh; bearishStructure = true; bullishStructure = false; }

   double cl[];
   ArraySetAsSeries(cl, true);
   CopyClose(_Symbol, PERIOD_M5, 0, CHoCH_Bars+2, cl);
   double cc = cl[1];
   if(bearishStructure && lastSwingHigh > 0 && cc > lastSwingHigh) { chochDetected = true; bullishStructure = true;  bearishStructure = false; }
   if(bullishStructure && lastSwingLow  > 0 && cc < lastSwingLow)  { chochDetected = true; bearishStructure = true; bullishStructure = false; }
}

//============================================================
//  ELLIOTT WAVE
//============================================================

void UpdateElliottWave()
{
   double h[], l[], cl[];
   ArraySetAsSeries(h, true); ArraySetAsSeries(l, true); ArraySetAsSeries(cl, true);
   CopyHigh(_Symbol, PERIOD_M5, 0, 100, h);
   CopyLow(_Symbol,  PERIOD_M5, 0, 100, l);
   CopyClose(_Symbol,PERIOD_M5, 0, 100, cl);

   double slo=0, shi=0; int lb=-1, hb=-1;
   for(int i=5; i<80; i++)
   {
      if(l[i]<l[i+1]&&l[i]<l[i-1]&&l[i]<l[i+2]&&l[i]<l[i-2]&&lb==-1) { slo=l[i]; lb=i; }
      if(h[i]>h[i+1]&&h[i]>h[i-1]&&h[i]>h[i+2]&&h[i]>h[i-2]&&hb==-1) { shi=h[i]; hb=i; }
      if(lb>0&&hb>0) break;
   }
   if(slo==0||shi==0) return;
   fibHigh=shi; fibLow=slo;
   double wr=shi-slo; double cp=cl[1];
   if(hb<lb && cp<shi && cp>slo+wr*0.382)            { inCorrection=true; waveCount=2; }
   if(lb<hb && cp>slo && cp<shi) { double w4t=shi-wr*0.382; if(cp>w4t) { inCorrection=true; waveCount=4; } }
}

//============================================================
//  ELLIOTT WAVE CYCLES — zigzag with labels (past N cycles)
//============================================================

void DrawElliottCycles()
{
   if(!ShowWaveCycles) return;

   // Clear old wave cycle objects
   for(int k = ObjectsTotal(0)-1; k >= 0; k--)
   { string nm = ObjectName(0,k); if(StringFind(nm, PRE+"EW_") == 0) ObjectDelete(0, nm); }

   int scan = MathMin(Wave_MaxBars, iBars(_Symbol, PERIOD_M5));
   if(scan < 50) return;

   double h[], l[];
   ArraySetAsSeries(h, true); ArraySetAsSeries(l, true);
   if(CopyHigh(_Symbol, PERIOD_M5, 0, scan, h) < scan) return;
   if(CopyLow (_Symbol, PERIOD_M5, 0, scan, l) < scan) return;

   int    pk    = Wave_PivotLookback;
   int    needed = WaveCycles * 8 + 2;      // 5 impulse + 3 correction = 8 per cycle
   if(needed < 10) needed = 10;
   if(needed > 40) needed = 40;

   int      ptCount = 0;
   double   ptPrice[50];
   datetime ptTime [50];
   bool     ptIsHigh[50];

   // Walk from recent (i=pk) to older (i<scan-pk). Collect alternating pivots.
   int lastType = 0; // 0=none, 1=high, -1=low
   for(int i = pk; i < scan - pk && ptCount < needed; i++)
   {
      bool isH = true, isL = true;
      for(int k = 1; k <= pk; k++)
      {
         if(h[i] <= h[i+k] || h[i] <= h[i-k]) { isH = false; }
         if(l[i] >= l[i+k] || l[i] >= l[i-k]) { isL = false; }
      }
      if(isH && lastType != 1)
      {
         ptPrice[ptCount] = h[i];
         ptTime [ptCount] = iTime(_Symbol, PERIOD_M5, i);
         ptIsHigh[ptCount]= true;
         ptCount++; lastType = 1;
      }
      else if(isL && lastType != -1)
      {
         ptPrice[ptCount] = l[i];
         ptTime [ptCount] = iTime(_Symbol, PERIOD_M5, i);
         ptIsHigh[ptCount]= false;
         ptCount++; lastType = -1;
      }
   }
   if(ptCount < 3) return;

   // Draw zigzag — connect consecutive points. ptCount[0]=most recent.
   // Labels: each cycle = 8 points (W1..W5 + WA,WB,WC) starting from farthest point of a cycle.
   // To label correctly we label groups of 8 from the oldest pivot forward.
   string waveLbl[8] = {"1","2","3","4","5","A","B","C"};

   int totalToDraw = ptCount - 1;
   for(int i = 0; i < totalToDraw; i++)
   {
      string nm = PRE + "EW_LN_" + IntegerToString(i);
      ObjectCreate(0, nm, OBJ_TREND, 0, ptTime[i+1], ptPrice[i+1], ptTime[i], ptPrice[i]);
      ObjectSetInteger(0, nm, OBJPROP_COLOR, clrDarkOrchid);
      ObjectSetInteger(0, nm, OBJPROP_WIDTH, 1);
      ObjectSetInteger(0, nm, OBJPROP_STYLE, STYLE_DOT);
      ObjectSetInteger(0, nm, OBJPROP_RAY_LEFT,  false);
      ObjectSetInteger(0, nm, OBJPROP_RAY_RIGHT, false);
      ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, nm, OBJPROP_BACK,       true);
   }

   // Label each pivot. Oldest pivot = ptCount-1. Label index within cycle = (ptCount-1-i) % 8.
   // v6.1: drop "W" prefix — just show 1,2,3,4,5,A,B,C
   for(int i = 0; i < ptCount; i++)
   {
      int    idx   = (ptCount - 1 - i) % 8;
      int    cycle = (ptCount - 1 - i) / 8;
      string txt   = waveLbl[idx];
      string nm    = PRE + "EW_LB_" + IntegerToString(i);
      if(ObjectFind(0, nm) < 0) ObjectCreate(0, nm, OBJ_TEXT, 0, ptTime[i], ptPrice[i]);
      ObjectSetInteger(0, nm, OBJPROP_TIME,  ptTime[i]);
      ObjectSetDouble (0, nm, OBJPROP_PRICE, ptPrice[i]);
      ObjectSetString (0, nm, OBJPROP_TEXT,  txt);
      ObjectSetString (0, nm, OBJPROP_FONT,  "Arial Bold");
      ObjectSetInteger(0, nm, OBJPROP_FONTSIZE, 9);
      ObjectSetInteger(0, nm, OBJPROP_COLOR, (cycle == 0) ? clrYellow : clrDarkOrchid);
      ObjectSetInteger(0, nm, OBJPROP_ANCHOR, ptIsHigh[i] ? ANCHOR_LOWER : ANCHOR_UPPER);
      ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, false);
   }
}

//============================================================
//  SETUP TYPE CLASSIFIER
//  SCALPING : TP <= 50 pip, duration expected < 30 min
//  INTRADAY : 50 < TP <= 150 pip
//  SWING    : TP > 150 pip
//============================================================

string ClassifySetup(string strategy, double tpDistPips)
{
   if(StringFind(strategy, "Scalp") >= 0 || tpDistPips <= 50) return "SCALPING";
   if(tpDistPips > 150) return "SWING";
   return "INTRADAY";
}

//============================================================
//  ARROW SIGNAL & ALERT
//============================================================

void DrawArrow(bool isBuy, double price, ulong tkt, string setupType, int score)
{
   if(!ShowArrowSignal) return;
   string nm = PRE + "ARR_" + IntegerToString((int)tkt);
   datetime t = iTime(_Symbol, PERIOD_M5, 0);
   if(ObjectFind(0, nm) < 0) ObjectCreate(0, nm, OBJ_ARROW, 0, t, price);
   ObjectSetInteger(0, nm, OBJPROP_ARROWCODE, isBuy ? 233 : 234);
   ObjectSetInteger(0, nm, OBJPROP_COLOR,     isBuy ? BuyArrowColor : SellArrowColor);
   ObjectSetInteger(0, nm, OBJPROP_WIDTH,     3);
   ObjectSetInteger(0, nm, OBJPROP_ANCHOR,    isBuy ? ANCHOR_TOP : ANCHOR_BOTTOM);
   ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, false);
   ObjectSetInteger(0, nm, OBJPROP_HIDDEN,     true);

   // Text label beside arrow
   string tnm = PRE + "ARRTXT_" + IntegerToString((int)tkt);
   double off = PipsToPrice(isBuy ? -15 : 15);
   if(ObjectFind(0, tnm) < 0) ObjectCreate(0, tnm, OBJ_TEXT, 0, t, price + off);
   ObjectSetInteger(0, tnm, OBJPROP_TIME,  t);
   ObjectSetDouble (0, tnm, OBJPROP_PRICE, price + off);
   ObjectSetString (0, tnm, OBJPROP_TEXT,  StringFormat("%s %s  %d/11", isBuy?"BUY":"SELL", setupType, score));
   ObjectSetString (0, tnm, OBJPROP_FONT,  "Arial Bold");
   ObjectSetInteger(0, tnm, OBJPROP_FONTSIZE, 8);
   ObjectSetInteger(0, tnm, OBJPROP_COLOR, isBuy ? BuyArrowColor : SellArrowColor);
   ObjectSetInteger(0, tnm, OBJPROP_ANCHOR, isBuy ? ANCHOR_LOWER : ANCHOR_UPPER);
   ObjectSetInteger(0, tnm, OBJPROP_SELECTABLE, false);
}

void FireAlert(string msg)
{
   if(EnableAlertPopup) Alert("[Golden Antelier V2] ", msg);
   if(EnableAlertSound) PlaySound(AlertSoundFile);
   Print("[ALERT] ", msg);
}

//============================================================
//  STRATEGY 1: ELLIOTT WAVE ENTRY
//============================================================

void CheckElliottEntry(double ef, double em, double es, double rsi, double atr,
                       double stochK, double stochD, double bbU, double bbL, double bbM,
                       double macdM, double macdS, double ask, double bid)
{
   if(fibHigh==0||fibLow==0) return;
   double wr  = fibHigh-fibLow;
   double f38 = fibLow+wr*FibLevel_382;
   double f62 = fibLow+wr*FibLevel_618;
   double buf = PipsToPrice(StructureBuffer_Pips);

   bool lng = (inCorrection&&waveCount==2&&bid>=f38-buf&&bid<=f62+buf&&bullishStructure&&bid>lastSwingLow);
   bool sht = (inCorrection&&waveCount==2&&ask<=fibHigh-wr*FibLevel_382+buf&&ask>=fibHigh-wr*FibLevel_618-buf&&bearishStructure&&ask<lastSwingHigh);
   if(inCorrection&&waveCount==4&&bullishStructure) { double wf=fibHigh-wr*FibLevel_382; if(bid>=wf-buf&&bid<=wf+buf) lng=true; }

   if(lng && !HasTrade(ORDER_TYPE_BUY) && CountOpenTrades() < MaxOpenTrades)
   {
      int score = ConfluenceScore(true, ef, em, es, rsi, stochK, stochD, bbU, bbL, bbM, macdM, macdS, bid, ask);
      lastConfLong = score; lastConfShown = score; lastConfIsLong = true;
      if(score >= MinConfluence)
      {
         double sl=CalcSL_Long(ask), tp=ask+atr*ATR_TP_Multi, lot=EquityLot();
         double slPips = PriceToPips(ask - sl);
         double tpPips = PriceToPips(tp  - ask);
         string stype  = ClassifySetup("EW_Buy", tpPips);
         Print("EW BUY | Score:", score, "/11 | ", stype, " | Lot:", lot, " | SL:", DoubleToString(slPips,1), "pip");
         if(lot>0 && trade.Buy(lot,_Symbol,ask,sl,tp,"EW_Buy"))
         {
            TrackLots(lot); lastEntryTime = TimeCurrent();
            DrawArrow(true, ask, trade.ResultDeal(), stype, score);
            lastSetupType = stype;
            lastSetupInfo = StringFormat("EW BUY  %d/11  TP %d pip  SL %d pip", score, (int)tpPips, (int)slPips);
            FireAlert(StringFormat("BUY @%.2f | EW [%s] | Score %d/11 | SL %.1fpip TP %.1fpip",
                                    ask, stype, score, slPips, tpPips));
         }
      }
   }
   if(sht && !HasTrade(ORDER_TYPE_SELL) && CountOpenTrades() < MaxOpenTrades)
   {
      int score = ConfluenceScore(false, ef, em, es, rsi, stochK, stochD, bbU, bbL, bbM, macdM, macdS, bid, ask);
      lastConfShort = score; lastConfShown = score; lastConfIsLong = false;
      if(score >= MinConfluence)
      {
         double sl=CalcSL_Short(bid), tp=bid-atr*ATR_TP_Multi, lot=EquityLot();
         double slPips = PriceToPips(sl - bid);
         double tpPips = PriceToPips(bid - tp);
         string stype  = ClassifySetup("EW_Sell", tpPips);
         Print("EW SELL | Score:", score, "/11 | ", stype, " | Lot:", lot, " | SL:", DoubleToString(slPips,1), "pip");
         if(lot>0 && trade.Sell(lot,_Symbol,bid,sl,tp,"EW_Sell"))
         {
            TrackLots(lot); lastEntryTime = TimeCurrent();
            DrawArrow(false, bid, trade.ResultDeal(), stype, score);
            lastSetupType = stype;
            lastSetupInfo = StringFormat("EW SELL %d/11  TP %d pip  SL %d pip", score, (int)tpPips, (int)slPips);
            FireAlert(StringFormat("SELL @%.2f | EW [%s] | Score %d/11 | SL %.1fpip TP %.1fpip",
                                    bid, stype, score, slPips, tpPips));
         }
      }
   }
}

//============================================================
//  STRATEGY 2: SCALP
//============================================================

void CheckScalpEntry(double ef, double em, double es, double rsi,
                     double stochK, double stochD, double bbU, double bbL, double bbM,
                     double macdM, double macdS, double ask, double bid)
{
   if(lastSwingHigh==0||lastSwingLow==0) return;
   double buf = PipsToPrice(StructureBuffer_Pips);
   double tpt = PipsToPrice(ScalpTP_Pips);

   bool sl2=(bid<=lastSwingLow+buf*3&&bid>=lastSwingLow-buf&&ef>em&&rsi>=ScalpRSI_Long&&rsi<=55&&bullishStructure);
   bool ss2=(ask>=lastSwingHigh-buf*3&&ask<=lastSwingHigh+buf&&ef<em&&rsi<=ScalpRSI_Short&&rsi>=45&&bearishStructure);
   if(chochDetected) { if(bullishStructure&&ef>em&&rsi>45) sl2=true; if(bearishStructure&&ef<em&&rsi<55) ss2=true; chochDetected=false; }

   if(sl2 && !HasTrade(ORDER_TYPE_BUY) && CountOpenTrades() < MaxOpenTrades)
   {
      int score = ConfluenceScore(true, ef, em, em, rsi, stochK, stochD, bbU, bbL, bbM, macdM, macdS, bid, ask);
      lastConfShown = score; lastConfIsLong = true;
      if(score >= MinConfluence)
      {
         double sl=CalcSL_Long(ask), tp=ask+tpt, lot=EquityLot();
         double slPips = PriceToPips(ask - sl);
         double tpPips = PriceToPips(tp  - ask);
         string stype  = ClassifySetup("Scalp_Buy", tpPips);
         Print("Scalp BUY | Score:", score, "/11 | ", stype, " | Lot:", lot, " | SL:", DoubleToString(slPips,1), "pip");
         if(lot>0 && trade.Buy(lot,_Symbol,ask,sl,tp,"Scalp_Buy"))
         {
            TrackLots(lot); lastEntryTime = TimeCurrent();
            DrawArrow(true, ask, trade.ResultDeal(), stype, score);
            lastSetupType = stype;
            lastSetupInfo = StringFormat("Scalp BUY %d/11  TP %d pip  SL %d pip", score, (int)tpPips, (int)slPips);
            FireAlert(StringFormat("BUY @%.2f | Scalp [%s] | Score %d/11 | SL %.1fpip TP %.1fpip",
                                    ask, stype, score, slPips, tpPips));
         }
      }
   }
   if(ss2 && !HasTrade(ORDER_TYPE_SELL) && CountOpenTrades() < MaxOpenTrades)
   {
      int score = ConfluenceScore(false, ef, em, em, rsi, stochK, stochD, bbU, bbL, bbM, macdM, macdS, bid, ask);
      lastConfShown = score; lastConfIsLong = false;
      if(score >= MinConfluence)
      {
         double sl=CalcSL_Short(bid), tp=bid-tpt, lot=EquityLot();
         double slPips = PriceToPips(sl - bid);
         double tpPips = PriceToPips(bid - tp);
         string stype  = ClassifySetup("Scalp_Sell", tpPips);
         Print("Scalp SELL | Score:", score, "/11 | ", stype, " | Lot:", lot, " | SL:", DoubleToString(slPips,1), "pip");
         if(lot>0 && trade.Sell(lot,_Symbol,bid,sl,tp,"Scalp_Sell"))
         {
            TrackLots(lot); lastEntryTime = TimeCurrent();
            DrawArrow(false, bid, trade.ResultDeal(), stype, score);
            lastSetupType = stype;
            lastSetupInfo = StringFormat("Scalp SELL %d/11  TP %d pip  SL %d pip", score, (int)tpPips, (int)slPips);
            FireAlert(StringFormat("SELL @%.2f | Scalp [%s] | Score %d/11 | SL %.1fpip TP %.1fpip",
                                    bid, stype, score, slPips, tpPips));
         }
      }
   }
}

//============================================================
//  STRATEGY 3: EMA CROSS
//============================================================

void CheckEMACross(double &ef[], double &em[], double &es[], double rsi, double atr,
                   double stochK, double stochD, double bbU, double bbL, double bbM,
                   double macdM, double macdS, double ask, double bid)
{
   bool bc=(ef[1]>em[1]&&ef[2]<=em[2]);
   bool sc=(ef[1]<em[1]&&ef[2]>=em[2]);
   bool tb=(ef[1]>em[1]&&em[1]>es[1]);
   bool ts=(ef[1]<em[1]&&em[1]<es[1]);

   if(bc&&tb&&bullishStructure&&!HasTrade(ORDER_TYPE_BUY)&&CountOpenTrades()<MaxOpenTrades)
   {
      int score=ConfluenceScore(true,ef[1],em[1],es[1],rsi,stochK,stochD,bbU,bbL,bbM,macdM,macdS,bid,ask);
      lastConfShown = score; lastConfIsLong = true;
      if(score>=MinConfluence)
      {
         double sl=CalcSL_Long(ask), tp=bid+atr*ATR_TP_Multi, lot=EquityLot();
         double slPips = PriceToPips(ask - sl);
         double tpPips = PriceToPips(tp  - ask);
         string stype  = ClassifySetup("EMA_Buy", tpPips);
         Print("EMA BUY | Score:", score, "/11 | ", stype, " | Lot:", lot, " | SL:", DoubleToString(slPips,1), "pip");
         if(lot>0 && trade.Buy(lot,_Symbol,ask,sl,tp,"EMA_Buy"))
         {
            TrackLots(lot); lastEntryTime = TimeCurrent();
            DrawArrow(true, ask, trade.ResultDeal(), stype, score);
            lastSetupType = stype;
            lastSetupInfo = StringFormat("EMA BUY  %d/11  TP %d pip  SL %d pip", score, (int)tpPips, (int)slPips);
            FireAlert(StringFormat("BUY @%.2f | EMA [%s] | Score %d/11 | SL %.1fpip TP %.1fpip",
                                    ask, stype, score, slPips, tpPips));
         }
      }
   }
   if(sc&&ts&&bearishStructure&&!HasTrade(ORDER_TYPE_SELL)&&CountOpenTrades()<MaxOpenTrades)
   {
      int score=ConfluenceScore(false,ef[1],em[1],es[1],rsi,stochK,stochD,bbU,bbL,bbM,macdM,macdS,bid,ask);
      lastConfShown = score; lastConfIsLong = false;
      if(score>=MinConfluence)
      {
         double sl=CalcSL_Short(bid), tp=ask-atr*ATR_TP_Multi, lot=EquityLot();
         double slPips = PriceToPips(sl - bid);
         double tpPips = PriceToPips(bid - tp);
         string stype  = ClassifySetup("EMA_Sell", tpPips);
         Print("EMA SELL | Score:", score, "/11 | ", stype, " | Lot:", lot, " | SL:", DoubleToString(slPips,1), "pip");
         if(lot>0 && trade.Sell(lot,_Symbol,bid,sl,tp,"EMA_Sell"))
         {
            TrackLots(lot); lastEntryTime = TimeCurrent();
            DrawArrow(false, bid, trade.ResultDeal(), stype, score);
            lastSetupType = stype;
            lastSetupInfo = StringFormat("EMA SELL %d/11  TP %d pip  SL %d pip", score, (int)tpPips, (int)slPips);
            FireAlert(StringFormat("SELL @%.2f | EMA [%s] | Score %d/11 | SL %.1fpip TP %.1fpip",
                                    bid, stype, score, slPips, tpPips));
         }
      }
   }
}

//============================================================
//  HELPERS
//============================================================

bool HasTrade(ENUM_ORDER_TYPE dir)
{
   for(int i=PositionsTotal()-1; i>=0; i--)
   {
      if(!posInfo.SelectByIndex(i)) continue;
      if(posInfo.Magic()!=MagicNumber||posInfo.Symbol()!=_Symbol) continue;
      if((dir==ORDER_TYPE_BUY&&posInfo.PositionType()==POSITION_TYPE_BUY)||
         (dir==ORDER_TYPE_SELL&&posInfo.PositionType()==POSITION_TYPE_SELL)) return true;
   }
   return false;
}

int CountOpenTrades()
{
   int c=0;
   for(int i=PositionsTotal()-1; i>=0; i--)
      if(posInfo.SelectByIndex(i)&&posInfo.Magic()==MagicNumber&&posInfo.Symbol()==_Symbol) c++;
   return c;
}

bool IsDailyLossExceeded()
{
   double equ=AccountInfoDouble(ACCOUNT_EQUITY);
   double loss=dailyStartBalance*(MaxDailyLossPct/100.0);
   if(dailyStartBalance-equ>=loss) { Print("Daily loss limit hit"); return true; }
   return false;
}

void ResetDailyBalance()
{
   static datetime lr=0;
   datetime today=StringToTime(TimeToString(TimeCurrent(),TIME_DATE));
   if(today!=lr) { dailyStartBalance=AccountInfoDouble(ACCOUNT_BALANCE); lr=today; }
}

bool IsSessionActive()
{
   MqlDateTime dt; TimeGMT(dt); int h=dt.hour;
   bool lon=(h>=LondonOpen&&h<NYOpen);
   bool ny=(h>=NYOpen&&h<SessionClose);
   bool asi=(h>=0&&h<LondonOpen);
   if(TradeAsianSession) return(lon||ny||asi);
   return(lon||ny);
}

bool IsMarketOpen()
{
   MqlDateTime dt; TimeGMT(dt);
   return(dt.day_of_week!=0&&dt.day_of_week!=6);
}

//============================================================
//  INIT / DEINIT
//============================================================

int OnInit()
{
   trade.SetExpertMagicNumber(MagicNumber);
   trade.SetDeviationInPoints(30);
   trade.SetTypeFilling(ORDER_FILLING_IOC);

   handleEMA_Fast = iMA(_Symbol, PERIOD_M5, EMA_Fast,   0, MODE_EMA, PRICE_CLOSE);
   handleEMA_Med  = iMA(_Symbol, PERIOD_M5, EMA_Medium, 0, MODE_EMA, PRICE_CLOSE);
   handleEMA_Slow = iMA(_Symbol, PERIOD_M5, EMA_Slow,   0, MODE_EMA, PRICE_CLOSE);
   handleRSI      = iRSI(_Symbol, PERIOD_M5, RSI_Period, PRICE_CLOSE);
   handleATR      = iATR(_Symbol, PERIOD_M5, ATR_Period);
   handleStoch    = iStochastic(_Symbol, PERIOD_M5, Stoch_K, Stoch_D, Stoch_Slow, MODE_SMA, STO_LOWHIGH);
   handleBB       = iBands(_Symbol, PERIOD_M5, BB_Period, 0, BB_Dev, PRICE_CLOSE);
   handleMACD     = iMACD(_Symbol, PERIOD_M5, MACD_Fast, MACD_Slow, MACD_Signal, PRICE_CLOSE);

   // External custom indicators — EMBEDDED via #resource, load from EA binary
   if(UseAdaptiveTL)
   {
      handleATL = iCustom(_Symbol, PERIOD_M5, "::Indicators\\Adaptive Trend Lines.ex5");
      if(handleATL == INVALID_HANDLE)
         Print("WARN: Adaptive Trend Lines load failed (resource error).");
   }
   if(UseSMC)
   {
      handleSMC = iCustom(_Symbol, PERIOD_M5, "::Indicators\\SMC Analytics MT5.ex5");
      if(handleSMC == INVALID_HANDLE)
         Print("WARN: SMC Analytics load failed (resource error).");
   }

   if(handleEMA_Fast==INVALID_HANDLE||handleRSI==INVALID_HANDLE||handleATR==INVALID_HANDLE ||
      handleStoch==INVALID_HANDLE||handleBB==INVALID_HANDLE||handleMACD==INVALID_HANDLE)
   { Print("ERROR: Core indicator init failed"); return INIT_FAILED; }

   dailyStartBalance = AccountInfoDouble(ACCOUNT_BALANCE);
   lastDayReset      = TimeCurrent();
   lastMonthReset    = TimeCurrent();

   ApplyChartStyle();
   LoadNews();
   CleanupExternalLabels();
   DrawTopLeft();
   DrawBottomLeft();
   DrawPLLabels();

   Print("Golden Antelier V2 v6.0 | Equity: $", AccountInfoDouble(ACCOUNT_EQUITY),
         " | Lot: ", EquityLot(), " | MinConfluence: ", MinConfluence, "/11 | Pip=", PipSize());
   return INIT_SUCCEEDED;
}

void OnDeinit(const int reason)
{
   for(int i=ObjectsTotal(0)-1; i>=0; i--)
   { string nm=ObjectName(0,i); if(StringFind(nm,PRE)>=0) ObjectDelete(0,nm); }
   ChartSetInteger(0, CHART_SHOW_GRID, true);
   IndicatorRelease(handleEMA_Fast);
   IndicatorRelease(handleEMA_Med);
   IndicatorRelease(handleEMA_Slow);
   IndicatorRelease(handleRSI);
   IndicatorRelease(handleATR);
   IndicatorRelease(handleStoch);
   IndicatorRelease(handleBB);
   IndicatorRelease(handleMACD);
   if(handleATL != INVALID_HANDLE) IndicatorRelease(handleATL);
   if(handleSMC != INVALID_HANDLE) IndicatorRelease(handleSMC);
   ChartRedraw();
}

//============================================================
//  ON TICK
//============================================================

void OnTick()
{
   DrawTopLeft();
   DrawBottomLeft();
   DrawPLLabels();
   CleanupExternalLabels();
   if(UseTrailingStop) ManageTrailingStop();

   datetime cur=iTime(_Symbol,PERIOD_M5,0);
   if(!EntryOnEveryBar && cur==lastBarTime) return;
   lastBarTime=cur;

   // Cooldown check — prevent too-rapid fire
   if(EntryCooldownSec > 0 && (TimeCurrent() - lastEntryTime) < EntryCooldownSec) return;

   ResetDailyBalance();
   if(IsDailyLossExceeded())                  return;
   if(CountOpenTrades()>=MaxOpenTrades)       return;
   if(UseSessionFilter&&!IsSessionActive())   return;
   if(!IsMarketOpen())                        return;
   if(IsNearNews())                           return;

   double emaFast[],emaMed[],emaSlow[],rsiVal[],atrVal[];
   double stochK[],stochD[],bbU[],bbL[],bbM[],macdMain[],macdSig[];
   ArraySetAsSeries(emaFast,true); ArraySetAsSeries(emaMed,true);
   ArraySetAsSeries(emaSlow,true); ArraySetAsSeries(rsiVal,true); ArraySetAsSeries(atrVal,true);
   ArraySetAsSeries(stochK,true);  ArraySetAsSeries(stochD,true);
   ArraySetAsSeries(bbU,true);     ArraySetAsSeries(bbL,true);    ArraySetAsSeries(bbM,true);
   ArraySetAsSeries(macdMain,true);ArraySetAsSeries(macdSig,true);

   if(CopyBuffer(handleEMA_Fast,0,0,3,emaFast)<3) return;
   if(CopyBuffer(handleEMA_Med, 0,0,3,emaMed) <3) return;
   if(CopyBuffer(handleEMA_Slow,0,0,3,emaSlow)<3) return;
   if(CopyBuffer(handleRSI,     0,0,3,rsiVal) <3) return;
   if(CopyBuffer(handleATR,     0,0,2,atrVal) <2) return;
   if(CopyBuffer(handleStoch,   0,0,3,stochK) <3) return;  // %K
   if(CopyBuffer(handleStoch,   1,0,3,stochD) <3) return;  // %D
   if(CopyBuffer(handleBB,      1,0,3,bbU)    <3) return;  // upper
   if(CopyBuffer(handleBB,      2,0,3,bbL)    <3) return;  // lower
   if(CopyBuffer(handleBB,      0,0,3,bbM)    <3) return;  // middle
   if(CopyBuffer(handleMACD,    0,0,3,macdMain)<3)return;  // main
   if(CopyBuffer(handleMACD,    1,0,3,macdSig) <3)return;  // signal

   double rsi=rsiVal[1], atr=atrVal[1];
   double sK = stochK[1], sD = stochD[1];
   double bU = bbU[1],    bL = bbL[1], bM = bbM[1];
   double mM = macdMain[1], mS = macdSig[1];
   double ask=SymbolInfoDouble(_Symbol,SYMBOL_ASK);
   double bid=SymbolInfoDouble(_Symbol,SYMBOL_BID);

   UpdateMarketStructure();
   UpdateElliottWave();
   UpdateTrendlines();
   UpdateSnDZones();
   DrawElliottCycles();

   // Compute current confluence for dashboard (direction = bullish structure preferred)
   bool dirLong = (bullishStructure || (!bearishStructure && (ask >= bM)));
   int  curScore = ConfluenceScore(dirLong, emaFast[1], emaMed[1], emaSlow[1], rsi,
                                   sK, sD, bU, bL, bM, mM, mS, bid, ask);
   lastConfShown  = curScore;
   lastConfIsLong = dirLong;

   // Preview setup type if no trade yet (based on ATR-derived TP projection)
   if(CountOpenTrades() == 0)
   {
      double projTpPips = PriceToPips(atr * ATR_TP_Multi);
      string projType   = ClassifySetup("EW_Preview", projTpPips);
      lastSetupType = projType;
      lastSetupInfo = StringFormat("Preview  %s  proj TP %d pip (ATR %.2f)",
                                    dirLong ? "LONG" : "SHORT", (int)projTpPips, atr);
   }

   CheckElliottEntry(emaFast[1],emaMed[1],emaSlow[1],rsi,atr, sK,sD, bU,bL,bM, mM,mS, ask,bid);
   if(ScalpMode) CheckScalpEntry(emaFast[1],emaMed[1],emaSlow[1],rsi, sK,sD, bU,bL,bM, mM,mS, ask,bid);
   CheckEMACross(emaFast,emaMed,emaSlow,rsi,atr, sK,sD, bU,bL,bM, mM,mS, ask,bid);
}

//+------------------------------------------------------------------+
//  END — Golden Antelier EA v4.0 | 9-Logic Confluence
//+------------------------------------------------------------------+
