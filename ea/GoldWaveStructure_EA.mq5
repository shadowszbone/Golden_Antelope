//+------------------------------------------------------------------+
//|          GoldWaveStructure EA v3.0 — CONFLUENCE EDITION          |
//|   Elliott Wave + Market Structure + Price Action | XAUUSD M5     |
//|   Upgrades: PA Filter | Confluence 3/4 | Breakeven | Hard SL Cap |
//|             Equity-Based Lot Sizing | Trailing Stop               |
//+------------------------------------------------------------------+
#property copyright   "GoldWaveStructure EA v3.0"
#property version     "3.00"
#property strict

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
input int      MaxOpenTrades      = 3;

input group "=== TRAILING STOP ==="
input bool     UseTrailingStop    = true;
input int      TrailingPoints     = 150;   // Trail distance (pip)
input int      TrailingStep       = 50;    // Trail step (pip)
input int      BreakevenPoints    = 100;   // Move SL to BE after X pip profit

input group "=== SL SETTINGS ==="
input int      MaxSL_Points       = 150;   // Hard cap SL (pip)
input int      SR_Buffer_Points   = 20;    // Buffer beyond S/R (pip)

input group "=== EQUITY LOT SIZING ==="
input double   LotBase_Equity     = 500.0; // Starting equity threshold
input double   LotStep_Equity     = 400.0; // Equity increment per lot step
input double   LotBase_Size       = 0.01;  // Base lot size
input double   LotStep_Size       = 0.01;  // Lot increment per step
input double   LotMax             = 0.15;  // Maximum lot size

input group "=== CONFLUENCE FILTER ==="
input int      MinConfluence      = 3;     // Min signals required (out of 4)

input group "=== ELLIOTT WAVE ==="
input int      SwingLookback      = 20;
input int      WaveMinBars        = 5;
input double   FibLevel_382       = 0.382;
input double   FibLevel_500       = 0.500;
input double   FibLevel_618       = 0.618;
input double   FibExtend_1618     = 1.618;

input group "=== MARKET STRUCTURE ==="
input int      StructureLookback  = 50;
input int      CHoCH_Bars         = 10;
input double   StructureBuffer    = 15.0;

input group "=== ENTRY FILTERS ==="
input int      EMA_Fast           = 8;
input int      EMA_Medium         = 21;
input int      EMA_Slow           = 50;
input int      RSI_Period         = 14;
input int      RSI_OB             = 65;
input int      RSI_OS             = 35;
input int      ATR_Period         = 14;
input double   ATR_SL_Multi       = 1.5;
input double   ATR_TP_Multi       = 2.5;

input group "=== PRICE ACTION ==="
input bool     UsePAFilter        = true;
input double   PinBarWickRatio    = 2.0;   // Wick must be X times body

input group "=== SESSION FILTER ==="
input bool     UseSessionFilter   = true;
input int      LondonOpen         = 8;
input int      NYOpen             = 13;
input int      SessionClose       = 21;
input bool     TradeAsianSession  = false;

input group "=== SCALP MODE ==="
input bool     ScalpMode          = true;
input int      ScalpTP_Points     = 80;
input int      ScalpRSI_Long      = 45;
input int      ScalpRSI_Short     = 55;

input group "=== DASHBOARD & VISUALS ==="
input bool     ShowDashboard      = true;
input bool     ShowCandleTimer    = true;
input bool     ShowNewsPanel      = true;
input bool     CustomCandleColor  = true;
input color    BullCandleColor    = clrRed;
input color    BearCandleColor    = clrDodgerBlue;
input bool     ShowPLOnChart      = true;
input bool     HideGridLines      = true;

input group "=== NEWS FILTER ==="
input bool     PauseOnHighImpact  = true;
input int      NewsBufferMins     = 30;

input int      MagicNumber        = 20250428;

//============================================================
//  GLOBALS
//============================================================

int      handleEMA_Fast, handleEMA_Med, handleEMA_Slow;
int      handleRSI, handleATR;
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

string   PRE                = "GWS3_";

double   dailyLots          = 0;
double   monthlyLots        = 0;
datetime lastDayReset       = 0;
datetime lastMonthReset     = 0;

struct NewsEvent { string title; datetime eventTime; };
NewsEvent newsArr[20];
int       newsCnt = 0;

//============================================================
//  EQUITY-BASED LOT CALCULATOR
//  Equity < 500       = 0.01 lot
//  500  - 899         = 0.01 lot
//  900  - 1299        = 0.02 lot
//  1300 - 1699        = 0.03 lot
//  setiap +400 tambah 0.01, max 0.15
//============================================================

double EquityLot()
{
   double equity = AccountInfoDouble(ACCOUNT_EQUITY);
   double lot    = LotBase_Size;  // default 0.01 untuk equity < 500

   if(equity >= LotBase_Equity)
   {
      double steps = MathFloor((equity - LotBase_Equity) / LotStep_Equity) + 1;
      lot = LotBase_Size + steps * LotStep_Size;
   }

   // Hard cap maximum lot
   lot = MathMin(lot, LotMax);

   // Normalize to broker lot step
   double ls = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_STEP);
   double mn = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN);
   double mx = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MAX);
   lot = MathFloor(lot / ls) * ls;
   lot = MathMax(lot, mn);
   lot = MathMin(lot, mx);

   return lot;
}

//============================================================
//  SL CALCULATOR — S/R + Buffer, Hard Cap 150 pip
//============================================================

double CalcSL_Long(double entryPrice)
{
   double buf     = SR_Buffer_Points * _Point;
   double hardCap = MaxSL_Points * _Point;
   double srSL    = (lastSwingLow > 0) ? lastSwingLow - buf : entryPrice - hardCap;
   // Ambil yang lebih dekat (less risk), tapi jangan exceed hard cap
   double sl      = MathMax(srSL, entryPrice - hardCap);
   return NormalizeDouble(sl, _Digits);
}

double CalcSL_Short(double entryPrice)
{
   double buf     = SR_Buffer_Points * _Point;
   double hardCap = MaxSL_Points * _Point;
   double srSL    = (lastSwingHigh > 0) ? lastSwingHigh + buf : entryPrice + hardCap;
   double sl      = MathMin(srSL, entryPrice + hardCap);
   return NormalizeDouble(sl, _Digits);
}

//============================================================
//  PRICE ACTION DETECTION
//============================================================

bool IsPinBarBull(int shift = 1)
{
   if(!UsePAFilter) return true;
   double o = iOpen(_Symbol,  PERIOD_M5, shift);
   double h = iHigh(_Symbol,  PERIOD_M5, shift);
   double l = iLow(_Symbol,   PERIOD_M5, shift);
   double c = iClose(_Symbol, PERIOD_M5, shift);
   double body      = MathAbs(c - o);
   if(body == 0) return false;
   double lowerWick = MathMin(o, c) - l;
   double upperWick = h - MathMax(o, c);
   return (lowerWick >= body * PinBarWickRatio && upperWick <= body * 0.5);
}

bool IsPinBarBear(int shift = 1)
{
   if(!UsePAFilter) return true;
   double o = iOpen(_Symbol,  PERIOD_M5, shift);
   double h = iHigh(_Symbol,  PERIOD_M5, shift);
   double l = iLow(_Symbol,   PERIOD_M5, shift);
   double c = iClose(_Symbol, PERIOD_M5, shift);
   double body      = MathAbs(c - o);
   if(body == 0) return false;
   double upperWick = h - MathMax(o, c);
   double lowerWick = MathMin(o, c) - l;
   return (upperWick >= body * PinBarWickRatio && lowerWick <= body * 0.5);
}

bool IsBullEngulfing(int shift = 1)
{
   if(!UsePAFilter) return true;
   double o1 = iOpen(_Symbol,  PERIOD_M5, shift);
   double c1 = iClose(_Symbol, PERIOD_M5, shift);
   double o2 = iOpen(_Symbol,  PERIOD_M5, shift + 1);
   double c2 = iClose(_Symbol, PERIOD_M5, shift + 1);
   return (c1 > o1 && c2 < o2 && c1 > o2 && o1 < c2);
}

bool IsBearEngulfing(int shift = 1)
{
   if(!UsePAFilter) return true;
   double o1 = iOpen(_Symbol,  PERIOD_M5, shift);
   double c1 = iClose(_Symbol, PERIOD_M5, shift);
   double o2 = iOpen(_Symbol,  PERIOD_M5, shift + 1);
   double c2 = iClose(_Symbol, PERIOD_M5, shift + 1);
   return (c1 < o1 && c2 > o2 && c1 < o2 && o1 > c2);
}

bool PAConfirmLong()  { return (IsPinBarBull() || IsBullEngulfing()); }
bool PAConfirmShort() { return (IsPinBarBear() || IsBearEngulfing()); }

//============================================================
//  CONFLUENCE SCORING — 4 criteria
//  1. EMA alignment
//  2. Price at S/R zone
//  3. Price Action pattern
//  4. RSI momentum
//============================================================

int ConfluenceScore(bool isLong, double ef, double em, double es,
                    double rsi, double bid, double ask)
{
   int    score = 0;
   double buf   = StructureBuffer * _Point;

   if(isLong)
   {
      if(ef > em && em > es)                                                              score++; // EMA aligned up
      if(lastSwingLow > 0 && bid <= lastSwingLow + buf*4 && bid >= lastSwingLow - buf)   score++; // Near support
      if(PAConfirmLong())                                                                 score++; // Bull candle pattern
      if(rsi > 35 && rsi < RSI_OB)                                                       score++; // RSI bullish zone
   }
   else
   {
      if(ef < em && em < es)                                                                   score++; // EMA aligned down
      if(lastSwingHigh > 0 && ask >= lastSwingHigh - buf*4 && ask <= lastSwingHigh + buf)      score++; // Near resistance
      if(PAConfirmShort())                                                                      score++; // Bear candle pattern
      if(rsi < 65 && rsi > RSI_OS)                                                             score++; // RSI bearish zone
   }

   return score;
}

//============================================================
//  CHART STYLE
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
   color  gc   = clrGray;
   color  plC  = (totalPL  >= 0) ? clrLimeGreen : clrTomato;
   color  dplC = (dailyPL  >= 0) ? clrLimeGreen : clrTomato;
   color  ddC  = (dd <= 2) ? clrLimeGreen : (dd <= 4) ? clrOrange : clrTomato;
   string ses  = IsSessionActive() ? "ACTIVE" : "CLOSED";
   color  sesC = IsSessionActive() ? clrLimeGreen : clrTomato;
   string str  = bullishStructure ? "BULLISH" : bearishStructure ? "BEARISH" : "NEUTRAL";
   color  strC = bullishStructure ? clrLimeGreen : bearishStructure ? clrTomato : clrGray;

   int x1=10, y=10, step=14;

   Lbl(PRE+"H0",  "GoldWave EA v3.0 | XAUUSD M5",      x1,y,10,hc,CORNER_LEFT_UPPER); y+=step+4;
   Lbl(PRE+"H1",  "ACCOUNT INFO",                       x1,y, 8,gc,CORNER_LEFT_UPPER); y+=step;
   Lbl(PRE+"S1",  StringFormat("%-14s %s","Balance",     cur+" "+DoubleToString(bal,2)),      x1,y,8,vc,CORNER_LEFT_UPPER); y+=step;
   Lbl(PRE+"S2",  StringFormat("%-14s %s","Equity",      cur+" "+DoubleToString(equ,2)),      x1,y,8,vc,CORNER_LEFT_UPPER); y+=step;
   Lbl(PRE+"S3",  StringFormat("%-14s %s","Margin",      cur+" "+DoubleToString(mar,2)),      x1,y,8,vc,CORNER_LEFT_UPPER); y+=step;
   Lbl(PRE+"S4",  StringFormat("%-14s %s","Free Margin", cur+" "+DoubleToString(freeMar,2)), x1,y,8,vc,CORNER_LEFT_UPPER); y+=step;
   Lbl(PRE+"S5",  StringFormat("%-14s %.1f%%","Margin Lvl",marLvl),                           x1,y,8,vc,CORNER_LEFT_UPPER); y+=step;
   Lbl(PRE+"DD",  StringFormat("%-14s %.2f%%","Drawdown",  dd),                               x1,y,8,ddC,CORNER_LEFT_UPPER); y+=step;
   Lbl(PRE+"TPL", StringFormat("%-14s %s%s %s","Total P/L",(totalPL>=0?"+":""),DoubleToString(totalPL,2),cur), x1,y,8,plC, CORNER_LEFT_UPPER); y+=step;
   Lbl(PRE+"DPL", StringFormat("%-14s %s%s %s","Daily P/L",(dailyPL>=0?"+":""),DoubleToString(dailyPL,2),cur), x1,y,8,dplC,CORNER_LEFT_UPPER); y+=step;

   Lbl(PRE+"G1",  "── LOT SIZING ───────────────",      x1,y,7,gc,CORNER_LEFT_UPPER); y+=step;
   Lbl(PRE+"CL",  StringFormat("%-14s %.2f lot","Next Lot",curLot),                    x1,y,8,clrYellow,CORNER_LEFT_UPPER); y+=step;
   Lbl(PRE+"OL",  StringFormat("%-14s %.2f","Open Lots",  openLots),                   x1,y,8,clrAqua,  CORNER_LEFT_UPPER); y+=step;
   Lbl(PRE+"DL",  StringFormat("%-14s %.2f","Today Lots", dailyLots),                  x1,y,8,clrAqua,  CORNER_LEFT_UPPER); y+=step;
   Lbl(PRE+"ML",  StringFormat("%-14s %.2f","Month Lots", monthlyLots),                x1,y,8,clrAqua,  CORNER_LEFT_UPPER); y+=step;

   Lbl(PRE+"G2",  "── EA STATUS ───────────────",       x1,y,7,gc,CORNER_LEFT_UPPER); y+=step;
   Lbl(PRE+"SS",  StringFormat("%-14s %s","Session",   ses),                           x1,y,8,sesC,CORNER_LEFT_UPPER); y+=step;
   Lbl(PRE+"ST",  StringFormat("%-14s %s","Structure", str),                           x1,y,8,strC,CORNER_LEFT_UPPER); y+=step;
   Lbl(PRE+"WV",  StringFormat("%-14s W%d","Wave",waveCount),                          x1,y,8,clrGold,CORNER_LEFT_UPPER); y+=step;
   Lbl(PRE+"CF",  StringFormat("%-14s %d/4 needed","Confluence",MinConfluence),        x1,y,8,clrSilver,CORNER_LEFT_UPPER); y+=step;
   Lbl(PRE+"TR",  StringFormat("%-14s %d / %d","Trades",CountOpenTrades(),MaxOpenTrades), x1,y,8,vc,CORNER_LEFT_UPPER); y+=step;
   Lbl(PRE+"TS",  TimeToString(TimeCurrent(),TIME_MINUTES), x1,y,7,C'100,100,100',CORNER_LEFT_UPPER);

   ChartRedraw();
}

//============================================================
//  DASHBOARD — BOTTOM LEFT
//============================================================

void DrawBottomLeft()
{
   if(ShowCandleTimer)
   {
      datetime nextBar  = iTime(_Symbol,PERIOD_M5,0) + PeriodSeconds(PERIOD_M5);
      int      secsLeft = (int)(nextBar - TimeCurrent());
      if(secsLeft < 0) secsLeft = 0;
      int m = secsLeft / 60, s = secsLeft % 60;
      double op  = iOpen(_Symbol,  PERIOD_M5, 0);
      double cl  = iClose(_Symbol, PERIOD_M5, 0);
      bool   bull = (cl >= op);
      double csz  = MathAbs(cl - op) / _Point;
      Lbl(PRE+"BL0", "── CANDLE INFO ─────────────", 10, 102, 7, clrGray,                    CORNER_LEFT_LOWER);
      Lbl(PRE+"BL1", StringFormat("Next Candle  %02d:%02d", m, s), 10, 88, 9, clrYellow,     CORNER_LEFT_LOWER);
      Lbl(PRE+"BL2", bull ? "Candle  BULL (Merah)" : "Candle  BEAR (Biru)", 10, 74, 8, bull ? BullCandleColor : BearCandleColor, CORNER_LEFT_LOWER);
      Lbl(PRE+"BL3", StringFormat("Body    %.0f pts", csz), 10, 60, 8, clrSilver,            CORNER_LEFT_LOWER);
   }
   if(ShowNewsPanel)
   {
      Lbl(PRE+"NW0", "── USD HIGH IMPACT NEWS ────", 10, 40, 7, clrGray, CORNER_LEFT_LOWER);
      datetime now = TimeCurrent(); int shown = 0;
      for(int i = 0; i < newsCnt && shown < 3; i++)
      {
         if(newsArr[i].eventTime < now) continue;
         int    diff = (int)((newsArr[i].eventTime - now) / 60);
         string ln; color nc;
         if(diff < 60) { ln = StringFormat("! %-14s in %dm", newsArr[i].title, diff); nc = (diff <= NewsBufferMins) ? clrTomato : clrOrange; }
         else          { ln = StringFormat("  %-14s %s", newsArr[i].title, TimeToString(newsArr[i].eventTime, TIME_DATE|TIME_MINUTES)); nc = clrSilver; }
         Lbl(PRE+"NW"+IntegerToString(shown+1), ln, 10, 26-(shown*14), 8, nc, CORNER_LEFT_LOWER);
         shown++;
      }
      if(shown == 0) Lbl(PRE+"NW1", "  No high impact news (4h)", 10, 26, 8, clrLimeGreen, CORNER_LEFT_LOWER);
   }
   ChartRedraw();
}

//============================================================
//  P/L LABELS
//============================================================

void DrawPLLabels()
{
   if(!ShowPLOnChart) return;
   for(int k = ObjectsTotal(0)-1; k >= 0; k--)
   { string nm = ObjectName(0,k); if(StringFind(nm, PRE+"PL_") >= 0 || StringFind(nm, PRE+"LN_") >= 0) ObjectDelete(0, nm); }

   for(int i = PositionsTotal()-1; i >= 0; i--)
   {
      if(!posInfo.SelectByIndex(i)) continue;
      if(posInfo.Magic() != MagicNumber || posInfo.Symbol() != _Symbol) continue;
      ulong  tkt   = posInfo.Ticket();
      double op    = posInfo.PriceOpen();
      double pl    = posInfo.Profit() + posInfo.Swap() + posInfo.Commission();
      double lots  = posInfo.Volume();
      bool   isBuy = (posInfo.PositionType() == POSITION_TYPE_BUY);
      color  plC   = (pl >= 0) ? clrLimeGreen : clrTomato;
      string cur   = AccountInfoString(ACCOUNT_CURRENCY);
      string txt   = StringFormat("%s %.2f lot  |  P/L: %s%.2f %s", isBuy?"BUY ":"SELL", lots, (pl>=0?"+":""), pl, cur);

      string lnName = PRE+"LN_"+IntegerToString((int)tkt);
      if(ObjectFind(0,lnName) < 0) ObjectCreate(0, lnName, OBJ_HLINE, 0, 0, op);
      ObjectSetDouble(0,  lnName, OBJPROP_PRICE,      op);
      ObjectSetInteger(0, lnName, OBJPROP_COLOR,      plC);
      ObjectSetInteger(0, lnName, OBJPROP_STYLE,      STYLE_DASH);
      ObjectSetInteger(0, lnName, OBJPROP_WIDTH,      1);
      ObjectSetInteger(0, lnName, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, lnName, OBJPROP_HIDDEN,     true);

      string    plName    = PRE+"PL_"+IntegerToString((int)tkt);
      datetime  labelTime = iTime(_Symbol, PERIOD_M5, 0) + PeriodSeconds(PERIOD_M5) * 3;
      if(ObjectFind(0,plName) < 0) ObjectCreate(0, plName, OBJ_TEXT, 0, labelTime, op);
      ObjectSetInteger(0, plName, OBJPROP_TIME,       labelTime);
      ObjectSetDouble(0,  plName, OBJPROP_PRICE,      op);
      ObjectSetString(0,  plName, OBJPROP_TEXT,       txt);
      ObjectSetInteger(0, plName, OBJPROP_COLOR,      plC);
      ObjectSetInteger(0, plName, OBJPROP_FONTSIZE,   8);
      ObjectSetString(0,  plName, OBJPROP_FONT,       "Courier New");
      ObjectSetInteger(0, plName, OBJPROP_ANCHOR,     ANCHOR_LEFT);
      ObjectSetInteger(0, plName, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, plName, OBJPROP_HIDDEN,     true);
   }
   ChartRedraw();
}

//============================================================
//  NEWS
//============================================================

void LoadNews()
{
   newsCnt = 0;
   AddN("NFP",           D'2025.05.02 12:30');
   AddN("FOMC Minutes",  D'2025.05.07 18:00');
   AddN("US CPI",        D'2025.05.13 12:30');
   AddN("Retail Sales",  D'2025.05.15 12:30');
   AddN("FOMC Decision", D'2025.06.11 18:00');
   AddN("GDP Q1",        D'2025.05.29 12:30');
   AddN("ISM Mfg",       D'2025.06.02 14:00');
   AddN("PPI",           D'2025.05.14 12:30');
   AddN("Jobless Claims",D'2025.05.08 12:30');
   AddN("PCE Price Idx", D'2025.05.30 12:30');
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
//  TRAILING STOP + BREAKEVEN (3 Fasa)
//  Fasa 1: Entry — SL kat S/R + buffer (max 150 pip)
//  Fasa 2: +100 pip profit — SL gerak ke breakeven
//  Fasa 3: Setiap +50 pip — trail SL 50 pip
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
      double trl = TrailingPoints  * _Point;
      double stp = TrailingStep    * _Point;
      double be  = BreakevenPoints * _Point;

      if(posInfo.PositionType() == POSITION_TYPE_BUY)
      {
         double bid    = SymbolInfoDouble(_Symbol, SYMBOL_BID);
         double profit = bid - op;

         // Fasa 2 — Breakeven: +100 pip
         if(profit >= be && sl < op)
         { trade.PositionModify(tkt, NormalizeDouble(op + 5*_Point, _Digits), tp); continue; }

         // Fasa 3 — Trailing: setiap +50 pip
         double newSL = bid - trl;
         if(newSL > sl + stp && newSL > op)
            trade.PositionModify(tkt, NormalizeDouble(newSL, _Digits), tp);
      }
      else // SELL
      {
         double ask    = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
         double profit = op - ask;

         // Fasa 2 — Breakeven
         if(profit >= be && (sl > op || sl == 0))
         { trade.PositionModify(tkt, NormalizeDouble(op - 5*_Point, _Digits), tp); continue; }

         // Fasa 3 — Trailing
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
//  STRATEGY 1: ELLIOTT WAVE ENTRY
//============================================================

void CheckElliottEntry(double ef, double em, double es, double rsi, double atr, double ask, double bid)
{
   if(fibHigh==0||fibLow==0) return;
   double wr  = fibHigh-fibLow;
   double f38 = fibLow+wr*FibLevel_382;
   double f62 = fibLow+wr*FibLevel_618;
   double buf = StructureBuffer*_Point;

   bool lng = (inCorrection&&waveCount==2&&bid>=f38-buf&&bid<=f62+buf&&bullishStructure&&bid>lastSwingLow);
   bool sht = (inCorrection&&waveCount==2&&ask<=fibHigh-wr*FibLevel_382+buf&&ask>=fibHigh-wr*FibLevel_618-buf&&bearishStructure&&ask<lastSwingHigh);
   if(inCorrection&&waveCount==4&&bullishStructure) { double wf=fibHigh-wr*FibLevel_382; if(bid>=wf-buf&&bid<=wf+buf) lng=true; }

   if(lng && !HasTrade(ORDER_TYPE_BUY) && CountOpenTrades() < MaxOpenTrades)
   {
      int score = ConfluenceScore(true, ef, em, es, rsi, bid, ask);
      if(score >= MinConfluence)
      {
         double sl=CalcSL_Long(ask), tp=ask+atr*ATR_TP_Multi, lot=EquityLot();
         Print("EW BUY | Score:", score, "/4 | Lot:", lot, " | SL dist:", (ask-sl)/_Point, "pip");
         if(lot>0 && trade.Buy(lot,_Symbol,ask,sl,tp,"EW_Buy_v3")) TrackLots(lot);
      }
   }
   if(sht && !HasTrade(ORDER_TYPE_SELL) && CountOpenTrades() < MaxOpenTrades)
   {
      int score = ConfluenceScore(false, ef, em, es, rsi, bid, ask);
      if(score >= MinConfluence)
      {
         double sl=CalcSL_Short(bid), tp=bid-atr*ATR_TP_Multi, lot=EquityLot();
         Print("EW SELL | Score:", score, "/4 | Lot:", lot, " | SL dist:", (sl-bid)/_Point, "pip");
         if(lot>0 && trade.Sell(lot,_Symbol,bid,sl,tp,"EW_Sell_v3")) TrackLots(lot);
      }
   }
}

//============================================================
//  STRATEGY 2: SCALP
//============================================================

void CheckScalpEntry(double ef, double em, double rsi, double atr, double ask, double bid)
{
   if(lastSwingHigh==0||lastSwingLow==0) return;
   double buf = StructureBuffer*_Point;
   double tpt = ScalpTP_Points*_Point;

   bool sl2=(bid<=lastSwingLow+buf*3&&bid>=lastSwingLow-buf&&ef>em&&rsi>=ScalpRSI_Long&&rsi<=55&&bullishStructure);
   bool ss2=(ask>=lastSwingHigh-buf*3&&ask<=lastSwingHigh+buf&&ef<em&&rsi<=ScalpRSI_Short&&rsi>=45&&bearishStructure);
   if(chochDetected) { if(bullishStructure&&ef>em&&rsi>45) sl2=true; if(bearishStructure&&ef<em&&rsi<55) ss2=true; chochDetected=false; }

   if(sl2 && !HasTrade(ORDER_TYPE_BUY) && CountOpenTrades() < MaxOpenTrades)
   {
      double sl=CalcSL_Long(ask), tp=ask+tpt, lot=EquityLot();
      Print("Scalp BUY | Lot:", lot, " | SL dist:", (ask-sl)/_Point, "pip");
      if(lot>0 && trade.Buy(lot,_Symbol,ask,sl,tp,"Scalp_Buy_v3")) TrackLots(lot);
   }
   if(ss2 && !HasTrade(ORDER_TYPE_SELL) && CountOpenTrades() < MaxOpenTrades)
   {
      double sl=CalcSL_Short(bid), tp=bid-tpt, lot=EquityLot();
      Print("Scalp SELL | Lot:", lot, " | SL dist:", (sl-bid)/_Point, "pip");
      if(lot>0 && trade.Sell(lot,_Symbol,bid,sl,tp,"Scalp_Sell_v3")) TrackLots(lot);
   }
}

//============================================================
//  STRATEGY 3: EMA CROSS
//============================================================

void CheckEMACross(double &ef[], double &em[], double &es[], double rsi, double atr, double ask, double bid)
{
   bool bc=(ef[1]>em[1]&&ef[2]<=em[2]);
   bool sc=(ef[1]<em[1]&&ef[2]>=em[2]);
   bool tb=(ef[1]>em[1]&&em[1]>es[1]);
   bool ts=(ef[1]<em[1]&&em[1]<es[1]);

   if(bc&&tb&&bullishStructure&&!HasTrade(ORDER_TYPE_BUY)&&CountOpenTrades()<MaxOpenTrades)
   {
      int score=ConfluenceScore(true,ef[1],em[1],es[1],rsi,bid,ask);
      if(score>=MinConfluence)
      {
         double sl=CalcSL_Long(ask), tp=bid+atr*ATR_TP_Multi, lot=EquityLot();
         Print("EMA BUY | Score:", score, "/4 | Lot:", lot, " | SL dist:", (ask-sl)/_Point, "pip");
         if(lot>0 && trade.Buy(lot,_Symbol,ask,sl,tp,"EMA_Buy_v3")) TrackLots(lot);
      }
   }
   if(sc&&ts&&bearishStructure&&!HasTrade(ORDER_TYPE_SELL)&&CountOpenTrades()<MaxOpenTrades)
   {
      int score=ConfluenceScore(false,ef[1],em[1],es[1],rsi,bid,ask);
      if(score>=MinConfluence)
      {
         double sl=CalcSL_Short(bid), tp=ask-atr*ATR_TP_Multi, lot=EquityLot();
         Print("EMA SELL | Score:", score, "/4 | Lot:", lot, " | SL dist:", (sl-bid)/_Point, "pip");
         if(lot>0 && trade.Sell(lot,_Symbol,bid,sl,tp,"EMA_Sell_v3")) TrackLots(lot);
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

   if(handleEMA_Fast==INVALID_HANDLE||handleRSI==INVALID_HANDLE||handleATR==INVALID_HANDLE)
   { Print("ERROR: Indicator init failed"); return INIT_FAILED; }

   dailyStartBalance = AccountInfoDouble(ACCOUNT_BALANCE);
   lastDayReset      = TimeCurrent();
   lastMonthReset    = TimeCurrent();

   ApplyChartStyle();
   LoadNews();
   DrawTopLeft();
   DrawBottomLeft();
   DrawPLLabels();

   Print("GoldWaveStructure EA v3.0 | Equity: $", AccountInfoDouble(ACCOUNT_EQUITY),
         " | Lot: ", EquityLot(), " | MinConfluence: ", MinConfluence, "/4");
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
   if(UseTrailingStop) ManageTrailingStop();

   datetime cur=iTime(_Symbol,PERIOD_M5,0);
   if(cur==lastBarTime) return;
   lastBarTime=cur;

   ResetDailyBalance();
   if(IsDailyLossExceeded())                  return;
   if(CountOpenTrades()>=MaxOpenTrades)       return;
   if(UseSessionFilter&&!IsSessionActive())   return;
   if(!IsMarketOpen())                        return;
   if(IsNearNews())                           return;

   double emaFast[],emaMed[],emaSlow[],rsiVal[],atrVal[];
   ArraySetAsSeries(emaFast,true); ArraySetAsSeries(emaMed,true);
   ArraySetAsSeries(emaSlow,true); ArraySetAsSeries(rsiVal,true); ArraySetAsSeries(atrVal,true);

   if(CopyBuffer(handleEMA_Fast,0,0,3,emaFast)<3) return;
   if(CopyBuffer(handleEMA_Med, 0,0,3,emaMed) <3) return;
   if(CopyBuffer(handleEMA_Slow,0,0,3,emaSlow)<3) return;
   if(CopyBuffer(handleRSI,     0,0,3,rsiVal) <3) return;
   if(CopyBuffer(handleATR,     0,0,2,atrVal) <2) return;

   double rsi=rsiVal[1], atr=atrVal[1];
   double ask=SymbolInfoDouble(_Symbol,SYMBOL_ASK);
   double bid=SymbolInfoDouble(_Symbol,SYMBOL_BID);

   UpdateMarketStructure();
   UpdateElliottWave();
   CheckElliottEntry(emaFast[1],emaMed[1],emaSlow[1],rsi,atr,ask,bid);
   if(ScalpMode) CheckScalpEntry(emaFast[1],emaMed[1],rsi,atr,ask,bid);
   CheckEMACross(emaFast,emaMed,emaSlow,rsi,atr,ask,bid);
}

//+------------------------------------------------------------------+
//  END — GoldWaveStructure EA v3.0 | Confluence Edition
//+------------------------------------------------------------------+
