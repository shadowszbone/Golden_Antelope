//+------------------------------------------------------------------+
//|                 GOLDEN ANTELOPE EA v1.0 — HYBRID SYSTEM          |
//|   Scalping + Intraday + Swing | XAUUSD M5 | 1 pip = 0.1          |
//|                                                                  |
//|   INLINED logic (no external indicator, no iCustom, no resource):|
//|     - Smart Trendline  (Bull=Blue / Bear=Red + Fib 50-61.8 zone) |
//|     - Smart SMC        (BOS/CHoCH + OB zones + FVG + PDH/PDL/EQ) |
//|                                                                  |
//|   Confluence: 10 logics total (5+ for entry)                     |
//|   Trailing: +70pip => SL to +20pip   +100pip => trail 40pip step |
//|   NO fixed TP — trailing only.                                   |
//+------------------------------------------------------------------+
#property copyright   "Golden Antelope EA v1.0"
#property version     "1.00"
#property description "Golden Antelope | Hybrid Scalp/Intraday/Swing | Inlined Smart SMC + Smart TL"
#property strict

#include <Trade\Trade.mqh>
#include <Trade\PositionInfo.mqh>

CTrade         trade;
CPositionInfo  posInfo;

enum ENUM_HYBRID_MODE { MODE_AUTO, MODE_SCALPING, MODE_INTRADAY, MODE_SWING };

//============================================================
//  INPUTS
//============================================================

input group "=== HYBRID MODE ==="
input ENUM_HYBRID_MODE HybridMode = MODE_AUTO;   // AUTO = pick by ATR; or force one

input group "=== RISK MANAGEMENT ==="
input double   MaxDailyLossPct   = 12.0;
input int      MaxOpenTrades     = 4;
input int      EntryCooldownSec  = 60;          // Overridden by hybrid mode if AUTO

input group "=== 3-PHASE TRAILING (no fixed TP) ==="
input bool     UseTrailing       = true;
input int      Phase2_TriggerPips = 70;          // When profit >= 70 pip
input int      Phase2_SL_OffsetPips = 20;        // SL moves to entry +20 pip (BE+20)
input int      Phase3_TriggerPips = 100;         // When profit >= 100 pip
input int      Phase3_TrailStepPips = 40;        // Trail 40 pip behind current price

input group "=== STOP LOSS ==="
input int      MaxSL_Pips        = 100;          // Hard cap
input int      SL_Buffer_Pips    = 12;           // Buffer beyond swing/zone

input group "=== EQUITY LOT SIZING ==="
input double   LotBase_Equity    = 500.0;
input double   LotStep_Equity    = 400.0;
input double   LotBase_Size      = 0.01;
input double   LotStep_Size      = 0.01;
input double   LotMax            = 0.15;

input group "=== CONFLUENCE (10 logics) ==="
input int      MinConfluence     = 5;            // Out of 10 — overridden if AUTO

input group "=== SMART TRENDLINE (inlined) ==="
input int      TL_SwingLength    = 5;
input int      TL_Lookback       = 400;
input int      TL_MinRangePts    = 200;          // Min impulse range in points (pip=10pts)
input int      TL_AnchorSearch   = 150;
input int      TL_SetupTouchBars = 6;
input int      TL_TolerancePts   = 80;
input color    TL_BullColor      = clrDodgerBlue;
input color    TL_BearColor      = clrRed;
input color    TL_ZoneBuyColor   = C'0,80,180';
input color    TL_ZoneSellColor  = C'180,30,30';

input group "=== SMART SMC (inlined) ==="
input int      SMC_SwingLen      = 3;            // swing detection (smaller = more sensitive)
input int      SMC_StructLookback= 500;          // bars to scan for structure (need ~2 cycles)
input int      SMC_OB_Pivot      = 3;            // OB swing pivot length (was 4)
input int      SMC_OB_Confirm    = 5;
input double   SMC_OB_DispATR    = 0.6;          // Displacement = ATR * this (loosened)
input int      SMC_OB_BaseWindow = 3;
input int      SMC_OB_MaxBoxes   = 4;            // draw up to N OB per direction
input int      SMC_FVG_Lookback  = 200;          // (was 60)
input int      SMC_FVG_MaxBoxes  = 4;            // draw up to N FVG per direction
input int      SMC_PD_Lookback   = 200;
input color    SMC_BullOBColor   = C'40,150,90';
input color    SMC_BearOBColor   = C'180,60,60';
input color    SMC_BullFVGColor  = C'40,120,70';
input color    SMC_BearFVGColor  = C'150,50,50';
input color    SMC_BOS_BullColor = C'0,220,140';
input color    SMC_BOS_BearColor = C'255,60,60';
input color    SMC_CHoCH_BullColor = C'0,220,140';
input color    SMC_CHoCH_BearColor = C'255,60,60';
input int      SMC_StructWidth   = 2;
input bool     ShowSMC_BOS       = true;
input bool     ShowSMC_CHoCH     = true;
input bool     ShowWaveLabels    = true;
input bool     ShowWaveLine      = true;            // NEW: zigzag connecting wave pivots
input int      WaveLabelOffset   = 8;               // pip offset above/below swing
input int      WaveLabelFontSize = 12;
input int      WaveLineWidth     = 2;
input color    WaveLineColor     = C'255,200,0';    // amber
input int      SMC_StructLabelSize = 9;
input int      SMC_BoxLabelSize    = 9;
input color    TL_FibMajorColor    = C'238,217,170';
input color    TL_FibEntryColor    = C'246,190,112';
input color    TL_FibMinorColor    = C'168,183,196';
input color    TL_FibExtColor      = C'154,145,126';
input int      TL_FibLabelSize     = 8;
input int      TL_ZoneLabelSize    = 11;
input int      TL_TrendWidth       = 3;       // thicker for visibility
input int      TL_TrendExtendBars  = 3;       // extension beyond newest pivot (keep short!)
input int      TL_FibProjectBars   = 15;      // Fib levels extend forward by this many bars

input group "=== SOP ENTRY GATE (strict SOP triggers) ==="
input bool     UseStrictSopEntry   = true;    // require SOP-style trigger (zone + PA + close)
input int      SOP_RejectLookback  = 3;       // bars to check for rejection candle

input group "=== LIQUIDITY SWEEP + REVERSAL ==="
input bool     UseSweepReversal    = true;    // enable PDH/PDL sweep + retest entry
input int      Sweep_Lookback      = 30;      // bars to scan for sweep wick
input int      Sweep_RetestPips    = 10;      // retest tolerance (price near broken level)
input int      Sweep_ValidBars     = 50;      // sweep stays armed for this many bars

input group "=== AUTO TRADE JOURNAL (CSV) ==="
input bool     UseTradeJournal     = true;
input string   JournalFileName     = "Golden_Antelope_Journal.csv";

input group "=== CORE INDICATORS ==="
input int      EMA_Fast          = 8;
input int      EMA_Medium        = 21;
input int      EMA_Slow          = 50;
input int      RSI_Period        = 14;
input int      Stoch_K           = 14;
input int      Stoch_D           = 3;
input int      Stoch_Slow        = 3;
input int      MACD_Fast         = 12;
input int      MACD_Slow         = 26;
input int      MACD_Signal       = 9;
input int      ATR_Period        = 14;

input group "=== DASHBOARD ==="
input bool     ShowDashboard     = true;
input bool     ShowCandleTimer   = true;
input bool     ShowPanelOutline  = true;
input color    DashBgColor       = C'18,18,25';
input color    DashBorderColor   = clrGold;
input string   DashFont          = "Arial Bold";
input int      DashFontSize      = 9;

input group "=== CANDLE COLORS ==="
input bool     CustomCandleColor = true;
input color    BullCandleColor   = clrDodgerBlue;
input color    BearCandleColor   = clrRed;

input group "=== ARROW & ALERT ==="
input bool     ShowArrow         = true;
input bool     ShowEntrySLLines  = true;
input bool     EnableAlertPopup  = true;
input bool     EnableAlertSound  = true;
input string   AlertSoundFile    = "alert.wav";

input group "=== VISUALS (background draws) ==="
input bool     ShowSmartTL       = true;
input bool     ShowSmartTL_Fibo  = true;
input bool     ShowSMC_OB        = true;
input bool     ShowSMC_FVG       = true;
input bool     ShowSMC_PD        = true;
input bool     HideGridLines     = true;

input int      MagicNumber       = 20260130;

//============================================================
//  GLOBALS
//============================================================
int      hEMAF, hEMAM, hEMAS, hRSI, hStoch, hMACD, hATR;
double   dailyStartBal = 0;
datetime lastBarTime = 0;
datetime lastEntryTime = 0;
double   dailyLots = 0, monthlyLots = 0;
datetime lastDayReset = 0, lastMonthReset = 0;
string   PRE = "GANT_";

// Hybrid active settings (set in OnTick based on HybridMode)
int      actMinConf;
int      actCooldown;
string   actModeName = "AUTO";

// Smart Trendline state
int      tlDir = 0;   // +1 bull, -1 bear, 0 none
double   tlAnchorHi = 0, tlAnchorLo = 0;
datetime tlAnchorHiT = 0, tlAnchorLoT = 0;
double   tlFib50 = 0, tlFib618 = 0, tlFib100 = 0;
bool     tlSetupActive = false;
bool     tlSetupLong = false;
int      tlTouchBarsAgo = -1;
// Diagonal trend pivot pairs
bool     tlBullPair=false, tlBearPair=false;
datetime tlBullOldT=0, tlBullNewT=0; double tlBullOldP=0, tlBullNewP=0;
datetime tlBearOldT=0, tlBearNewT=0; double tlBearOldP=0, tlBearNewP=0;

// Smart SMC state
double   smcLastBullOB_H = 0, smcLastBullOB_L = 0;
double   smcLastBearOB_H = 0, smcLastBearOB_L = 0;
datetime smcLastBullOB_T = 0, smcLastBearOB_T = 0;
int      smcStructDir = 0;   // +1 bull, -1 bear (trend)
int      smcLastBreak = 0;   // +1 bull BOS/CHoCH, -1 bear
bool     smcLastBreakIsCHoCH = false;
double   smcLastFVGBull_H = 0, smcLastFVGBull_L = 0;
double   smcLastFVGBear_H = 0, smcLastFVGBear_L = 0;
double   smcPDH = 0, smcPDL = 0, smcEquilibrium = 0;

// Liquidity Sweep + Reversal state
bool     sweepPdhActive = false;   // PDH swept + bear CHoCH = SELL setup armed
bool     sweepPdlActive = false;   // PDL swept + bull CHoCH = BUY setup armed
datetime sweepPdhT      = 0;       // time of sweep candle
datetime sweepPdlT      = 0;
double   sweepPdhLevel  = 0;       // broken PDH level for retest
double   sweepPdlLevel  = 0;

// Dashboard state
int      lastConfShown = 0;
bool     lastConfIsLong = true;
string   lastSetupType = "---";
double   lastATR = 0;
double   lastSpreadPips = 0;
string   lastTriggerFired = "---";   // TL_FIBO / SMC_OB / SWEEP

// Elliott Wave state (pure rules)
double   ewLastImpStart = 0, ewLastImpEnd = 0;      // most recently completed impulse leg anchors
datetime ewLastImpStartT = 0, ewLastImpEndT = 0;
int      ewLastImpDir = 0;                          // +1 = up impulse, -1 = down impulse
bool     ewHasValidCount = false;
ulong    jTicket[];
datetime jEntryTime[];
double   jEntryPrice[];
double   jEntrySL[];
double   jLot[];
bool     jIsBuy[];
string   jMode[];
string   jTrigger[];
int      jConfluence[];

//============================================================
//  PIP HELPERS (1 pip = 0.1 for XAUUSD 2-digit)
//============================================================
double PipSize()
{
   int digits = (int)SymbolInfoInteger(_Symbol, SYMBOL_DIGITS);
   if(digits == 3 || digits == 5) return 10.0 * _Point;
   if(digits == 2) return 10.0 * _Point;   // XAUUSD: 0.01 pt * 10 = 0.1 pip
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
   double lot = LotBase_Size;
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
//  HYBRID MODE APPLIER  (auto-pick by ATR volatility)
//============================================================
void ApplyHybridMode(double atrVal)
{
   ENUM_HYBRID_MODE mode = HybridMode;
   if(mode == MODE_AUTO)
   {
      // ATR expressed in pips for XAUUSD M5 (pip = 0.1)
      double atrPips = PriceToPips(atrVal);
      if(atrPips <= 8)       mode = MODE_SCALPING;
      else if(atrPips <= 20) mode = MODE_INTRADAY;
      else                    mode = MODE_SWING;
   }
   if(mode == MODE_SCALPING)       { actMinConf=4; actCooldown=30;  actModeName="SCALPING"; }
   else if(mode == MODE_INTRADAY)  { actMinConf=5; actCooldown=60;  actModeName="INTRADAY"; }
   else                             { actMinConf=6; actCooldown=120; actModeName="SWING"; }
   if(MinConfluence > 0) actMinConf  = MinConfluence;       // user override if set
   if(EntryCooldownSec > 0) actCooldown = EntryCooldownSec;
}

//============================================================
//  GENERIC OBJECT HELPERS  (used by Smart TL + SMC visuals)
//============================================================
void GA_Trend(string name, datetime t1, double p1, datetime t2, double p2,
              color clr, int width, ENUM_LINE_STYLE style,
              bool ray=false, bool back=false)
{
   if(ObjectFind(0,name) >= 0) ObjectDelete(0,name);
   ObjectCreate(0, name, OBJ_TREND, 0, t1, p1, t2, p2);
   ObjectSetInteger(0, name, OBJPROP_COLOR,      clr);
   ObjectSetInteger(0, name, OBJPROP_STYLE,      style);
   ObjectSetInteger(0, name, OBJPROP_WIDTH,      width);
   ObjectSetInteger(0, name, OBJPROP_RAY_RIGHT,  ray);
   ObjectSetInteger(0, name, OBJPROP_RAY_LEFT,   false);
   ObjectSetInteger(0, name, OBJPROP_BACK,       back);
   ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
}
void GA_Text(string name, datetime t, double price, string text,
             color clr, int fontSize, ENUM_ANCHOR_POINT anchor=ANCHOR_LEFT,
             string font="Arial")
{
   if(ObjectFind(0,name) >= 0) ObjectDelete(0,name);
   ObjectCreate(0, name, OBJ_TEXT, 0, t, price);
   ObjectSetString (0, name, OBJPROP_TEXT,       text);
   ObjectSetString (0, name, OBJPROP_FONT,       font);
   ObjectSetInteger(0, name, OBJPROP_FONTSIZE,   fontSize);
   ObjectSetInteger(0, name, OBJPROP_COLOR,      clr);
   ObjectSetInteger(0, name, OBJPROP_ANCHOR,     anchor);
   ObjectSetInteger(0, name, OBJPROP_BACK,       false);
   ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
}
void GA_Box(string name, datetime t1, double pH, datetime t2, double pL,
            color clr, bool fill=true, bool back=true,
            int width=1, ENUM_LINE_STYLE style=STYLE_SOLID)
{
   datetime tA = (t1 < t2) ? t1 : t2;
   datetime tB = (t1 > t2) ? t1 : t2;
   double zH = (pH > pL) ? pH : pL;
   double zL = (pH < pL) ? pH : pL;
   if(ObjectFind(0,name) >= 0) ObjectDelete(0,name);
   ObjectCreate(0, name, OBJ_RECTANGLE, 0, tA, zH, tB, zL);
   ObjectSetInteger(0, name, OBJPROP_COLOR,      clr);
   ObjectSetInteger(0, name, OBJPROP_BGCOLOR,    clr);
   ObjectSetInteger(0, name, OBJPROP_FILL,       fill);
   ObjectSetInteger(0, name, OBJPROP_BACK,       back);
   ObjectSetInteger(0, name, OBJPROP_WIDTH,      width);
   ObjectSetInteger(0, name, OBJPROP_STYLE,      style);
   ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
}
void GA_DeletePrefix(string prefix)
{
   for(int k=ObjectsTotal(0)-1; k>=0; k--)
   { string nm = ObjectName(0, k);
     if(StringFind(nm, prefix) == 0) ObjectDelete(0, nm); }
}

//============================================================
//  SMART TRENDLINE (INLINED) — detect bull/bear trend + Fibo zone
//============================================================
void DetectSmartTrendline()
{
   tlDir = 0; tlAnchorHi = 0; tlAnchorLo = 0;
   tlAnchorHiT = 0; tlAnchorLoT = 0;
   tlFib50 = 0; tlFib618 = 0; tlFib100 = 0;
   tlSetupActive = false; tlTouchBarsAgo = -1;
   tlBullPair = false; tlBearPair = false;
   tlBullOldT=0; tlBullNewT=0; tlBullOldP=0; tlBullNewP=0;
   tlBearOldT=0; tlBearNewT=0; tlBearOldP=0; tlBearNewP=0;

   int total = iBars(_Symbol, PERIOD_M5);
   int lookback = MathMin(TL_Lookback, total - TL_SwingLength - 1);
   if(lookback < 20) return;

   double h[], l[];
   datetime t[];
   ArraySetAsSeries(h, true); ArraySetAsSeries(l, true); ArraySetAsSeries(t, true);
   if(CopyHigh(_Symbol, PERIOD_M5, 0, lookback + TL_SwingLength + 2, h) < lookback) return;
   if(CopyLow (_Symbol, PERIOD_M5, 0, lookback + TL_SwingLength + 2, l) < lookback) return;
   if(CopyTime(_Symbol, PERIOD_M5, 0, lookback + TL_SwingLength + 2, t) < lookback) return;

   // PRIORITY 1: If Elliott Wave gave us an anchor (= Wave 3 or last impulse leg), use IT
   if(ewHasValidCount && ewLastImpStart > 0 && ewLastImpEnd > 0
      && MathAbs(ewLastImpStart - ewLastImpEnd) >= TL_MinRangePts * _Point)
   {
      double range = MathAbs(ewLastImpEnd - ewLastImpStart);
      tlDir = ewLastImpDir;
      if(ewLastImpDir == +1)
      {
         tlAnchorHi  = ewLastImpEnd;   tlAnchorHiT = ewLastImpEndT;
         tlAnchorLo  = ewLastImpStart; tlAnchorLoT = ewLastImpStartT;
         tlBullPair  = true;
         tlBullOldT  = ewLastImpStartT; tlBullOldP = ewLastImpStart;
         tlBullNewT  = ewLastImpEndT;   tlBullNewP = ewLastImpEnd;
         tlFib100 = ewLastImpStart;
         tlFib50  = ewLastImpEnd - range * 0.500;
         tlFib618 = ewLastImpEnd - range * 0.618;
         tlSetupLong = true;
      }
      else
      {
         tlAnchorHi  = ewLastImpStart; tlAnchorHiT = ewLastImpStartT;
         tlAnchorLo  = ewLastImpEnd;   tlAnchorLoT = ewLastImpEndT;
         tlBearPair  = true;
         tlBearOldT  = ewLastImpStartT; tlBearOldP = ewLastImpStart;
         tlBearNewT  = ewLastImpEndT;   tlBearNewP = ewLastImpEnd;
         tlFib100 = ewLastImpStart;
         tlFib50  = ewLastImpEnd + range * 0.500;
         tlFib618 = ewLastImpEnd + range * 0.618;
         tlSetupLong = false;
      }
      // Setup active = price touched zone within last N bars
      double tol = TL_TolerancePts * _Point;
      double zTop = MathMax(tlFib50, tlFib618);
      double zBot = MathMin(tlFib50, tlFib618);
      for(int i = 0; i <= TL_SetupTouchBars && i < lookback; i++)
         if(h[i] >= zBot - tol && l[i] <= zTop + tol)
         { tlSetupActive = true; tlTouchBarsAgo = i; break; }

      if(ShowSmartTL) DrawSmartTL();
      return;
   }

   // FALLBACK: absolute swing H/L (when Elliott pattern not detected)
   int iH = -1, iL = -1;
   double bestH = -1e18, bestL = 1e18;
   for(int i = TL_SwingLength; i < lookback - TL_SwingLength; i++)
   {
      bool isH = true, isL = true;
      for(int k = 1; k <= TL_SwingLength; k++)
      {
         if(h[i] <= h[i-k] || h[i] <= h[i+k]) isH = false;
         if(l[i] >= l[i-k] || l[i] >= l[i+k]) isL = false;
         if(!isH && !isL) break;
      }
      if(isH && h[i] > bestH) { bestH = h[i]; iH = i; }
      if(isL && l[i] < bestL) { bestL = l[i]; iL = i; }
   }
   if(iH < 0 || iL < 0) return;
   double range = bestH - bestL;
   if(range < TL_MinRangePts * _Point) return;

   tlAnchorHi = bestH; tlAnchorHiT = t[iH];
   tlAnchorLo = bestL; tlAnchorLoT = t[iL];
   int impDir = (iH < iL) ? +1 : -1;
   tlDir = impDir;
   if(impDir == +1)
   {
      tlBullPair = true;
      tlBullOldT = t[iL]; tlBullOldP = bestL;
      tlBullNewT = t[iH]; tlBullNewP = bestH;
      tlFib100 = bestL;
      tlFib50  = bestH - range * 0.500;
      tlFib618 = bestH - range * 0.618;
   }
   else
   {
      tlBearPair = true;
      tlBearOldT = t[iH]; tlBearOldP = bestH;
      tlBearNewT = t[iL]; tlBearNewP = bestL;
      tlFib100 = bestH;
      tlFib50  = bestL + range * 0.500;
      tlFib618 = bestL + range * 0.618;
   }
   double tol = TL_TolerancePts * _Point;
   double zTop = MathMax(tlFib50, tlFib618);
   double zBot = MathMin(tlFib50, tlFib618);
   for(int i = 0; i <= TL_SetupTouchBars && i < lookback; i++)
      if(h[i] >= zBot - tol && l[i] <= zTop + tol)
      { tlSetupActive = true; tlTouchBarsAgo = i; break; }
   tlSetupLong = (impDir == +1);

   if(ShowSmartTL) DrawSmartTL();
}

long TimeToInt(datetime t) { return (long)t; }

void DrawSmartTL()
{
   // Clear all prior TL objects
   GA_DeletePrefix(PRE+"TL_");
   GA_DeletePrefix(PRE+"FIB_");

   long bs = PeriodSeconds(PERIOD_M5);

   //----- Diagonal trend lines: from OLD pivot to NEW pivot + small extension -----
   if(tlBullPair && tlBullOldT > 0 && tlBullNewT > 0 && tlBullNewT > tlBullOldT)
   {
      datetime tEnd = (datetime)((long)tlBullNewT + bs * TL_TrendExtendBars);
      double dt = (double)((long)tlBullNewT - (long)tlBullOldT);
      double slope = (dt > 0) ? (tlBullNewP - tlBullOldP) / dt : 0;
      double endP = tlBullNewP + slope * (double)((long)tEnd - (long)tlBullNewT);
      GA_Trend(PRE+"TL_BULL", tlBullOldT, tlBullOldP, tEnd, endP,
               TL_BullColor, TL_TrendWidth, STYLE_SOLID, false, false);
   }
   if(tlBearPair && tlBearOldT > 0 && tlBearNewT > 0 && tlBearNewT > tlBearOldT)
   {
      datetime tEnd = (datetime)((long)tlBearNewT + bs * TL_TrendExtendBars);
      double dt = (double)((long)tlBearNewT - (long)tlBearOldT);
      double slope = (dt > 0) ? (tlBearNewP - tlBearOldP) / dt : 0;
      double endP = tlBearNewP + slope * (double)((long)tEnd - (long)tlBearNewT);
      GA_Trend(PRE+"TL_BEAR", tlBearOldT, tlBearOldP, tEnd, endP,
               TL_BearColor, TL_TrendWidth, STYLE_SOLID, false, false);
   }

   //----- Fibo levels + Entry zone -----
   if(tlDir == 0 || tlAnchorHi == 0 || tlAnchorLo == 0) return;
   if(!ShowSmartTL_Fibo) return;

   datetime tLeft = (tlAnchorHiT < tlAnchorLoT) ? tlAnchorHiT : tlAnchorLoT;
   if(tLeft == 0) tLeft = iTime(_Symbol, PERIOD_M5, MathMin(50, iBars(_Symbol,PERIOD_M5)-1));
   datetime tRight = (datetime)((long)iTime(_Symbol,PERIOD_M5,0) + bs * TL_FibProjectBars);
   double range = MathAbs(tlAnchorHi - tlAnchorLo);
   if(range <= 0) return;

   string p = PRE+"FIB_";
   color majC = TL_FibMajorColor;
   color entC = TL_FibEntryColor;
   color minC = TL_FibMinorColor;
   color extC = TL_FibExtColor;

   if(tlDir == +1)
   {
      // BUY: 0.0=high, 100=low (retracement down from high)
      double lv0   = tlAnchorHi;
      double lv236 = tlAnchorHi - range * 0.236;
      double lv382 = tlAnchorHi - range * 0.382;
      double lv500 = tlAnchorHi - range * 0.500;
      double lv618 = tlAnchorHi - range * 0.618;
      double lv100 = tlAnchorLo;
      double lv161 = tlAnchorHi + range * 0.618;

      GA_Trend(p+"L000", tLeft, lv0,   tRight, lv0,   majC, 1, STYLE_SOLID);
      GA_Trend(p+"L236", tLeft, lv236, tRight, lv236, minC, 1, STYLE_DOT);
      GA_Trend(p+"L382", tLeft, lv382, tRight, lv382, minC, 1, STYLE_DOT);
      GA_Trend(p+"L500", tLeft, lv500, tRight, lv500, entC, 2, STYLE_SOLID);
      GA_Trend(p+"L618", tLeft, lv618, tRight, lv618, entC, 2, STYLE_SOLID);
      GA_Trend(p+"L100", tLeft, lv100, tRight, lv100, majC, 1, STYLE_SOLID);
      GA_Trend(p+"L161", tLeft, lv161, tRight, lv161, extC, 1, STYLE_DASH);

      GA_Text(p+"T000", tRight, lv0,   "0.0  "  +DoubleToString(lv0,_Digits),   majC, TL_FibLabelSize, ANCHOR_RIGHT);
      GA_Text(p+"T236", tRight, lv236, "23.6  " +DoubleToString(lv236,_Digits), minC, TL_FibLabelSize, ANCHOR_RIGHT);
      GA_Text(p+"T382", tRight, lv382, "38.2  " +DoubleToString(lv382,_Digits), minC, TL_FibLabelSize, ANCHOR_RIGHT);
      GA_Text(p+"T500", tRight, lv500, "50.0  " +DoubleToString(lv500,_Digits), entC, TL_FibLabelSize, ANCHOR_RIGHT);
      GA_Text(p+"T618", tRight, lv618, "61.8  " +DoubleToString(lv618,_Digits), entC, TL_FibLabelSize, ANCHOR_RIGHT);
      GA_Text(p+"T100", tRight, lv100, "100.0  "+DoubleToString(lv100,_Digits), majC, TL_FibLabelSize, ANCHOR_RIGHT);
      GA_Text(p+"T161", tRight, lv161, "161.8  "+DoubleToString(lv161,_Digits), extC, TL_FibLabelSize, ANCHOR_RIGHT);

      // Entry Zone Buy (50 - 61.8)
      GA_Box(p+"ZONE", tLeft, lv500, tRight, lv618, TL_ZoneBuyColor, true, true, 1, STYLE_SOLID);
      datetime tMid = (datetime)(((long)tLeft + (long)tRight)/2);
      GA_Text(p+"ZTXT", tMid, (lv500+lv618)*0.5, "Entry Zone Buy", clrWhite, TL_ZoneLabelSize, ANCHOR_CENTER, "Arial Bold");
   }
   else if(tlDir == -1)
   {
      // SELL: 0.0=low, 100=high (retracement up from low)
      double lv0   = tlAnchorLo;
      double lv236 = tlAnchorLo + range * 0.236;
      double lv382 = tlAnchorLo + range * 0.382;
      double lv500 = tlAnchorLo + range * 0.500;
      double lv618 = tlAnchorLo + range * 0.618;
      double lv100 = tlAnchorHi;
      double lv161 = tlAnchorLo - range * 0.618;

      GA_Trend(p+"L000", tLeft, lv0,   tRight, lv0,   majC, 1, STYLE_SOLID);
      GA_Trend(p+"L236", tLeft, lv236, tRight, lv236, minC, 1, STYLE_DOT);
      GA_Trend(p+"L382", tLeft, lv382, tRight, lv382, minC, 1, STYLE_DOT);
      GA_Trend(p+"L500", tLeft, lv500, tRight, lv500, entC, 2, STYLE_SOLID);
      GA_Trend(p+"L618", tLeft, lv618, tRight, lv618, entC, 2, STYLE_SOLID);
      GA_Trend(p+"L100", tLeft, lv100, tRight, lv100, majC, 1, STYLE_SOLID);
      GA_Trend(p+"L161", tLeft, lv161, tRight, lv161, extC, 1, STYLE_DASH);

      GA_Text(p+"T000", tRight, lv0,   "0.0  "  +DoubleToString(lv0,_Digits),   majC, TL_FibLabelSize, ANCHOR_RIGHT);
      GA_Text(p+"T236", tRight, lv236, "23.6  " +DoubleToString(lv236,_Digits), minC, TL_FibLabelSize, ANCHOR_RIGHT);
      GA_Text(p+"T382", tRight, lv382, "38.2  " +DoubleToString(lv382,_Digits), minC, TL_FibLabelSize, ANCHOR_RIGHT);
      GA_Text(p+"T500", tRight, lv500, "50.0  " +DoubleToString(lv500,_Digits), entC, TL_FibLabelSize, ANCHOR_RIGHT);
      GA_Text(p+"T618", tRight, lv618, "61.8  " +DoubleToString(lv618,_Digits), entC, TL_FibLabelSize, ANCHOR_RIGHT);
      GA_Text(p+"T100", tRight, lv100, "100.0  "+DoubleToString(lv100,_Digits), majC, TL_FibLabelSize, ANCHOR_RIGHT);
      GA_Text(p+"T161", tRight, lv161, "161.8  "+DoubleToString(lv161,_Digits), extC, TL_FibLabelSize, ANCHOR_RIGHT);

      // Entry Zone Sell (50 - 61.8)
      GA_Box(p+"ZONE", tLeft, lv500, tRight, lv618, TL_ZoneSellColor, true, true, 1, STYLE_SOLID);
      datetime tMid = (datetime)(((long)tLeft + (long)tRight)/2);
      GA_Text(p+"ZTXT", tMid, (lv500+lv618)*0.5, "Entry Zone Sell", clrWhite, TL_ZoneLabelSize, ANCHOR_CENTER, "Arial Bold");
   }
}

//============================================================
//  SMART SMC (INLINED)
//============================================================
void DetectSmartSMC(double atrVal)
{
   smcLastBullOB_H=0; smcLastBullOB_L=0;
   smcLastBearOB_H=0; smcLastBearOB_L=0;
   smcLastBullOB_T=0; smcLastBearOB_T=0;
   smcStructDir=0; smcLastBreak=0; smcLastBreakIsCHoCH=false;
   smcLastFVGBull_H=0; smcLastFVGBull_L=0;
   smcLastFVGBear_H=0; smcLastFVGBear_L=0;
   smcPDH=0; smcPDL=0; smcEquilibrium=0;

   // Clear prior SMC visuals before redraw
   GA_DeletePrefix(PRE+"SMC_BULL_OB");
   GA_DeletePrefix(PRE+"SMC_BEAR_OB");
   GA_DeletePrefix(PRE+"SMC_BULL_FVG");
   GA_DeletePrefix(PRE+"SMC_BEAR_FVG");

   int total = iBars(_Symbol, PERIOD_M5);
   int need  = MathMax(SMC_StructLookback, MathMax(SMC_FVG_Lookback, SMC_PD_Lookback)) + 10;
   if(total < need) return;

   double o[], h[], l[], c[];
   datetime t[];
   ArraySetAsSeries(o,true); ArraySetAsSeries(h,true); ArraySetAsSeries(l,true);
   ArraySetAsSeries(c,true); ArraySetAsSeries(t,true);
   if(CopyOpen (_Symbol, PERIOD_M5, 0, need, o) < need) return;
   if(CopyHigh (_Symbol, PERIOD_M5, 0, need, h) < need) return;
   if(CopyLow  (_Symbol, PERIOD_M5, 0, need, l) < need) return;
   if(CopyClose(_Symbol, PERIOD_M5, 0, need, c) < need) return;
   if(CopyTime (_Symbol, PERIOD_M5, 0, need, t) < need) return;

   //------ Structure swings ------
   double shP[], slP[];
   datetime shT[], slT[];
   int shI[], slI[];
   for(int i = SMC_SwingLen; i < SMC_StructLookback - SMC_SwingLen; i++)
   {
      bool isH=true, isL=true;
      for(int k=1;k<=SMC_SwingLen;k++)
      { if(h[i]<=h[i-k]||h[i]<=h[i+k]) isH=false; if(l[i]>=l[i-k]||l[i]>=l[i+k]) isL=false; if(!isH&&!isL) break; }
      if(isH){ int n=ArraySize(shP); ArrayResize(shP,n+1); ArrayResize(shT,n+1); ArrayResize(shI,n+1);
                shP[n]=h[i]; shT[n]=t[i]; shI[n]=i; }
      if(isL){ int n=ArraySize(slP); ArrayResize(slP,n+1); ArrayResize(slT,n+1); ArrayResize(slI,n+1);
                slP[n]=l[i]; slT[n]=t[i]; slI[n]=i; }
   }

   // Trend from most recent 2 swing highs
   if(ArraySize(shP) >= 2) smcStructDir = (shP[0] > shP[1]) ? +1 : -1;

   // Draw BOS / CHoCH structure lines
   DrawSMC_Structure(shP, shT, shI, ArraySize(shP), slP, slT, slI, ArraySize(slP));

   // Draw Elliott Wave labels (1,2,3,4,5,A,B,C)
   if(ShowWaveLabels)
      DrawWaveLabels(shP, shT, shI, ArraySize(shP), slP, slT, slI, ArraySize(slP));

   // Determine last BOS/CHoCH
   if(ArraySize(shP) >= 2 && ArraySize(slP) >= 2)
   {
      bool newHH = (shP[0] > shP[1]);
      bool newLL = (slP[0] < slP[1]);
      // Pick most recent event (smaller index = more recent)
      int hEventIdx = (ArraySize(shP)>0) ? shI[0] : 999999;
      int lEventIdx = (ArraySize(slP)>0) ? slI[0] : 999999;
      if(hEventIdx < lEventIdx)
      {
         // High event most recent
         if(newHH) { smcLastBreak = +1; smcLastBreakIsCHoCH = (smcStructDir < 0); }
         else      { smcLastBreak = -1; smcLastBreakIsCHoCH = (smcStructDir > 0); }
      }
      else
      {
         if(newLL) { smcLastBreak = -1; smcLastBreakIsCHoCH = (smcStructDir > 0); }
         else      { smcLastBreak = +1; smcLastBreakIsCHoCH = (smcStructDir < 0); }
      }
   }

   //------ Order Blocks (multiple) ------
   double minMove = atrVal * SMC_OB_DispATR;
   int bullCount = 0, bearCount = 0;
   for(int i = SMC_OB_Pivot; i < SMC_StructLookback - SMC_OB_Pivot; i++)
   {
      // bullish OB: swing low + bullish displacement after
      if(bullCount < SMC_OB_MaxBoxes)
      {
         bool swL=true;
         for(int k=1;k<=SMC_OB_Pivot;k++) if(l[i]>=l[i-k]||l[i]>l[i+k]) { swL=false; break; }
         if(swL)
         {
            int end = MathMax(0, i - SMC_OB_Confirm);
            for(int j = i-1; j >= end; j--)
               if(h[j] - l[i] >= minMove && c[j] > h[i])
               {
                  int base = i;
                  double bestLow = l[i];
                  int w1 = MathMax(0, i - SMC_OB_BaseWindow), w2 = MathMin(i + SMC_OB_BaseWindow, total-1);
                  for(int b = w1; b <= w2; b++)
                     if(c[b] <= o[b] && l[b] < bestLow) { bestLow = l[b]; base = b; }
                  double obL = l[base], obH = MathMax(o[base], c[base]);
                  bool inv = false;
                  for(int x = base-1; x >= 0; x--) if(c[x] < obL) { inv = true; break; }
                  if(!inv)
                  {
                     // Store first (most recent) as the "last" reference for entry logic
                     if(smcLastBullOB_H == 0)
                     { smcLastBullOB_H = obH; smcLastBullOB_L = obL; smcLastBullOB_T = t[base]; }
                     if(ShowSMC_OB)
                        DrawSMC_OB("BULL_OB_"+IntegerToString(bullCount), t[base], obH, obL, SMC_BullOBColor);
                     bullCount++;
                  }
                  break;
               }
         }
      }
      // bearish OB
      if(bearCount < SMC_OB_MaxBoxes)
      {
         bool swH=true;
         for(int k=1;k<=SMC_OB_Pivot;k++) if(h[i]<=h[i-k]||h[i]<h[i+k]) { swH=false; break; }
         if(swH)
         {
            int end = MathMax(0, i - SMC_OB_Confirm);
            for(int j = i-1; j >= end; j--)
               if(h[i] - l[j] >= minMove && c[j] < l[i])
               {
                  int base = i;
                  double bestHigh = h[i];
                  int w1 = MathMax(0, i - SMC_OB_BaseWindow), w2 = MathMin(i + SMC_OB_BaseWindow, total-1);
                  for(int b = w1; b <= w2; b++)
                     if(c[b] >= o[b] && h[b] > bestHigh) { bestHigh = h[b]; base = b; }
                  double obH = h[base], obL = MathMin(o[base], c[base]);
                  bool inv = false;
                  for(int x = base-1; x >= 0; x--) if(c[x] > obH) { inv = true; break; }
                  if(!inv)
                  {
                     if(smcLastBearOB_H == 0)
                     { smcLastBearOB_H = obH; smcLastBearOB_L = obL; smcLastBearOB_T = t[base]; }
                     if(ShowSMC_OB)
                        DrawSMC_OB("BEAR_OB_"+IntegerToString(bearCount), t[base], obH, obL, SMC_BearOBColor);
                     bearCount++;
                  }
                  break;
               }
         }
      }
      if(bullCount >= SMC_OB_MaxBoxes && bearCount >= SMC_OB_MaxBoxes) break;
   }

   //------ FVG (3-candle pattern, multiple) ------
   int fvgLB = MathMin(SMC_FVG_Lookback, total - 3);
   int fvgBullCount = 0, fvgBearCount = 0;
   for(int i = 1; i < fvgLB; i++)
   {
      // Bullish FVG: high[i+1] < low[i-1]
      if(fvgBullCount < SMC_FVG_MaxBoxes && h[i+1] < l[i-1])
      {
         double gH = l[i-1], gL = h[i+1];
         bool filled = false;
         for(int j = i-1; j >= 0; j--) if(l[j] <= gL) { filled = true; break; }
         if(!filled)
         {
            if(smcLastFVGBull_H == 0)
            { smcLastFVGBull_H = gH; smcLastFVGBull_L = gL; }
            if(ShowSMC_FVG)
               DrawSMC_FVG("BULL_FVG_"+IntegerToString(fvgBullCount), t[i+1], gH, gL, SMC_BullFVGColor);
            fvgBullCount++;
         }
      }
      // Bearish FVG: low[i+1] > high[i-1]
      if(fvgBearCount < SMC_FVG_MaxBoxes && l[i+1] > h[i-1])
      {
         double gH = l[i+1], gL = h[i-1];
         bool filled = false;
         for(int j = i-1; j >= 0; j--) if(h[j] >= gH) { filled = true; break; }
         if(!filled)
         {
            if(smcLastFVGBear_H == 0)
            { smcLastFVGBear_H = gH; smcLastFVGBear_L = gL; }
            if(ShowSMC_FVG)
               DrawSMC_FVG("BEAR_FVG_"+IntegerToString(fvgBearCount), t[i+1], gH, gL, SMC_BearFVGColor);
            fvgBearCount++;
         }
      }
      if(fvgBullCount >= SMC_FVG_MaxBoxes && fvgBearCount >= SMC_FVG_MaxBoxes) break;
   }

   //------ PDH / PDL / Equilibrium ------
   int pdLB = MathMin(SMC_PD_Lookback, total);
   int iH = ArrayMaximum(h, 0, pdLB);
   int iL = ArrayMinimum(l, 0, pdLB);
   if(iH >= 0 && iL >= 0)
   {
      smcPDH = h[iH]; smcPDL = l[iL];
      smcEquilibrium = smcPDL + (smcPDH - smcPDL) * 0.5;
      if(ShowSMC_PD) DrawSMC_PD();
   }

   //------ LIQUIDITY SWEEP + RETEST ARMING ------
   sweepPdhActive = false; sweepPdlActive = false;
   if(UseSweepReversal && smcPDH > 0 && smcPDL > 0)
   {
      int sweepLB = MathMin(Sweep_Lookback, total - 2);
      // PDH sweep: wick break above PDH but candle close BELOW PDH (failed breakout)
      for(int i = 1; i <= sweepLB; i++)
      {
         if(h[i] > smcPDH && c[i] < smcPDH)
         {
            // Confirm bearish CHoCH/BOS happened AFTER sweep (smaller index = newer = after this bar)
            // smcLastBreak == -1 means most recent break is bearish
            if(smcLastBreak == -1 && i <= Sweep_ValidBars)
            {
               sweepPdhActive = true;
               sweepPdhT      = t[i];
               sweepPdhLevel  = smcPDH;
               // Draw sweep marker
               GA_Text(PRE+"SMC_SWEEP_PDH", t[i], h[i] + PipsToPrice(3),
                       "SWEEP", clrYellow, 9, ANCHOR_LOWER, "Arial Bold");
               // Draw retest zone box around PDH
               datetime tNow = iTime(_Symbol, PERIOD_M5, 0);
               datetime tEnd = (datetime)((long)tNow + PeriodSeconds(PERIOD_M5) * 20);
               double pad = PipsToPrice(Sweep_RetestPips);
               GA_Box(PRE+"SMC_RETEST_PDH", t[i], smcPDH + pad, tEnd, smcPDH - pad,
                      C'180,30,30', true, true, 1, STYLE_DOT);
               GA_Text(PRE+"SMC_RETEST_PDH_T", (datetime)(((long)t[i] + (long)tEnd)/2), smcPDH,
                       "Retest SELL Zone", clrWhite, 9, ANCHOR_CENTER, "Arial Bold");
            }
            break;
         }
      }
      // PDL sweep: wick break below PDL but candle close ABOVE PDL (failed breakdown)
      for(int i = 1; i <= sweepLB; i++)
      {
         if(l[i] < smcPDL && c[i] > smcPDL)
         {
            if(smcLastBreak == +1 && i <= Sweep_ValidBars)
            {
               sweepPdlActive = true;
               sweepPdlT      = t[i];
               sweepPdlLevel  = smcPDL;
               GA_Text(PRE+"SMC_SWEEP_PDL", t[i], l[i] - PipsToPrice(3),
                       "SWEEP", clrYellow, 9, ANCHOR_UPPER, "Arial Bold");
               datetime tNow = iTime(_Symbol, PERIOD_M5, 0);
               datetime tEnd = (datetime)((long)tNow + PeriodSeconds(PERIOD_M5) * 20);
               double pad = PipsToPrice(Sweep_RetestPips);
               GA_Box(PRE+"SMC_RETEST_PDL", t[i], smcPDL + pad, tEnd, smcPDL - pad,
                      C'40,150,90', true, true, 1, STYLE_DOT);
               GA_Text(PRE+"SMC_RETEST_PDL_T", (datetime)(((long)t[i] + (long)tEnd)/2), smcPDL,
                       "Retest BUY Zone", clrWhite, 9, ANCHOR_CENTER, "Arial Bold");
            }
            break;
         }
      }
   }
   // Cleanup retest visuals when not armed
   if(!sweepPdhActive)
   { GA_DeletePrefix(PRE+"SMC_SWEEP_PDH"); GA_DeletePrefix(PRE+"SMC_RETEST_PDH"); }
   if(!sweepPdlActive)
   { GA_DeletePrefix(PRE+"SMC_SWEEP_PDL"); GA_DeletePrefix(PRE+"SMC_RETEST_PDL"); }
}

void DrawSMC_OB(string tag, datetime tStart, double zH, double zL, color c)
{
   string nm = PRE + "SMC_" + tag;
   datetime tEnd = iTime(_Symbol, PERIOD_M5, 0) + PeriodSeconds(PERIOD_M5) * 30;
   GA_Box(nm, tStart, zH, tEnd, zL, c, true, true, 1, STYLE_SOLID);
   string lbl = (StringFind(tag,"BULL")>=0) ? "Bullish OB" : "Bearish OB";
   datetime tMid = (datetime)(((long)tStart + (long)tEnd)/2);
   GA_Text(nm+"_T", tMid, (zH+zL)*0.5, lbl, clrBlack, SMC_BoxLabelSize, ANCHOR_CENTER, "Arial Bold");
}
void DrawSMC_FVG(string tag, datetime tStart, double zH, double zL, color c)
{
   string nm = PRE + "SMC_" + tag;
   datetime tEnd = iTime(_Symbol, PERIOD_M5, 0) + PeriodSeconds(PERIOD_M5) * 20;
   GA_Box(nm, tStart, zH, tEnd, zL, c, true, true, 1, STYLE_SOLID);
   datetime tMid = (datetime)(((long)tStart + (long)tEnd)/2);
   GA_Text(nm+"_T", tMid, (zH+zL)*0.5, "FVG", clrWhite, 8, ANCHOR_CENTER, "Arial Bold");
}
void DrawSMC_PD()
{
   GA_DeletePrefix(PRE+"SMC_PD");
   GA_DeletePrefix(PRE+"SMC_EQ");
   datetime tNow = iTime(_Symbol, PERIOD_M5, 0);
   long bs = PeriodSeconds(PERIOD_M5);
   datetime tFrom = (datetime)((long)tNow - bs * MathMin(SMC_PD_Lookback, 80));
   datetime tR    = (datetime)((long)tNow + bs * 30);

   if(smcPDH > 0)
   {
      GA_Trend(PRE+"SMC_PDH", tFrom, smcPDH, tR, smcPDH, clrOrange, 1, STYLE_DASH);
      GA_Text(PRE+"SMC_PDH_T", tR, smcPDH, "PDH  "+DoubleToString(smcPDH,_Digits), clrOrange, 9, ANCHOR_LEFT);
   }
   if(smcPDL > 0)
   {
      GA_Trend(PRE+"SMC_PDL", tFrom, smcPDL, tR, smcPDL, clrOrange, 1, STYLE_DASH);
      GA_Text(PRE+"SMC_PDL_T", tR, smcPDL, "PDL  "+DoubleToString(smcPDL,_Digits), clrOrange, 9, ANCHOR_LEFT);
   }
   if(smcEquilibrium > 0)
   {
      GA_Trend(PRE+"SMC_EQ", tFrom, smcEquilibrium, tR, smcEquilibrium, clrSilver, 1, STYLE_DOT);
      GA_Text(PRE+"SMC_EQ_T", tR, smcEquilibrium, "Equilibrium", clrSilver, 9, ANCHOR_LEFT);
   }
}

//============================================================
//  SMC STRUCTURE — BOS / CHoCH lines
//============================================================
void DrawSMC_Structure(double &shP[], datetime &shT[], int &shI[], int nH,
                       double &slP[], datetime &slT[], int &slI[], int nL)
{
   GA_DeletePrefix(PRE+"SMC_STR_");
   if(!ShowSMC_BOS && !ShowSMC_CHoCH) return;

   bool bullTrend = (nH >= 2) ? (shP[0] > shP[1]) : true;
   int maxMarks = 6;

   // Highs: each consecutive pair
   int limH = MathMin(nH - 1, maxMarks);
   for(int i = 0; i < limH; i++)
   {
      bool higherHigh = shP[i] > shP[i+1];
      string lbl; color clr;
      if(higherHigh)
      {
         bool choch = !bullTrend;
         lbl = choch ? "CHoCH" : "BOS";
         clr = choch ? SMC_CHoCH_BullColor : SMC_BOS_BullColor;
         if((choch && ShowSMC_CHoCH) || (!choch && ShowSMC_BOS))
         {
            string nm = PRE+"SMC_STR_H"+IntegerToString(i);
            GA_Trend(nm, shT[i+1], shP[i+1], shT[i], shP[i+1], clr, SMC_StructWidth, STYLE_SOLID);
            GA_Text(nm+"_T", shT[i], shP[i+1], lbl, clr, SMC_StructLabelSize, ANCHOR_LEFT_LOWER, "Arial Bold");
         }
      }
      else
      {
         bool choch = bullTrend;
         lbl = choch ? "CHoCH" : "BOS";
         clr = choch ? SMC_CHoCH_BearColor : SMC_BOS_BearColor;
         if((choch && ShowSMC_CHoCH) || (!choch && ShowSMC_BOS))
         {
            string nm = PRE+"SMC_STR_H"+IntegerToString(i);
            GA_Trend(nm, shT[i+1], shP[i+1], shT[i], shP[i+1], clr, SMC_StructWidth, STYLE_SOLID);
            GA_Text(nm+"_T", shT[i], shP[i+1], lbl, clr, SMC_StructLabelSize, ANCHOR_LEFT_LOWER, "Arial Bold");
         }
      }
   }
   // Lows
   int limL = MathMin(nL - 1, maxMarks);
   for(int i = 0; i < limL; i++)
   {
      bool lowerLow = slP[i] < slP[i+1];
      string lbl; color clr;
      if(lowerLow)
      {
         bool choch = bullTrend;
         lbl = choch ? "CHoCH" : "BOS";
         clr = choch ? SMC_CHoCH_BearColor : SMC_BOS_BearColor;
         if((choch && ShowSMC_CHoCH) || (!choch && ShowSMC_BOS))
         {
            string nm = PRE+"SMC_STR_L"+IntegerToString(i);
            GA_Trend(nm, slT[i+1], slP[i+1], slT[i], slP[i+1], clr, SMC_StructWidth, STYLE_SOLID);
            GA_Text(nm+"_T", slT[i], slP[i+1], lbl, clr, SMC_StructLabelSize, ANCHOR_LEFT_UPPER, "Arial Bold");
         }
      }
      else
      {
         bool choch = !bullTrend;
         lbl = choch ? "CHoCH" : "BOS";
         clr = choch ? SMC_CHoCH_BullColor : SMC_BOS_BullColor;
         if((choch && ShowSMC_CHoCH) || (!choch && ShowSMC_BOS))
         {
            string nm = PRE+"SMC_STR_L"+IntegerToString(i);
            GA_Trend(nm, slT[i+1], slP[i+1], slT[i], slP[i+1], clr, SMC_StructWidth, STYLE_SOLID);
            GA_Text(nm+"_T", slT[i], slP[i+1], lbl, clr, SMC_StructLabelSize, ANCHOR_LEFT_UPPER, "Arial Bold");
         }
      }
   }
}

//============================================================
//  ELLIOTT WAVE DETECTOR — pure rules
//
//  Mandatory:
//    1) Wave 2 < 100% retrace of Wave 1
//    2) Wave 3 NOT shortest among W1, W3, W5
//    3) Wave 4 must NOT overlap Wave 1 territory
//
//  Output:
//    - Up to 2 completed 8-wave cycles labelled (1..5,A,B,C)
//    - Wave Line zigzag through all labelled pivots
//    - ewLastImpStart / End / Dir / T = anchors for Fib drawing
//      (= the just-completed wave that current price retracing)
//============================================================

// helper: validate 5-wave impulse sequence (5 pivots with alternating direction)
bool EW_ValidImpulse(double &p[], int &dir[], int s)
{
   // s..s+4 = the 5 pivots forming W1..W5
   // alternating direction enforced
   int d0 = dir[s];
   for(int k=1;k<5;k++) if(dir[s+k] != ((k%2==0) ? d0 : -d0)) return false;

   double w1Start = p[s];   // start of W1 (before W1)... actually we need 6 points (start + 5 ends)
   // We'll treat: index s = end-of-W0 (= start of W1)
   //             s+1 = end of W1
   //             s+2 = end of W2
   //             s+3 = end of W3
   //             s+4 = end of W4
   //             s+5 = end of W5
   if(s+5 >= ArraySize(p)) return false;

   double W1s=p[s],   W1e=p[s+1];
   double W2e=p[s+2], W3e=p[s+3], W4e=p[s+4], W5e=p[s+5];

   double W1len = MathAbs(W1e - W1s);
   double W3len = MathAbs(W3e - W2e);
   double W5len = MathAbs(W5e - W4e);

   if(d0 == +1)
   {
      // Up impulse: highs higher, lows higher
      // Rule 1: W2 not retrace 100% of W1 → W2e > W1s
      if(W2e <= W1s) return false;
      // Rule 3: W4 not overlap W1 territory → W4e > W1e
      if(W4e <= W1e) return false;
      // Rule 2: W3 not shortest
      if(W3len < W1len && W3len < W5len) return false;
      // W3 must close above W1 high (true impulse continuation)
      if(W3e <= W1e) return false;
      // W5 must close above W3 high (or near; allow equal for truncated 5th)
      if(W5e <= W3e * 0.999) return false;
   }
   else
   {
      if(W2e >= W1s) return false;
      if(W4e >= W1e) return false;
      if(W3len < W1len && W3len < W5len) return false;
      if(W3e >= W1e) return false;
      if(W5e >= W3e * 1.001) return false;
   }
   return true;
}

// helper: validate ABC corrective (3 pivots after impulse end)
bool EW_ValidCorrection(double &p[], int &dir[], int s, int impDir)
{
   // s = index of impulse end (=W5e). s+1=A, s+2=B, s+3=C
   if(s+3 >= ArraySize(p)) return false;
   if(dir[s+1] != -impDir) return false;
   if(dir[s+2] != +impDir) return false;
   if(dir[s+3] != -impDir) return false;
   double W5e=p[s], A=p[s+1], B=p[s+2], C=p[s+3];
   if(impDir == +1)
   {
      if(A >= W5e) return false;             // A goes down
      if(B <= A)   return false;             // B retraces up
      if(B > W5e * 1.05) return false;        // B usually < W5e (allow irregular flat)
      if(C >= A)   return false;             // C breaks A (zigzag) OR ~equal (flat) — allow some tol
   }
   else
   {
      if(A <= W5e) return false;
      if(B >= A)   return false;
      if(B < W5e * 0.95) return false;
      if(C <= A)   return false;
   }
   return true;
}

void DrawWaveLabels(double &shP[], datetime &shT[], int &shI[], int nH,
                    double &slP[], datetime &slT[], int &slI[], int nL)
{
   GA_DeletePrefix(PRE+"WAVE_");
   ewHasValidCount = false;
   ewLastImpStart = 0; ewLastImpEnd = 0; ewLastImpDir = 0;

   int total = nH + nL;
   if(total < 6) return;

   // Build chronological alternating-extreme pivot list
   double  cP[];   datetime cT[];   int cI[];   int cDir[];
   ArrayResize(cP, total); ArrayResize(cT, total);
   ArrayResize(cI, total); ArrayResize(cDir, total);
   int n = 0;
   for(int i=0; i<nH; i++) { cP[n]=shP[i]; cT[n]=shT[i]; cI[n]=shI[i]; cDir[n]=+1; n++; }
   for(int i=0; i<nL; i++) { cP[n]=slP[i]; cT[n]=slT[i]; cI[n]=slI[i]; cDir[n]=-1; n++; }
   // Sort newest first (smaller idx first since series)
   for(int a=0; a<n-1; a++)
      for(int b=a+1; b<n; b++)
         if(cI[b] < cI[a])
         {
            double td=cP[a]; cP[a]=cP[b]; cP[b]=td;
            datetime tt=cT[a]; cT[a]=cT[b]; cT[b]=tt;
            int ti=cI[a]; cI[a]=cI[b]; cI[b]=ti;
            int dd=cDir[a]; cDir[a]=cDir[b]; cDir[b]=dd;
         }

   // Reverse to chronological (oldest first)
   double  oP[]; datetime oT[]; int oDir[];
   ArrayResize(oP, n); ArrayResize(oT, n); ArrayResize(oDir, n);
   for(int i=0; i<n; i++)
   { oP[i] = cP[n-1-i]; oT[i] = cT[n-1-i]; oDir[i] = cDir[n-1-i]; }

   // Filter consecutive same-direction (keep most extreme)
   double  fP[]; datetime fT[]; int fDir[];
   ArrayResize(fP, n); ArrayResize(fT, n); ArrayResize(fDir, n);
   int m = 0;
   for(int i=0; i<n; i++)
   {
      if(m == 0) { fP[m]=oP[i]; fT[m]=oT[i]; fDir[m]=oDir[i]; m++; continue; }
      if(oDir[i] == fDir[m-1])
      {
         bool replace = (oDir[i]==+1) ? (oP[i] > fP[m-1]) : (oP[i] < fP[m-1]);
         if(replace) { fP[m-1]=oP[i]; fT[m-1]=oT[i]; }
      }
      else { fP[m]=oP[i]; fT[m]=oT[i]; fDir[m]=oDir[i]; m++; }
   }
   ArrayResize(fP, m); ArrayResize(fT, m); ArrayResize(fDir, m);
   if(m < 6) return;

   // Scan from newest back to find valid Elliott impulses + corrections
   // Save up to 2 completed cycles (8 labelled pivots each)
   int cycleStart[2];   // start index in f[] for each cycle's W1 START
   int cyclesFound = 0;

   // try every possible W1 start (need 6 points for impulse; 9 total for full 1-5+ABC)
   for(int s = m - 9; s >= 0 && cyclesFound < 2; s--)
   {
      if(EW_ValidImpulse(fP, fDir, s) && EW_ValidCorrection(fP, fDir, s+5, fDir[s]))
      {
         cycleStart[cyclesFound] = s;
         cyclesFound++;
         s -= 8;   // skip past this cycle to find an earlier one
      }
   }

   if(cyclesFound == 0)
   {
      // Fallback: try just impulse (5 waves) without ABC
      for(int s = m - 6; s >= 0; s--)
      {
         if(EW_ValidImpulse(fP, fDir, s))
         {
            cycleStart[0] = s;
            cyclesFound = 1;
            // For Fib anchoring, mark last impulse leg
            ewLastImpStart  = fP[s];   ewLastImpStartT = fT[s];
            ewLastImpEnd    = fP[s+1]; ewLastImpEndT   = fT[s+1];
            ewLastImpDir    = fDir[s];
            ewHasValidCount = true;
            break;
         }
      }
   }
   else
   {
      // Use most recent (smallest cyclesFound idx... actually we scan newest first so cycleStart[0] = newest)
      int s0 = cycleStart[0];
      // The most-recent COMPLETED single wave to use as Fib anchor:
      // If correction A-C has fully formed, anchor on Wave 5 (last impulse leg)
      // This is what "previous wave for retracement" usually means after impulse completes.
      // If price now starting new cycle, retraces wave C
      // Default: anchor on the very last completed wave segment (s0+7 → s0+8)
      // But for clarity, anchor on biggest impulse leg (W3) for confluence
      // Use W3 (s0+2 → s0+3) as anchor — biggest, most reliable
      ewLastImpStart  = fP[s0+2];  ewLastImpStartT = fT[s0+2];
      ewLastImpEnd    = fP[s0+3];  ewLastImpEndT   = fT[s0+3];
      ewLastImpDir    = fDir[s0+2] == 0 ? fDir[s0] : fDir[s0];
      ewHasValidCount = true;
   }

   // Draw labels + zigzag for each cycle found
   string labels[8] = {"1","2","3","4","5","A","B","C"};
   for(int cy=0; cy<cyclesFound; cy++)
   {
      int s = cycleStart[cy];
      int maxK = (s+8 < m) ? 8 : (m - s - 1);
      // Draw start of W1 as anchor (no label, just origin point for zigzag)
      double prevP = fP[s];
      datetime prevT = fT[s];
      for(int k=0; k<maxK; k++)
      {
         int j = s + 1 + k;
         double price = fP[j];
         datetime tm  = fT[j];
         int     d    = fDir[j];

         // Wave label
         string lbl = labels[k];
         color clr;
         if(k < 5) clr = (d==+1) ? clrYellow : clrAqua;     // impulse 1-5: yellow/aqua
         else      clr = (d==+1) ? clrOrange : clrLime;     // correction A-C: orange/lime
         double off = PipsToPrice(WaveLabelOffset) * (d==+1 ? 1 : -1);
         ENUM_ANCHOR_POINT ach = (d==+1) ? ANCHOR_LOWER : ANCHOR_UPPER;
         string nm = StringFormat("%sWAVE_LBL_C%d_%d", PRE, cy, k);
         GA_Text(nm, tm, price + off, lbl, clr, WaveLabelFontSize, ach, "Arial Bold");

         // Wave zigzag line (segment from prev pivot to this one)
         if(ShowWaveLine)
         {
            string ln = StringFormat("%sWAVE_LN_C%d_%d", PRE, cy, k);
            GA_Trend(ln, prevT, prevP, tm, price,
                     WaveLineColor, WaveLineWidth, STYLE_SOLID, false, false);
         }
         prevP = price; prevT = tm;
      }
   }
}

//============================================================
//  PRICE ACTION
//============================================================
bool IsPinBarBull(int s=1)
{
   double o=iOpen(_Symbol,PERIOD_M5,s), h=iHigh(_Symbol,PERIOD_M5,s),
          l=iLow(_Symbol,PERIOD_M5,s),  c=iClose(_Symbol,PERIOD_M5,s);
   double body=MathAbs(c-o); if(body==0) return false;
   double lw=MathMin(o,c)-l, uw=h-MathMax(o,c);
   return (lw >= body*2.0 && uw <= body*0.5);
}
bool IsPinBarBear(int s=1)
{
   double o=iOpen(_Symbol,PERIOD_M5,s), h=iHigh(_Symbol,PERIOD_M5,s),
          l=iLow(_Symbol,PERIOD_M5,s),  c=iClose(_Symbol,PERIOD_M5,s);
   double body=MathAbs(c-o); if(body==0) return false;
   double uw=h-MathMax(o,c), lw=MathMin(o,c)-l;
   return (uw >= body*2.0 && lw <= body*0.5);
}
bool IsBullEngulf(int s=1)
{
   double o1=iOpen(_Symbol,PERIOD_M5,s),   c1=iClose(_Symbol,PERIOD_M5,s);
   double o2=iOpen(_Symbol,PERIOD_M5,s+1), c2=iClose(_Symbol,PERIOD_M5,s+1);
   return (c1>o1 && c2<o2 && c1>o2 && o1<c2);
}
bool IsBearEngulf(int s=1)
{
   double o1=iOpen(_Symbol,PERIOD_M5,s),   c1=iClose(_Symbol,PERIOD_M5,s);
   double o2=iOpen(_Symbol,PERIOD_M5,s+1), c2=iClose(_Symbol,PERIOD_M5,s+1);
   return (c1<o1 && c2>o2 && c1<o2 && o1>c2);
}

//============================================================
//  CONFLUENCE — 10 LOGICS
//  1.EMA  2.RSI  3.Stoch  4.MACD  5.PA
//  6.SmartTL direction  7.SmartTL Fib zone touch
//  8.SMC trend dir (struct)  9.SMC OB touch  10.SMC FVG touch
//============================================================
int ConfluenceScore(bool isLong, double ef, double em, double es,
                    double rsi, double sK, double sD, double mM, double mS,
                    double bid, double ask)
{
   int s = 0;
   // 1 EMA
   if(isLong  && ef > em && em > es) s++;
   if(!isLong && ef < em && em < es) s++;
   // 2 RSI
   if(isLong  && rsi > 35 && rsi < 65) s++;
   if(!isLong && rsi > 35 && rsi < 65) s++;
   // 3 Stoch
   if(isLong  && ((sK > sD && sK < 80) || sK < 20)) s++;
   if(!isLong && ((sK < sD && sK > 20) || sK > 80)) s++;
   // 4 MACD
   if(isLong  && mM > mS) s++;
   if(!isLong && mM < mS) s++;
   // 5 PA
   if(isLong  && (IsPinBarBull() || IsBullEngulf())) s++;
   if(!isLong && (IsPinBarBear() || IsBearEngulf())) s++;
   // 6 SmartTL direction
   if(isLong  && tlDir == +1) s++;
   if(!isLong && tlDir == -1) s++;
   // 7 SmartTL Fib zone touch (current price inside 50-61.8)
   if(tlSetupActive && tlFib50 > 0)
   {
      double zT = MathMax(tlFib50, tlFib618), zB = MathMin(tlFib50, tlFib618);
      double tol = TL_TolerancePts * _Point;
      if(isLong  && tlSetupLong  && bid >= zB-tol && bid <= zT+tol) s++;
      if(!isLong && !tlSetupLong && ask >= zB-tol && ask <= zT+tol) s++;
   }
   // 8 SMC structure
   if(isLong  && smcStructDir == +1) s++;
   if(!isLong && smcStructDir == -1) s++;
   // 9 SMC OB touch
   double obBuf = PipsToPrice(5);
   if(isLong && smcLastBullOB_H > 0 &&
      bid >= smcLastBullOB_L - obBuf && bid <= smcLastBullOB_H + obBuf) s++;
   if(!isLong && smcLastBearOB_H > 0 &&
      ask >= smcLastBearOB_L - obBuf && ask <= smcLastBearOB_H + obBuf) s++;
   // 10 SMC FVG touch
   if(isLong && smcLastFVGBull_H > 0 &&
      bid >= smcLastFVGBull_L - obBuf && bid <= smcLastFVGBull_H + obBuf) s++;
   if(!isLong && smcLastFVGBear_H > 0 &&
      ask >= smcLastFVGBear_L - obBuf && ask <= smcLastFVGBear_H + obBuf) s++;
   return s;
}

//============================================================
//  SL CALCULATOR  (based on swing / OB / Fib 100)
//============================================================
double CalcSL_Long(double entry)
{
   double buf = PipsToPrice(SL_Buffer_Pips);
   double cap = PipsToPrice(MaxSL_Pips);
   double refs[3];
   refs[0] = (tlFib100 > 0 && tlDir == +1) ? tlFib100 - buf : 0;
   refs[1] = (smcLastBullOB_L > 0) ? smcLastBullOB_L - buf : 0;
   refs[2] = entry - cap;
   double sl = entry - cap;
   for(int i=0;i<3;i++) if(refs[i] > 0 && refs[i] > sl && refs[i] < entry) sl = refs[i];
   if(entry - sl > cap) sl = entry - cap;
   return NormalizeDouble(sl, _Digits);
}
double CalcSL_Short(double entry)
{
   double buf = PipsToPrice(SL_Buffer_Pips);
   double cap = PipsToPrice(MaxSL_Pips);
   double refs[3];
   refs[0] = (tlFib100 > 0 && tlDir == -1) ? tlFib100 + buf : 1e18;
   refs[1] = (smcLastBearOB_H > 0) ? smcLastBearOB_H + buf : 1e18;
   refs[2] = entry + cap;
   double sl = entry + cap;
   for(int i=0;i<3;i++) if(refs[i] < 1e18 && refs[i] < sl && refs[i] > entry) sl = refs[i];
   if(sl - entry > cap) sl = entry + cap;
   return NormalizeDouble(sl, _Digits);
}

//============================================================
//  SESSION + BOTTOM INFO BOX  (candle countdown, spread, ATR)
//============================================================
string GetSession(datetime t)
{
   MqlDateTime dt; TimeToStruct(t, dt);
   int h = dt.hour;
   if(h >= 0  && h < 7)  return "ASIA";
   if(h >= 7  && h < 12) return "LONDON";
   if(h >= 12 && h < 17) return "LONDON/NY";
   if(h >= 17 && h < 21) return "NEW YORK";
   return "LATE NY";
}

void DrawBottomInfo()
{
   if(!ShowCandleTimer) return;
   datetime tNow = TimeCurrent();
   int barSec = PeriodSeconds(PERIOD_M5);
   int nextSec = (int)(barSec - ((long)tNow % barSec));
   int mm = nextSec / 60, ss = nextSec % 60;
   string countdown = StringFormat("%02d:%02d", mm, ss);
   color cdC = (nextSec < 30) ? clrTomato : (nextSec < 90) ? clrOrange : clrLimeGreen;

   // Background panel bottom-left
   string bp = PRE+"BINFO_PANEL";
   if(ObjectFind(0,bp)<0) ObjectCreate(0,bp,OBJ_RECTANGLE_LABEL,0,0,0);
   ObjectSetInteger(0,bp,OBJPROP_CORNER,CORNER_LEFT_LOWER);
   ObjectSetInteger(0,bp,OBJPROP_XDISTANCE,10);
   ObjectSetInteger(0,bp,OBJPROP_YDISTANCE,10);
   ObjectSetInteger(0,bp,OBJPROP_XSIZE,260);
   ObjectSetInteger(0,bp,OBJPROP_YSIZE,130);
   ObjectSetInteger(0,bp,OBJPROP_BGCOLOR,DashBgColor);
   ObjectSetInteger(0,bp,OBJPROP_BORDER_COLOR,clrDodgerBlue);
   ObjectSetInteger(0,bp,OBJPROP_BORDER_TYPE,BORDER_FLAT);
   ObjectSetInteger(0,bp,OBJPROP_WIDTH,2);
   ObjectSetInteger(0,bp,OBJPROP_BACK,false);
   ObjectSetInteger(0,bp,OBJPROP_SELECTABLE,false);

   int x=20, y=120, step=DashFontSize+5;
   double atrPips = PriceToPips(lastATR);
   string sessionTxt = GetSession(tNow);
   color sesC = (sessionTxt=="LONDON" || sessionTxt=="NEW YORK" || sessionTxt=="LONDON/NY") ? clrLimeGreen : clrSilver;

   LblCorner(PRE+"BI_H",  "-- SESSION / MARKET --",      x, y, clrGold,          CORNER_LEFT_LOWER); y-=step;
   LblCorner(PRE+"BI_T",  StringFormat("Server Time  %s", TimeToString(tNow,TIME_DATE|TIME_MINUTES)), x, y, clrWhite, CORNER_LEFT_LOWER); y-=step;
   LblCorner(PRE+"BI_CD", StringFormat("Next Candle  %s", countdown),  x, y, cdC,  CORNER_LEFT_LOWER); y-=step;
   LblCorner(PRE+"BI_SP", StringFormat("Spread       %.1f pip", lastSpreadPips), x, y, clrAqua,  CORNER_LEFT_LOWER); y-=step;
   LblCorner(PRE+"BI_AT", StringFormat("ATR(14)      %.1f pip", atrPips), x, y, clrYellow, CORNER_LEFT_LOWER); y-=step;
   LblCorner(PRE+"BI_SE", StringFormat("Session      %s", sessionTxt), x, y, sesC,  CORNER_LEFT_LOWER);
}

void LblCorner(string name, string text, int x, int y, color clr, ENUM_BASE_CORNER corner)
{
   if(ObjectFind(0,name)<0) ObjectCreate(0,name,OBJ_LABEL,0,0,0);
   ObjectSetString (0, name, OBJPROP_TEXT,      text);
   ObjectSetInteger(0, name, OBJPROP_XDISTANCE, x);
   ObjectSetInteger(0, name, OBJPROP_YDISTANCE, y);
   ObjectSetInteger(0, name, OBJPROP_COLOR,     clr);
   ObjectSetInteger(0, name, OBJPROP_FONTSIZE,  DashFontSize);
   ObjectSetString (0, name, OBJPROP_FONT,      DashFont);
   ObjectSetInteger(0, name, OBJPROP_CORNER,    corner);
   ObjectSetInteger(0, name, OBJPROP_SELECTABLE,false);
   ObjectSetInteger(0, name, OBJPROP_HIDDEN,    true);
}

//============================================================
//  SOP ENTRY TRIGGERS  (strict rules from SOP)
//============================================================
bool SopBuyTrigger()
{
   if(!UseStrictSopEntry) return true;   // gate disabled
   // Trigger A: TL setup active + bullish PA + price bounced up from zone (close > 50.0 or 61.8)
   double c1 = iClose(_Symbol,PERIOD_M5,1);
   double l1 = iLow  (_Symbol,PERIOD_M5,1);
   bool paBull = IsPinBarBull() || IsBullEngulf();

   bool tlTrigger = false;
   if(tlDir == +1 && tlSetupActive && tlSetupLong && tlFib50 > 0 && tlFib618 > 0)
   {
      double zTop = MathMax(tlFib50, tlFib618);
      double zBot = MathMin(tlFib50, tlFib618);
      double tol = TL_TolerancePts * _Point;
      // price must have dipped INTO zone in last N bars
      bool touched = false;
      for(int i=1; i<=SOP_RejectLookback; i++)
         if(iLow(_Symbol,PERIOD_M5,i) <= zTop+tol && iLow(_Symbol,PERIOD_M5,i) >= zBot-tol)
         { touched = true; break; }
      // and last candle closed above 50.0 (50 is upper boundary of buy zone in bull)
      if(touched && paBull && c1 > zTop - tol) tlTrigger = true;
   }
   // Trigger B: SMC — price in Bullish OB zone + bullish struct + bullish PA
   bool smcTrigger = false;
   if(smcStructDir == +1 && smcLastBullOB_H > 0)
   {
      double obBuf = PipsToPrice(5);
      bool inZone = (l1 <= smcLastBullOB_H + obBuf && l1 >= smcLastBullOB_L - obBuf);
      if(inZone && paBull) smcTrigger = true;
   }
   // Trigger C: PDL Sweep + Reversal — price retraced back DOWN to broken PDL after sweep + bull CHoCH
   bool sweepTrigger = false;
   if(UseSweepReversal && sweepPdlActive && sweepPdlLevel > 0)
   {
      double pad = PipsToPrice(Sweep_RetestPips);
      bool nearLevel = (l1 <= sweepPdlLevel + pad && l1 >= sweepPdlLevel - pad);
      if(nearLevel && paBull) sweepTrigger = true;
   }
   // Tag which trigger will fire (priority: Sweep > SMC > TL)
   if(sweepTrigger) lastTriggerFired = "SWEEP_PDL";
   else if(smcTrigger) lastTriggerFired = "SMC_OB";
   else if(tlTrigger) lastTriggerFired = "TL_FIBO";
   return (tlTrigger || smcTrigger || sweepTrigger);
}

bool SopSellTrigger()
{
   if(!UseStrictSopEntry) return true;
   double c1 = iClose(_Symbol,PERIOD_M5,1);
   double h1 = iHigh (_Symbol,PERIOD_M5,1);
   bool paBear = IsPinBarBear() || IsBearEngulf();

   bool tlTrigger = false;
   if(tlDir == -1 && tlSetupActive && !tlSetupLong && tlFib50 > 0 && tlFib618 > 0)
   {
      double zTop = MathMax(tlFib50, tlFib618);
      double zBot = MathMin(tlFib50, tlFib618);
      double tol = TL_TolerancePts * _Point;
      bool touched = false;
      for(int i=1; i<=SOP_RejectLookback; i++)
         if(iHigh(_Symbol,PERIOD_M5,i) >= zBot-tol && iHigh(_Symbol,PERIOD_M5,i) <= zTop+tol)
         { touched = true; break; }
      if(touched && paBear && c1 < zBot + tol) tlTrigger = true;
   }
   bool smcTrigger = false;
   if(smcStructDir == -1 && smcLastBearOB_H > 0)
   {
      double obBuf = PipsToPrice(5);
      bool inZone = (h1 >= smcLastBearOB_L - obBuf && h1 <= smcLastBearOB_H + obBuf);
      if(inZone && paBear) smcTrigger = true;
   }
   // Trigger C: PDH Sweep + Reversal — price retraced back UP to broken PDH after sweep + bear CHoCH
   bool sweepTrigger = false;
   if(UseSweepReversal && sweepPdhActive && sweepPdhLevel > 0)
   {
      double pad = PipsToPrice(Sweep_RetestPips);
      bool nearLevel = (h1 >= sweepPdhLevel - pad && h1 <= sweepPdhLevel + pad);
      if(nearLevel && paBear) sweepTrigger = true;
   }
   if(sweepTrigger) lastTriggerFired = "SWEEP_PDH";
   else if(smcTrigger) lastTriggerFired = "SMC_OB";
   else if(tlTrigger) lastTriggerFired = "TL_FIBO";
   return (tlTrigger || smcTrigger || sweepTrigger);
}

//============================================================
//  3-PHASE TRAILING  (no fixed TP)
//  Phase 2: profit >= 70 pip → SL = entry + 20 pip (BE+20)
//  Phase 3: profit >= 100 pip → trail SL 40 pip behind current
//============================================================
void ManageTrailing()
{
   double ph2T = PipsToPrice(Phase2_TriggerPips);
   double ph2O = PipsToPrice(Phase2_SL_OffsetPips);
   double ph3T = PipsToPrice(Phase3_TriggerPips);
   double ph3S = PipsToPrice(Phase3_TrailStepPips);

   for(int i = PositionsTotal()-1; i >= 0; i--)
   {
      if(!posInfo.SelectByIndex(i)) continue;
      if(posInfo.Magic() != MagicNumber || posInfo.Symbol() != _Symbol) continue;
      ulong tkt = posInfo.Ticket();
      double op = posInfo.PriceOpen();
      double sl = posInfo.StopLoss();
      double tp = posInfo.TakeProfit();

      if(posInfo.PositionType() == POSITION_TYPE_BUY)
      {
         double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
         double profit = bid - op;
         if(profit >= ph3T)
         {
            double newSL = bid - ph3S;
            if(newSL > sl) trade.PositionModify(tkt, NormalizeDouble(newSL, _Digits), tp);
         }
         else if(profit >= ph2T)
         {
            double beSL = op + ph2O;
            if(beSL > sl) trade.PositionModify(tkt, NormalizeDouble(beSL, _Digits), tp);
         }
      }
      else
      {
         double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
         double profit = op - ask;
         if(profit >= ph3T)
         {
            double newSL = ask + ph3S;
            if(sl == 0 || newSL < sl) trade.PositionModify(tkt, NormalizeDouble(newSL, _Digits), tp);
         }
         else if(profit >= ph2T)
         {
            double beSL = op - ph2O;
            if(sl == 0 || beSL < sl) trade.PositionModify(tkt, NormalizeDouble(beSL, _Digits), tp);
         }
      }
   }
}

//============================================================
//  CHART STYLE + HIDE EXTERNAL LABELS
//============================================================
void ApplyChartStyle()
{
   if(HideGridLines) ChartSetInteger(0, CHART_SHOW_GRID, false);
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
//  LABEL HELPER
//============================================================
void Lbl(string name, string text, int x, int y, color clr, ENUM_BASE_CORNER corner=CORNER_LEFT_UPPER)
{
   if(ObjectFind(0, name) < 0) ObjectCreate(0, name, OBJ_LABEL, 0, 0, 0);
   ObjectSetString (0, name, OBJPROP_TEXT,      text);
   ObjectSetInteger(0, name, OBJPROP_XDISTANCE, x);
   ObjectSetInteger(0, name, OBJPROP_YDISTANCE, y);
   ObjectSetInteger(0, name, OBJPROP_COLOR,     clr);
   ObjectSetInteger(0, name, OBJPROP_FONTSIZE,  DashFontSize);
   ObjectSetString (0, name, OBJPROP_FONT,      DashFont);
   ObjectSetInteger(0, name, OBJPROP_CORNER,    corner);
   ObjectSetInteger(0, name, OBJPROP_SELECTABLE,false);
   ObjectSetInteger(0, name, OBJPROP_HIDDEN,    true);
}

void DrawDashboard()
{
   if(!ShowDashboard) return;
   double bal = AccountInfoDouble(ACCOUNT_BALANCE);
   double equ = AccountInfoDouble(ACCOUNT_EQUITY);
   double mar = AccountInfoDouble(ACCOUNT_MARGIN);
   double free= AccountInfoDouble(ACCOUNT_MARGIN_FREE);
   double marLvl = (mar > 0) ? equ/mar*100.0 : 0;
   double dd = (dailyStartBal > 0) ? (dailyStartBal - equ)/dailyStartBal*100.0 : 0;
   double dPL = equ - dailyStartBal;
   double tPL = equ - bal;
   string cur = AccountInfoString(ACCOUNT_CURRENCY);
   double lot = EquityLot();
   int open=0; double openLots=0;
   for(int i=PositionsTotal()-1;i>=0;i--) if(posInfo.SelectByIndex(i)&&posInfo.Magic()==MagicNumber){ open++; openLots+=posInfo.Volume(); }

   // Panel outline
   if(ShowPanelOutline)
   {
      string p = PRE+"PANEL";
      if(ObjectFind(0,p)<0) ObjectCreate(0,p,OBJ_RECTANGLE_LABEL,0,0,0);
      ObjectSetInteger(0,p,OBJPROP_XDISTANCE,10);
      ObjectSetInteger(0,p,OBJPROP_YDISTANCE,10);
      ObjectSetInteger(0,p,OBJPROP_XSIZE,320);
      ObjectSetInteger(0,p,OBJPROP_YSIZE,440);
      ObjectSetInteger(0,p,OBJPROP_BGCOLOR,DashBgColor);
      ObjectSetInteger(0,p,OBJPROP_BORDER_COLOR,DashBorderColor);
      ObjectSetInteger(0,p,OBJPROP_BORDER_TYPE,BORDER_FLAT);
      ObjectSetInteger(0,p,OBJPROP_WIDTH,2);
      ObjectSetInteger(0,p,OBJPROP_BACK,false);
      ObjectSetInteger(0,p,OBJPROP_CORNER,CORNER_LEFT_UPPER);
      ObjectSetInteger(0,p,OBJPROP_SELECTABLE,false);
   }

   int x=15, y=15, step=DashFontSize+6;
   color vc=clrWhite, hc=clrGold, gc=clrSilver;
   color plC=(tPL>=0)?clrLimeGreen:clrTomato;
   color dplC=(dPL>=0)?clrLimeGreen:clrTomato;
   color ddC=(dd<=2)?clrLimeGreen:(dd<=4)?clrOrange:clrTomato;

   // Confluence
   bool canEntry = (lastConfShown >= actMinConf);
   color cfC = canEntry ? clrLimeGreen : clrTomato;
   string confTxt = StringFormat("Confluence  %s %d/10 %s",
                                  lastConfIsLong?"LONG":"SHORT", lastConfShown,
                                  canEntry?"[ENTRY OK]":"[NO ENTRY]");

   // Mode
   color mC = (actModeName=="SCALPING")?clrDeepSkyBlue:(actModeName=="INTRADAY")?clrGold:clrMagenta;

   Lbl(PRE+"H0", "GOLDEN ANTELOPE v1.0 | XAUUSD M5", x, y, hc); y+=step+2;
   Lbl(PRE+"M",  StringFormat("Mode        %s", actModeName), x, y, mC); y+=step;
   Lbl(PRE+"H1", "-- ACCOUNT ---------------------", x, y, gc); y+=step;
   Lbl(PRE+"S1", StringFormat("Balance     %s %.2f", cur, bal), x, y, vc); y+=step;
   Lbl(PRE+"S2", StringFormat("Equity      %s %.2f", cur, equ), x, y, vc); y+=step;
   Lbl(PRE+"S3", StringFormat("Margin      %s %.2f", cur, mar), x, y, vc); y+=step;
   Lbl(PRE+"S4", StringFormat("Free Mar    %s %.2f", cur, free), x, y, vc); y+=step;
   Lbl(PRE+"S5", StringFormat("Margin Lvl  %.1f%%", marLvl), x, y, vc); y+=step;
   Lbl(PRE+"DD", StringFormat("Drawdown    %.2f%%", dd), x, y, ddC); y+=step;
   Lbl(PRE+"TPL",StringFormat("Total P/L   %s%.2f %s", (tPL>=0?"+":""),tPL,cur), x, y, plC); y+=step;
   Lbl(PRE+"DPL",StringFormat("Daily P/L   %s%.2f %s", (dPL>=0?"+":""),dPL,cur), x, y, dplC); y+=step;

   Lbl(PRE+"H2", "-- LOT / TRADES ----------------", x, y, gc); y+=step;
   Lbl(PRE+"CL", StringFormat("Next Lot    %.2f", lot), x, y, clrYellow); y+=step;
   Lbl(PRE+"OL", StringFormat("Open Lots   %.2f (%d)", openLots, open), x, y, clrAqua); y+=step;
   Lbl(PRE+"DL", StringFormat("Today Lots  %.2f", dailyLots), x, y, clrAqua); y+=step;

   Lbl(PRE+"H3", "-- SIGNAL STATE ----------------", x, y, gc); y+=step;
   Lbl(PRE+"CF", confTxt, x, y, cfC); y+=step;
   Lbl(PRE+"CFM",StringFormat("Min Conf    %d/10", actMinConf), x, y, gc); y+=step;
   Lbl(PRE+"TR", StringFormat("Trades      %d / %d", open, MaxOpenTrades), x, y, vc); y+=step;

   Lbl(PRE+"H4", "-- SMART TL + SMC --------------", x, y, gc); y+=step;
   color tlC = tlDir==+1 ? clrDodgerBlue : tlDir==-1 ? clrRed : clrGray;
   string tlTxt = tlDir==+1?"BULL (cari BUY)":tlDir==-1?"BEAR (cari SELL)":"NEUTRAL";
   Lbl(PRE+"TL", StringFormat("Smart TL    %s", tlTxt), x, y, tlC); y+=step;
   Lbl(PRE+"TLS",StringFormat("Fib Setup   %s", tlSetupActive?(tlSetupLong?"BUY zone":"SELL zone"):"---"), x, y, vc); y+=step;
   color smcC = smcStructDir==+1?clrLimeGreen:smcStructDir==-1?clrTomato:clrGray;
   string smcT = smcStructDir==+1?"BULLISH":smcStructDir==-1?"BEARISH":"---";
   Lbl(PRE+"SMS",StringFormat("SMC Struct  %s", smcT), x, y, smcC); y+=step;
   string brkT = smcLastBreak==+1?(smcLastBreakIsCHoCH?"BULL CHoCH":"BULL BOS"):
                 smcLastBreak==-1?(smcLastBreakIsCHoCH?"BEAR CHoCH":"BEAR BOS"):"---";
   color brkC = (smcLastBreak>=0)?clrLimeGreen:clrTomato;
   if(smcLastBreak==0) brkC=clrGray;
   Lbl(PRE+"SMB",StringFormat("Last Break  %s", brkT), x, y, brkC); y+=step;

   // Sweep status
   string sweepTxt = "---";
   color sweepC = clrGray;
   if(sweepPdhActive)      { sweepTxt = "PDH SWEPT >> SELL retest ARMED"; sweepC = clrTomato; }
   else if(sweepPdlActive) { sweepTxt = "PDL SWEPT >> BUY retest ARMED";  sweepC = clrLimeGreen; }
   Lbl(PRE+"SWP", StringFormat("Sweep       %s", sweepTxt), x, y, sweepC);
}

//============================================================
//  ARROW & P/L LINES
//============================================================
void DrawArrow(bool isBuy, double price, ulong tkt, int score)
{
   if(!ShowArrow) return;
   string nm = PRE+"ARR_"+IntegerToString((int)tkt);
   datetime t = iTime(_Symbol, PERIOD_M5, 0);
   ObjectDelete(0, nm);
   ObjectCreate(0, nm, OBJ_ARROW, 0, t, price);
   ObjectSetInteger(0, nm, OBJPROP_ARROWCODE, isBuy?233:234);
   ObjectSetInteger(0, nm, OBJPROP_COLOR, isBuy?clrLime:clrRed);
   ObjectSetInteger(0, nm, OBJPROP_WIDTH, 3);
   ObjectSetInteger(0, nm, OBJPROP_ANCHOR, isBuy?ANCHOR_TOP:ANCHOR_BOTTOM);
   ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, false);

   string tn = PRE+"ARRT_"+IntegerToString((int)tkt);
   double off = PipsToPrice(isBuy?-10:10);
   ObjectDelete(0, tn);
   ObjectCreate(0, tn, OBJ_TEXT, 0, t, price+off);
   ObjectSetString (0, tn, OBJPROP_TEXT, StringFormat("%s %s %d/10", isBuy?"BUY":"SELL", actModeName, score));
   ObjectSetString (0, tn, OBJPROP_FONT, DashFont);
   ObjectSetInteger(0, tn, OBJPROP_FONTSIZE, DashFontSize);
   ObjectSetInteger(0, tn, OBJPROP_COLOR, isBuy?clrLime:clrRed);
   ObjectSetInteger(0, tn, OBJPROP_ANCHOR, isBuy?ANCHOR_LOWER:ANCHOR_UPPER);
   ObjectSetInteger(0, tn, OBJPROP_SELECTABLE, false);
}

void DrawEntryAndSL()
{
   if(!ShowEntrySLLines) return;
   // Clear
   for(int k=ObjectsTotal(0)-1;k>=0;k--)
   { string nm=ObjectName(0,k);
     if(StringFind(nm,PRE+"LN_")==0||StringFind(nm,PRE+"SL_")==0||
        StringFind(nm,PRE+"ENT_")==0||StringFind(nm,PRE+"SLT_")==0||
        StringFind(nm,PRE+"PLR_")==0) ObjectDelete(0,nm); }

   for(int i=PositionsTotal()-1;i>=0;i--)
   {
      if(!posInfo.SelectByIndex(i)) continue;
      if(posInfo.Magic()!=MagicNumber||posInfo.Symbol()!=_Symbol) continue;
      ulong tkt = posInfo.Ticket();
      double op = posInfo.PriceOpen();
      double slp= posInfo.StopLoss();
      double pl = posInfo.Profit()+posInfo.Swap()+posInfo.Commission();
      double lots=posInfo.Volume();
      bool isBuy = (posInfo.PositionType()==POSITION_TYPE_BUY);
      color entC = isBuy?clrDodgerBlue:clrOrange;
      color plC  = (pl>=0)?clrLimeGreen:clrTomato;
      string cur = AccountInfoString(ACCOUNT_CURRENCY);

      // Entry line
      string ln = PRE+"LN_"+IntegerToString((int)tkt);
      ObjectCreate(0, ln, OBJ_HLINE, 0, 0, op);
      ObjectSetDouble(0, ln, OBJPROP_PRICE, op);
      ObjectSetInteger(0, ln, OBJPROP_COLOR, entC);
      ObjectSetInteger(0, ln, OBJPROP_WIDTH, 2);
      ObjectSetInteger(0, ln, OBJPROP_STYLE, STYLE_SOLID);
      ObjectSetInteger(0, ln, OBJPROP_SELECTABLE, false);

      // Entry info left
      datetime leftT = iTime(_Symbol, PERIOD_M5, 0) + PeriodSeconds(PERIOD_M5)*3;
      string en = PRE+"ENT_"+IntegerToString((int)tkt);
      ObjectCreate(0, en, OBJ_TEXT, 0, leftT, op);
      ObjectSetString(0, en, OBJPROP_TEXT, StringFormat("%s %.2f %s", isBuy?"BUY":"SELL", lots, actModeName));
      ObjectSetString(0, en, OBJPROP_FONT, DashFont);
      ObjectSetInteger(0, en, OBJPROP_FONTSIZE, DashFontSize);
      ObjectSetInteger(0, en, OBJPROP_COLOR, entC);
      ObjectSetInteger(0, en, OBJPROP_ANCHOR, ANCHOR_LEFT);
      ObjectSetInteger(0, en, OBJPROP_SELECTABLE, false);

      // Live P/L right
      datetime rightT = iTime(_Symbol, PERIOD_M5, 0) + PeriodSeconds(PERIOD_M5)*30;
      string pn = PRE+"PLR_"+IntegerToString((int)tkt);
      ObjectCreate(0, pn, OBJ_TEXT, 0, rightT, op);
      ObjectSetString(0, pn, OBJPROP_TEXT, StringFormat(" P/L: %s%.2f %s ", pl>=0?"+":"", pl, cur));
      ObjectSetString(0, pn, OBJPROP_FONT, DashFont);
      ObjectSetInteger(0, pn, OBJPROP_FONTSIZE, DashFontSize+1);
      ObjectSetInteger(0, pn, OBJPROP_COLOR, plC);
      ObjectSetInteger(0, pn, OBJPROP_ANCHOR, ANCHOR_RIGHT);
      ObjectSetInteger(0, pn, OBJPROP_SELECTABLE, false);

      // SL line + text
      if(slp > 0)
      {
         string sn = PRE+"SL_"+IntegerToString((int)tkt);
         ObjectCreate(0, sn, OBJ_HLINE, 0, 0, slp);
         ObjectSetDouble(0, sn, OBJPROP_PRICE, slp);
         ObjectSetInteger(0, sn, OBJPROP_COLOR, clrRed);
         ObjectSetInteger(0, sn, OBJPROP_STYLE, STYLE_DASH);
         ObjectSetInteger(0, sn, OBJPROP_WIDTH, 2);
         ObjectSetInteger(0, sn, OBJPROP_SELECTABLE, false);

         double slPips = MathAbs(op - slp)/PipSize();
         string st = PRE+"SLT_"+IntegerToString((int)tkt);
         ObjectCreate(0, st, OBJ_TEXT, 0, leftT, slp);
         ObjectSetString(0, st, OBJPROP_TEXT, StringFormat("SL %.2f (-%d pip)", slp, (int)slPips));
         ObjectSetString(0, st, OBJPROP_FONT, DashFont);
         ObjectSetInteger(0, st, OBJPROP_FONTSIZE, DashFontSize);
         ObjectSetInteger(0, st, OBJPROP_COLOR, clrRed);
         ObjectSetInteger(0, st, OBJPROP_ANCHOR, ANCHOR_LEFT);
         ObjectSetInteger(0, st, OBJPROP_SELECTABLE, false);
      }
   }
}

void FireAlert(string msg)
{
   if(EnableAlertPopup) Alert("[Golden Antelope] ", msg);
   if(EnableAlertSound) PlaySound(AlertSoundFile);
   Print("[ALERT] ", msg);
}

//============================================================
//  AUTO TRADE JOURNAL  (CSV)
//============================================================
void JournalEnsureHeader()
{
   if(!UseTradeJournal) return;
   if(FileIsExist(JournalFileName, FILE_COMMON)) return;
   int h = FileOpen(JournalFileName, FILE_WRITE|FILE_CSV|FILE_ANSI|FILE_COMMON, ',');
   if(h == INVALID_HANDLE) { Print("Journal: cannot create file: ", GetLastError()); return; }
   FileWrite(h, "EntryTime","ExitTime","Symbol","Direction","Mode","Trigger",
             "Confluence","Lot","EntryPrice","SL","ExitPrice","Pips","ProfitUSD",
             "DurationMin","Comment");
   FileClose(h);
}

void JournalAddEntry(ulong ticket, datetime tEntry, double price, double sl, double lot,
                     bool isBuy, string mode, string trigger, int confluence)
{
   if(!UseTradeJournal) return;
   int n = ArraySize(jTicket);
   ArrayResize(jTicket, n+1);    ArrayResize(jEntryTime, n+1);
   ArrayResize(jEntryPrice, n+1);ArrayResize(jEntrySL, n+1);
   ArrayResize(jLot, n+1);       ArrayResize(jIsBuy, n+1);
   ArrayResize(jMode, n+1);      ArrayResize(jTrigger, n+1);
   ArrayResize(jConfluence, n+1);
   jTicket[n]=ticket;     jEntryTime[n]=tEntry;
   jEntryPrice[n]=price;  jEntrySL[n]=sl;
   jLot[n]=lot;           jIsBuy[n]=isBuy;
   jMode[n]=mode;         jTrigger[n]=trigger;
   jConfluence[n]=confluence;
}

void JournalWriteExit(ulong ticket, datetime tExit, double exitPrice, double profitUSD, string comment)
{
   if(!UseTradeJournal) return;
   int idx = -1;
   for(int i=0; i<ArraySize(jTicket); i++) if(jTicket[i]==ticket) { idx=i; break; }
   if(idx < 0) return;

   double pips = (jIsBuy[idx]) ? (exitPrice - jEntryPrice[idx])/PipSize()
                               : (jEntryPrice[idx] - exitPrice)/PipSize();
   int durationMin = (int)((long)tExit - (long)jEntryTime[idx]) / 60;

   JournalEnsureHeader();
   int h = FileOpen(JournalFileName, FILE_READ|FILE_WRITE|FILE_CSV|FILE_ANSI|FILE_COMMON, ',');
   if(h == INVALID_HANDLE) { Print("Journal: cannot open: ", GetLastError()); return; }
   FileSeek(h, 0, SEEK_END);
   FileWrite(h,
             TimeToString(jEntryTime[idx], TIME_DATE|TIME_MINUTES),
             TimeToString(tExit, TIME_DATE|TIME_MINUTES),
             _Symbol,
             jIsBuy[idx] ? "BUY" : "SELL",
             jMode[idx],
             jTrigger[idx],
             IntegerToString(jConfluence[idx]),
             DoubleToString(jLot[idx], 2),
             DoubleToString(jEntryPrice[idx], _Digits),
             DoubleToString(jEntrySL[idx], _Digits),
             DoubleToString(exitPrice, _Digits),
             DoubleToString(pips, 1),
             DoubleToString(profitUSD, 2),
             IntegerToString(durationMin),
             comment);
   FileClose(h);

   // Remove from active arrays
   int last = ArraySize(jTicket) - 1;
   if(idx != last)
   {
      jTicket[idx]=jTicket[last]; jEntryTime[idx]=jEntryTime[last];
      jEntryPrice[idx]=jEntryPrice[last]; jEntrySL[idx]=jEntrySL[last];
      jLot[idx]=jLot[last]; jIsBuy[idx]=jIsBuy[last];
      jMode[idx]=jMode[last]; jTrigger[idx]=jTrigger[last];
      jConfluence[idx]=jConfluence[last];
   }
   ArrayResize(jTicket, last); ArrayResize(jEntryTime, last);
   ArrayResize(jEntryPrice, last); ArrayResize(jEntrySL, last);
   ArrayResize(jLot, last); ArrayResize(jIsBuy, last);
   ArrayResize(jMode, last); ArrayResize(jTrigger, last);
   ArrayResize(jConfluence, last);
   Print("Journal: written exit row for #", ticket, " | ", DoubleToString(pips,1), " pip | $", DoubleToString(profitUSD,2));
}

//============================================================
//  HELPERS
//============================================================
bool HasTrade(ENUM_ORDER_TYPE dir)
{
   for(int i=PositionsTotal()-1;i>=0;i--)
   { if(!posInfo.SelectByIndex(i)) continue;
     if(posInfo.Magic()!=MagicNumber||posInfo.Symbol()!=_Symbol) continue;
     if((dir==ORDER_TYPE_BUY&&posInfo.PositionType()==POSITION_TYPE_BUY)||
        (dir==ORDER_TYPE_SELL&&posInfo.PositionType()==POSITION_TYPE_SELL)) return true; }
   return false;
}
int CountOpen()
{ int c=0; for(int i=PositionsTotal()-1;i>=0;i--)
   if(posInfo.SelectByIndex(i)&&posInfo.Magic()==MagicNumber&&posInfo.Symbol()==_Symbol) c++;
  return c; }
bool IsDailyLossExceeded()
{ double equ=AccountInfoDouble(ACCOUNT_EQUITY);
  return (dailyStartBal > 0 && (dailyStartBal-equ) >= dailyStartBal*(MaxDailyLossPct/100.0)); }
void ResetDailyBal()
{ static datetime lr=0; datetime tod=StringToTime(TimeToString(TimeCurrent(),TIME_DATE));
  if(tod!=lr){dailyStartBal=AccountInfoDouble(ACCOUNT_BALANCE); lr=tod;} }
void TrackLots(double lot)
{ MqlDateTime dt,ld,lm; TimeToStruct(TimeCurrent(),dt); TimeToStruct(lastDayReset,ld); TimeToStruct(lastMonthReset,lm);
  if(dt.day!=ld.day||dt.mon!=ld.mon){dailyLots=0; lastDayReset=TimeCurrent();}
  if(dt.mon!=lm.mon){monthlyLots=0; lastMonthReset=TimeCurrent();}
  dailyLots+=lot; monthlyLots+=lot; }

//============================================================
//  ENTRY LOGIC — Smart TL + SMC driven
//============================================================
void TryEntries(double ef, double em, double es, double rsi,
                double sK, double sD, double mM, double mS,
                double atrVal, double ask, double bid)
{
   // Direction picked from confluence vote between TL + SMC + Sweep
   bool tryLong  = (tlDir == +1 || smcStructDir == +1 || sweepPdlActive);
   bool tryShort = (tlDir == -1 || smcStructDir == -1 || sweepPdhActive);

   if(tryLong && !HasTrade(ORDER_TYPE_BUY) && CountOpen() < MaxOpenTrades)
   {
      int sc = ConfluenceScore(true, ef,em,es,rsi,sK,sD,mM,mS,bid,ask);
      lastConfShown = sc; lastConfIsLong = true;
      if(sc >= actMinConf && SopBuyTrigger())
      {
         double sl = CalcSL_Long(ask);
         double slPips = PriceToPips(ask - sl);
         if(slPips <= MaxSL_Pips && slPips >= 5)
         {
            double lot = EquityLot();
            if(lot > 0 && trade.Buy(lot, _Symbol, ask, sl, 0.0, "GAnt_Buy"))
            {
               TrackLots(lot); lastEntryTime = TimeCurrent();
               lastSetupType = actModeName;
               ulong posTkt = trade.ResultDeal();
               // Find actual position ticket from result (deal -> position)
               ulong actualPos = 0;
               if(HistoryDealSelect(posTkt))
                  actualPos = (ulong)HistoryDealGetInteger(posTkt, DEAL_POSITION_ID);
               if(actualPos == 0) actualPos = posTkt;
               JournalAddEntry(actualPos, TimeCurrent(), ask, sl, lot, true,
                               actModeName, lastTriggerFired, sc);
               DrawArrow(true, ask, posTkt, sc);
               FireAlert(StringFormat("BUY @%.2f | %s | %s | %d/10 | SL %.1fpip",
                                      ask, actModeName, lastTriggerFired, sc, slPips));
            }
         }
      }
   }
   if(tryShort && !HasTrade(ORDER_TYPE_SELL) && CountOpen() < MaxOpenTrades)
   {
      int sc = ConfluenceScore(false, ef,em,es,rsi,sK,sD,mM,mS,bid,ask);
      lastConfShown = sc; lastConfIsLong = false;
      if(sc >= actMinConf && SopSellTrigger())
      {
         double sl = CalcSL_Short(bid);
         double slPips = PriceToPips(sl - bid);
         if(slPips <= MaxSL_Pips && slPips >= 5)
         {
            double lot = EquityLot();
            if(lot > 0 && trade.Sell(lot, _Symbol, bid, sl, 0.0, "GAnt_Sell"))
            {
               TrackLots(lot); lastEntryTime = TimeCurrent();
               lastSetupType = actModeName;
               ulong posTkt = trade.ResultDeal();
               ulong actualPos = 0;
               if(HistoryDealSelect(posTkt))
                  actualPos = (ulong)HistoryDealGetInteger(posTkt, DEAL_POSITION_ID);
               if(actualPos == 0) actualPos = posTkt;
               JournalAddEntry(actualPos, TimeCurrent(), bid, sl, lot, false,
                               actModeName, lastTriggerFired, sc);
               DrawArrow(false, bid, posTkt, sc);
               FireAlert(StringFormat("SELL @%.2f | %s | %s | %d/10 | SL %.1fpip",
                                      bid, actModeName, lastTriggerFired, sc, slPips));
            }
         }
      }
   }
}

//============================================================
//  INIT / DEINIT / ONTICK
//============================================================
int OnInit()
{
   trade.SetExpertMagicNumber(MagicNumber);
   trade.SetDeviationInPoints(30);
   trade.SetTypeFilling(ORDER_FILLING_IOC);

   hEMAF = iMA(_Symbol, PERIOD_M5, EMA_Fast,   0, MODE_EMA, PRICE_CLOSE);
   hEMAM = iMA(_Symbol, PERIOD_M5, EMA_Medium, 0, MODE_EMA, PRICE_CLOSE);
   hEMAS = iMA(_Symbol, PERIOD_M5, EMA_Slow,   0, MODE_EMA, PRICE_CLOSE);
   hRSI  = iRSI(_Symbol, PERIOD_M5, RSI_Period, PRICE_CLOSE);
   hStoch= iStochastic(_Symbol, PERIOD_M5, Stoch_K, Stoch_D, Stoch_Slow, MODE_SMA, STO_LOWHIGH);
   hMACD = iMACD(_Symbol, PERIOD_M5, MACD_Fast, MACD_Slow, MACD_Signal, PRICE_CLOSE);
   hATR  = iATR(_Symbol, PERIOD_M5, ATR_Period);

   if(hEMAF==INVALID_HANDLE||hRSI==INVALID_HANDLE||hStoch==INVALID_HANDLE||
      hMACD==INVALID_HANDLE||hATR==INVALID_HANDLE)
   { Print("ERROR: indicator init failed"); return INIT_FAILED; }

   dailyStartBal = AccountInfoDouble(ACCOUNT_BALANCE);
   lastDayReset  = TimeCurrent();
   lastMonthReset= TimeCurrent();

   ApplyChartStyle();
   actMinConf  = MinConfluence;
   actCooldown = EntryCooldownSec;
   actModeName = "INIT";

   // Initialize trade journal CSV
   JournalEnsureHeader();

   Print("Golden Antelope v1.1 | Equity: ", AccountInfoDouble(ACCOUNT_EQUITY),
         " | Pip=", PipSize(), " | Mode=", EnumToString(HybridMode),
         " | Journal=", UseTradeJournal ? JournalFileName : "OFF");
   return INIT_SUCCEEDED;
}

void OnDeinit(const int reason)
{
   for(int i=ObjectsTotal(0)-1;i>=0;i--)
   { string nm=ObjectName(0,i); if(StringFind(nm,PRE)==0) ObjectDelete(0,nm); }
   ChartSetInteger(0, CHART_SHOW_GRID, true);
   IndicatorRelease(hEMAF); IndicatorRelease(hEMAM); IndicatorRelease(hEMAS);
   IndicatorRelease(hRSI);  IndicatorRelease(hStoch);IndicatorRelease(hMACD);
   IndicatorRelease(hATR);
   ChartRedraw();
}

//============================================================
//  TRADE TRANSACTION HANDLER  (catch position close → journal exit)
//============================================================
void OnTradeTransaction(const MqlTradeTransaction &trans,
                        const MqlTradeRequest    &request,
                        const MqlTradeResult     &result)
{
   if(trans.type != TRADE_TRANSACTION_DEAL_ADD) return;
   ulong dealTicket = trans.deal;
   if(dealTicket == 0) return;
   if(!HistoryDealSelect(dealTicket)) return;
   long magic = HistoryDealGetInteger(dealTicket, DEAL_MAGIC);
   if(magic != MagicNumber) return;
   string sym = HistoryDealGetString(dealTicket, DEAL_SYMBOL);
   if(sym != _Symbol) return;

   long entry = HistoryDealGetInteger(dealTicket, DEAL_ENTRY);
   if(entry != DEAL_ENTRY_OUT) return;   // only log on close

   ulong posId    = (ulong)HistoryDealGetInteger(dealTicket, DEAL_POSITION_ID);
   double price   = HistoryDealGetDouble(dealTicket, DEAL_PRICE);
   double profit  = HistoryDealGetDouble(dealTicket, DEAL_PROFIT)
                  + HistoryDealGetDouble(dealTicket, DEAL_SWAP)
                  + HistoryDealGetDouble(dealTicket, DEAL_COMMISSION);
   datetime tExit = (datetime)HistoryDealGetInteger(dealTicket, DEAL_TIME);
   long reason    = HistoryDealGetInteger(dealTicket, DEAL_REASON);

   string reasonTxt = "MANUAL";
   if(reason == DEAL_REASON_SL)      reasonTxt = "SL_HIT";
   else if(reason == DEAL_REASON_TP) reasonTxt = "TP_HIT";
   else if(reason == DEAL_REASON_SO) reasonTxt = "STOP_OUT";
   else if(reason == DEAL_REASON_EXPERT) reasonTxt = "EA_CLOSE";

   JournalWriteExit(posId, tExit, price, profit, reasonTxt);
}

void OnTick()
{
   if(UseTrailing) ManageTrailing();
   DrawEntryAndSL();
   DrawDashboard();

   datetime cur = iTime(_Symbol, PERIOD_M5, 0);
   bool newBar = (cur != lastBarTime);
   lastBarTime = cur;

   // Entry cooldown
   if((TimeCurrent() - lastEntryTime) < actCooldown) return;

   ResetDailyBal();
   if(IsDailyLossExceeded()) return;
   if(CountOpen() >= MaxOpenTrades) return;

   // Read indicator buffers
   double emaF[], emaM[], emaS[], rsiV[], sKv[], sDv[], mMv[], mSv[], atrV[];
   ArraySetAsSeries(emaF,true); ArraySetAsSeries(emaM,true); ArraySetAsSeries(emaS,true);
   ArraySetAsSeries(rsiV,true); ArraySetAsSeries(sKv,true);  ArraySetAsSeries(sDv,true);
   ArraySetAsSeries(mMv,true);  ArraySetAsSeries(mSv,true);  ArraySetAsSeries(atrV,true);
   if(CopyBuffer(hEMAF,0,0,2,emaF)<2) return;
   if(CopyBuffer(hEMAM,0,0,2,emaM)<2) return;
   if(CopyBuffer(hEMAS,0,0,2,emaS)<2) return;
   if(CopyBuffer(hRSI, 0,0,2,rsiV)<2) return;
   if(CopyBuffer(hStoch,0,0,2,sKv)<2) return;
   if(CopyBuffer(hStoch,1,0,2,sDv)<2) return;
   if(CopyBuffer(hMACD,0,0,2,mMv)<2) return;
   if(CopyBuffer(hMACD,1,0,2,mSv)<2) return;
   if(CopyBuffer(hATR, 0,0,2,atrV)<2) return;

   double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
   double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
   double atrVal = atrV[1];
   lastATR        = atrVal;
   lastSpreadPips = PriceToPips(ask - bid);
   DrawBottomInfo();

   ApplyHybridMode(atrVal);

   // Heavy detections: only on new bar
   if(newBar)
   {
      // SMC first → builds Elliott Wave count → then TL anchors Fib on previous wave
      DetectSmartSMC(atrVal);
      DetectSmartTrendline();
   }

   // Compute display confluence (direction preference from struct)
   bool prefLong = (smcStructDir==+1) || (tlDir==+1);
   int  curScore = ConfluenceScore(prefLong, emaF[1],emaM[1],emaS[1], rsiV[1],sKv[1],sDv[1], mMv[1],mSv[1], bid, ask);
   lastConfShown  = curScore;
   lastConfIsLong = prefLong;

   TryEntries(emaF[1],emaM[1],emaS[1], rsiV[1], sKv[1],sDv[1], mMv[1],mSv[1], atrVal, ask, bid);
}

//+------------------------------------------------------------------+
//  END — Golden Antelope v1.0
//+------------------------------------------------------------------+
