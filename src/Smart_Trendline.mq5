//+------------------------------------------------------------------+
//|                                             Smart Trend Line.mq5 |
//|                     Auto trend line, fibo zones, and entry boxes |
//+------------------------------------------------------------------+
#property copyright   "Smart Trend Line"
#property version     "1.04"
#property indicator_chart_window
#property indicator_plots 0

//============================================================
// INPUT PARAMETERS
//============================================================
input group "SWING DETECTION"
input int             InpSwingLength       = 5;
input int             InpLookbackBars      = 420;
input int             InpAnchorSearchBars  = 180;
input double          InpMinRangePoints    = 250.0;

input group "TREND LINES"
input bool            InpShowTrendLines    = true;
input int             InpTrendExtendBars   = 12;
input int             InpTrendWidth        = 2;
input color           InpBearTrendColor    = clrRed;
input color           InpBullTrendColor    = clrBlue;

input group "FIBO ZONES"
input bool            InpShowSellZone      = true;
input bool            InpShowBuyZone       = true;
input bool            InpOnlyActiveSetup   = true;
input bool            InpShowExtensions    = true;
input int             InpProjectionBars    = 95;
input int             InpZoneBackBars      = 28;
input int             InpSetupTouchBars    = 12;
input double          InpSetupTolerancePts = 30.0;
input bool            InpShowFiboPrice     = true;
input color           InpFiboMajorColor    = C'238,217,170';
input color           InpFiboEntryColor    = C'246,190,112';
input color           InpFiboMinorColor    = C'168,183,196';
input color           InpFiboExtColor      = C'154,145,126';
input color           InpSellZoneColor     = C'242,169,185';
input color           InpBuyZoneColor      = C'164,205,220';
input int             InpZoneAlpha         = 68;
input int             InpFiboLineWidth     = 1;
input int             InpLabelFontSize     = 9;
input int             InpZoneFontSize      = 13;

//============================================================
// GLOBALS
//============================================================
string PFX = "SmartTrendLine_";

//============================================================
int OnInit()
  {
   DeleteAll();
   IndicatorSetString(INDICATOR_SHORTNAME, "Smart Trend Line");
   return INIT_SUCCEEDED;
  }

void OnDeinit(const int reason)
  {
   DeleteAll();
  }

void DeleteAll()
  {
   ObjectsDeleteAll(0, PFX);
  }

//============================================================
int OnCalculate(const int rates_total,
                const int prev_calculated,
                const datetime &time[],
                const double   &open[],
                const double   &high[],
                const double   &low[],
                const double   &close[],
                const long     &tick_volume[],
                const long     &volume[],
                const int      &spread[])
  {
   if(rates_total < InpSwingLength * 2 + 20)
      return 0;

   ArraySetAsSeries(time,  true);
   ArraySetAsSeries(high,  true);
   ArraySetAsSeries(low,   true);
   ArraySetAsSeries(close, true);

   DeleteAll();

   double   swingHighPrice[];
   datetime swingHighTime[];
   int      swingHighIndex[];
   double   swingLowPrice[];
   datetime swingLowTime[];
   int      swingLowIndex[];

   CollectSwings(time, high, low, rates_total,
                 swingHighPrice, swingHighTime, swingHighIndex,
                 swingLowPrice,  swingLowTime,  swingLowIndex);

   int highs = ArraySize(swingHighPrice);
   int lows  = ArraySize(swingLowPrice);

   long barSeconds = PeriodSeconds(PERIOD_CURRENT);
   if(barSeconds <= 0)
      barSeconds = 60;

   datetime tRight     = (datetime)(time[0] + barSeconds * InpProjectionBars);
   int      zBack      = MathMin(InpZoneBackBars, rates_total - 1);
   datetime tZoneStart = time[zBack];

   if(InpShowTrendLines)
      DrawTrendLines(swingHighPrice, swingHighTime, swingHighIndex, highs,
                     swingLowPrice,  swingLowTime,  swingLowIndex,  lows);

   double sellHigh = 0.0, sellLow = 0.0;
   datetime sellHighTime = 0, sellLowTime = 0;
   double buyHigh = 0.0, buyLow = 0.0;
   datetime buyHighTime = 0, buyLowTime = 0;

   bool sellFound = InpShowSellZone &&
                    FindSellImpulse(swingHighPrice, swingHighTime, swingHighIndex, highs,
                                    swingLowPrice,  swingLowTime,  swingLowIndex,  lows,
                                    sellHigh, sellHighTime, sellLow, sellLowTime);
   bool buyFound = InpShowBuyZone &&
                   FindBuyImpulse(swingHighPrice, swingHighTime, swingHighIndex, highs,
                                  swingLowPrice,  swingLowTime,  swingLowIndex,  lows,
                                  buyHigh, buyHighTime, buyLow, buyLowTime);

   int sellTouch = 999999, buyTouch = 999999;
   double sellDistance = DBL_MAX, buyDistance = DBL_MAX;
   bool sellSetup = sellFound && (!InpOnlyActiveSetup ||
                    IsSellSetupActive(high, low, close, rates_total,
                                      sellHigh, sellLow,
                                      sellTouch, sellDistance));
   bool buySetup = buyFound && (!InpOnlyActiveSetup ||
                   IsBuySetupActive(high, low, close, rates_total,
                                    buyHigh, buyLow,
                                    buyTouch, buyDistance));

   if(sellSetup && (!buySetup || PreferSellSetup(sellTouch, buyTouch,
                                                 sellDistance, buyDistance,
                                                 sellLowTime, buyHighTime)))
     {
      DrawSellFibo(sellHigh, sellHighTime, sellLow, sellLowTime,
                   tRight, tZoneStart);
     }
   else if(buySetup)
     {
      DrawBuyFibo(buyHigh, buyHighTime, buyLow, buyLowTime,
                  tRight, tZoneStart);
     }

   ChartRedraw(0);
   return rates_total;
  }

//============================================================
// SWINGS
//============================================================
void CollectSwings(const datetime &time[], const double &high[],
                   const double &low[], int total,
                   double &sHighP[], datetime &sHighT[], int &sHighI[],
                   double &sLowP[],  datetime &sLowT[],  int &sLowI[])
  {
   ArrayResize(sHighP, 0);
   ArrayResize(sHighT, 0);
   ArrayResize(sHighI, 0);
   ArrayResize(sLowP,  0);
   ArrayResize(sLowT,  0);
   ArrayResize(sLowI,  0);

   int swing = MathMax(1, InpSwingLength);
   int limit = MathMin(total - swing - 1, InpLookbackBars);

   for(int i = swing; i < limit; i++)
     {
      bool isHigh = true;
      bool isLow  = true;

      for(int k = 1; k <= swing; k++)
        {
         if(high[i] <= high[i-k] || high[i] <= high[i+k])
            isHigh = false;
         if(low[i] >= low[i-k] || low[i] >= low[i+k])
            isLow = false;

         if(!isHigh && !isLow)
            break;
        }

      if(isHigh)
        {
         PushDouble(sHighP, high[i]);
         PushTime(sHighT, time[i]);
         PushInt(sHighI, i);
        }

      if(isLow)
        {
         PushDouble(sLowP, low[i]);
         PushTime(sLowT, time[i]);
         PushInt(sLowI, i);
        }
     }
  }

//============================================================
// IMPULSE SELECTION
//============================================================
bool FindSellImpulse(const double &hP[], const datetime &hT[], const int &hI[], int hN,
                     const double &lP[], const datetime &lT[], const int &lI[], int lN,
                     double &anchorHigh, datetime &anchorHighTime,
                     double &anchorLow,  datetime &anchorLowTime)
  {
   double minRange = InpMinRangePoints * _Point;

   for(int li = 0; li < lN; li++)
     {
      int lowIndex = lI[li];
      double bestHigh = -DBL_MAX;
      datetime bestHighTime = 0;

      for(int hi = 0; hi < hN; hi++)
        {
         int highIndex = hI[hi];
         if(highIndex <= lowIndex)
            continue;
         if(highIndex - lowIndex > InpAnchorSearchBars)
            continue;
         if(hP[hi] <= lP[li] + minRange)
            continue;

         if(hP[hi] > bestHigh)
           {
            bestHigh = hP[hi];
            bestHighTime = hT[hi];
           }
        }

      if(bestHigh > -DBL_MAX)
        {
         anchorHigh = bestHigh;
         anchorHighTime = bestHighTime;
         anchorLow = lP[li];
         anchorLowTime = lT[li];
         return true;
        }
     }

   return false;
  }

bool FindBuyImpulse(const double &hP[], const datetime &hT[], const int &hI[], int hN,
                    const double &lP[], const datetime &lT[], const int &lI[], int lN,
                    double &anchorHigh, datetime &anchorHighTime,
                    double &anchorLow,  datetime &anchorLowTime)
  {
   double minRange = InpMinRangePoints * _Point;

   for(int hi = 0; hi < hN; hi++)
     {
      int highIndex = hI[hi];
      double bestLow = DBL_MAX;
      datetime bestLowTime = 0;

      for(int li = 0; li < lN; li++)
        {
         int lowIndex = lI[li];
         if(lowIndex <= highIndex)
            continue;
         if(lowIndex - highIndex > InpAnchorSearchBars)
            continue;
         if(lP[li] >= hP[hi] - minRange)
            continue;

         if(lP[li] < bestLow)
           {
            bestLow = lP[li];
            bestLowTime = lT[li];
           }
        }

      if(bestLow < DBL_MAX)
        {
         anchorHigh = hP[hi];
         anchorHighTime = hT[hi];
         anchorLow = bestLow;
         anchorLowTime = bestLowTime;
         return true;
        }
     }

   return false;
  }

bool IsSellSetupActive(const double &high[], const double &low[], const double &close[],
                       int total, double anchorHigh, double anchorLow,
                       int &touchIndex, double &distance)
  {
   double range = anchorHigh - anchorLow;
   if(range <= 0.0)
      return false;

   double tolerance = InpSetupTolerancePts * _Point;
   double zoneTop = anchorLow + range * 0.618;
   double zoneBottom = anchorLow + range * 0.500;

   if(close[0] >= anchorHigh + tolerance)
      return false;
   if(close[0] <= anchorLow - tolerance)
      return false;

   int bars = MathMin(MathMax(0, InpSetupTouchBars), total - 1);
   for(int i = 0; i <= bars; i++)
     {
      if(high[i] >= zoneBottom - tolerance && low[i] <= zoneTop + tolerance)
        {
         touchIndex = i;
         distance = MathAbs(close[0] - ((zoneTop + zoneBottom) * 0.5));
         return true;
        }
     }

   return false;
  }

bool IsBuySetupActive(const double &high[], const double &low[], const double &close[],
                      int total, double anchorHigh, double anchorLow,
                      int &touchIndex, double &distance)
  {
   double range = anchorHigh - anchorLow;
   if(range <= 0.0)
      return false;

   double tolerance = InpSetupTolerancePts * _Point;
   double zoneTop = anchorHigh - range * 0.500;
   double zoneBottom = anchorHigh - range * 0.618;

   if(close[0] <= anchorLow - tolerance)
      return false;
   if(close[0] >= anchorHigh + tolerance)
      return false;

   int bars = MathMin(MathMax(0, InpSetupTouchBars), total - 1);
   for(int i = 0; i <= bars; i++)
     {
      if(high[i] >= zoneBottom - tolerance && low[i] <= zoneTop + tolerance)
        {
         touchIndex = i;
         distance = MathAbs(close[0] - ((zoneTop + zoneBottom) * 0.5));
         return true;
        }
     }

   return false;
  }

bool PreferSellSetup(int sellTouch, int buyTouch,
                     double sellDistance, double buyDistance,
                     datetime sellCompleteTime, datetime buyCompleteTime)
  {
   if(sellTouch != buyTouch)
      return sellTouch < buyTouch;

   if(MathAbs(sellDistance - buyDistance) > _Point)
      return sellDistance < buyDistance;

   return sellCompleteTime >= buyCompleteTime;
  }

//============================================================
// TREND LINES
//============================================================
void DrawTrendLines(const double &hP[], const datetime &hT[], const int &hI[], int hN,
                    const double &lP[], const datetime &lT[], const int &lI[], int lN)
  {
   int bearOld = -1, bearNew = -1;
   if(FindBearTrendPair(hP, hT, hI, hN, bearOld, bearNew))
     {
      datetime bearEndTime = ShortTrendEndTime(hT[bearNew]);
      double bearEndPrice = ProjectTrendPrice(hT[bearOld], hP[bearOld],
                                              hT[bearNew], hP[bearNew],
                                              bearEndTime);
      CreateTrend(PFX + "BearTrend_Main",
                  hT[bearOld], hP[bearOld], bearEndTime, bearEndPrice,
                  InpBearTrendColor, InpTrendWidth, STYLE_SOLID, false, false);
     }

   int bullOld = -1, bullNew = -1;
   if(FindBullTrendPair(lP, lT, lI, lN, bullOld, bullNew))
     {
      datetime bullEndTime = ShortTrendEndTime(lT[bullNew]);
      double bullEndPrice = ProjectTrendPrice(lT[bullOld], lP[bullOld],
                                              lT[bullNew], lP[bullNew],
                                              bullEndTime);
      CreateTrend(PFX + "BullTrend_Main",
                  lT[bullOld], lP[bullOld], bullEndTime, bullEndPrice,
                  InpBullTrendColor, InpTrendWidth, STYLE_SOLID, false, false);
     }
  }

bool FindBearTrendPair(const double &hP[], const datetime &hT[], const int &hI[], int hN,
                       int &oldPivot, int &newPivot)
  {
   if(hN < 3)
      return false;

   for(int recent = 0; recent < hN - 2; recent++)
     {
      for(int middle = recent + 1; middle < hN - 1; middle++)
        {
         if(hI[middle] - hI[recent] > InpAnchorSearchBars)
            continue;
         if(hP[middle] <= hP[recent])
            continue;

         for(int older = middle + 1; older < hN; older++)
           {
            if(hI[older] - hI[recent] > InpAnchorSearchBars)
               continue;
            if(hP[older] <= hP[middle])
               continue;

            oldPivot = older;
            newPivot = recent;
            return true;
           }
        }
     }

   return false;
  }

bool FindBullTrendPair(const double &lP[], const datetime &lT[], const int &lI[], int lN,
                       int &oldPivot, int &newPivot)
  {
   if(lN < 3)
      return false;

   for(int recent = 0; recent < lN - 2; recent++)
     {
      for(int middle = recent + 1; middle < lN - 1; middle++)
        {
         if(lI[middle] - lI[recent] > InpAnchorSearchBars)
            continue;
         if(lP[middle] >= lP[recent])
            continue;

         for(int older = middle + 1; older < lN; older++)
           {
            if(lI[older] - lI[recent] > InpAnchorSearchBars)
               continue;
            if(lP[older] >= lP[middle])
               continue;

            oldPivot = older;
            newPivot = recent;
            return true;
           }
        }
     }

   return false;
  }

datetime ShortTrendEndTime(datetime pivotTime)
  {
   long barSeconds = PeriodSeconds(PERIOD_CURRENT);
   if(barSeconds <= 0)
      barSeconds = 60;

   int extendBars = MathMax(0, InpTrendExtendBars);
   return (datetime)(pivotTime + barSeconds * extendBars);
  }

double ProjectTrendPrice(datetime t1, double p1,
                         datetime t2, double p2,
                         datetime targetTime)
  {
   long fullTime = (long)t2 - (long)t1;
   if(fullTime == 0)
      return p2;

   double progress = ((double)((long)targetTime - (long)t1)) / (double)fullTime;
   return p1 + (p2 - p1) * progress;
  }

//============================================================
// FIBO DRAWING
//============================================================
void DrawSellFibo(double highAnchor, datetime highTime,
                  double lowAnchor,  datetime lowTime,
                  datetime tRight, datetime tZoneStart)
  {
   double range = highAnchor - lowAnchor;
   if(range <= 0.0)
      return;

   datetime tLeft = MathMin(highTime, lowTime);
   string p = PFX + "Sell_";

   DrawLevel(p + "L100", tLeft, tRight, highAnchor, "100.0", InpFiboMajorColor, InpFiboLineWidth, STYLE_SOLID);
   DrawLevel(p + "L618", tLeft, tRight, lowAnchor + range * 0.618, "61.8", InpFiboEntryColor, InpFiboLineWidth + 1, STYLE_SOLID);
   DrawLevel(p + "L500", tLeft, tRight, lowAnchor + range * 0.500, "50.0", InpFiboEntryColor, InpFiboLineWidth + 1, STYLE_SOLID);
   DrawLevel(p + "L382", tLeft, tRight, lowAnchor + range * 0.382, "38.2", InpFiboMinorColor, InpFiboLineWidth, STYLE_DOT);
   DrawLevel(p + "L236", tLeft, tRight, lowAnchor + range * 0.236, "23.6", InpFiboMinorColor, InpFiboLineWidth, STYLE_DOT);
   DrawLevel(p + "L000", tLeft, tRight, lowAnchor, "0.0", InpFiboMajorColor, InpFiboLineWidth, STYLE_SOLID);

   if(InpShowExtensions)
     {
      DrawLevel(p + "E161", tLeft, tRight, lowAnchor - range * 0.618, "161.8", InpFiboExtColor, InpFiboLineWidth, STYLE_DASH);
      DrawLevel(p + "E261", tLeft, tRight, lowAnchor - range * 1.618, "261.8", InpFiboExtColor, InpFiboLineWidth, STYLE_DASH);
     }

   double zoneTop = lowAnchor + range * 0.618;
   double zoneBot = lowAnchor + range * 0.500;
   CreateZone(p + "EntryBox", tZoneStart, tRight, zoneTop, zoneBot,
              InpSellZoneColor, "Entry Zone Sell", C'205,50,78');
  }

void DrawBuyFibo(double highAnchor, datetime highTime,
                 double lowAnchor,  datetime lowTime,
                 datetime tRight, datetime tZoneStart)
  {
   double range = highAnchor - lowAnchor;
   if(range <= 0.0)
      return;

   datetime tLeft = MathMin(highTime, lowTime);
   string p = PFX + "Buy_";

   DrawLevel(p + "L000", tLeft, tRight, highAnchor, "0.0", InpFiboMajorColor, InpFiboLineWidth, STYLE_SOLID);
   DrawLevel(p + "L236", tLeft, tRight, highAnchor - range * 0.236, "23.6", InpFiboMinorColor, InpFiboLineWidth, STYLE_DOT);
   DrawLevel(p + "L382", tLeft, tRight, highAnchor - range * 0.382, "38.2", InpFiboMinorColor, InpFiboLineWidth, STYLE_DOT);
   DrawLevel(p + "L500", tLeft, tRight, highAnchor - range * 0.500, "50.0", InpFiboEntryColor, InpFiboLineWidth + 1, STYLE_SOLID);
   DrawLevel(p + "L618", tLeft, tRight, highAnchor - range * 0.618, "61.8", InpFiboEntryColor, InpFiboLineWidth + 1, STYLE_SOLID);
   DrawLevel(p + "L100", tLeft, tRight, lowAnchor, "100.0", InpFiboMajorColor, InpFiboLineWidth, STYLE_SOLID);

   if(InpShowExtensions)
     {
      DrawLevel(p + "E161", tLeft, tRight, highAnchor + range * 0.618, "161.8", InpFiboExtColor, InpFiboLineWidth, STYLE_DASH);
      DrawLevel(p + "E261", tLeft, tRight, highAnchor + range * 1.618, "261.8", InpFiboExtColor, InpFiboLineWidth, STYLE_DASH);
     }

   double zoneTop = highAnchor - range * 0.500;
   double zoneBot = highAnchor - range * 0.618;
   CreateZone(p + "EntryBox", tZoneStart, tRight, zoneTop, zoneBot,
              InpBuyZoneColor, "Entry Zone Buy", C'37,104,150');
  }

//============================================================
// OBJECT HELPERS
//============================================================
void DrawLevel(string name, datetime tLeft, datetime tRight,
               double price, string label, color clr,
               int width, ENUM_LINE_STYLE style)
  {
   CreateTrend(name, tLeft, price, tRight, price,
               clr, width, style, false, false);

   string labelText = label;
   if(InpShowFiboPrice)
      labelText = label + "  " + DoubleToString(price, _Digits);

   CreateText(name + "_Label", tRight, price, labelText,
              clr, InpLabelFontSize, ANCHOR_RIGHT);
  }

void CreateZone(string name, datetime t1, datetime t2,
                double pTop, double pBottom,
                color fillColor, string label, color textColor)
  {
   datetime tA = MathMin(t1, t2);
   datetime tB = MathMax(t1, t2);
   double pH = MathMax(pTop, pBottom);
   double pL = MathMin(pTop, pBottom);

   if(ObjectFind(0, name) >= 0)
      ObjectDelete(0, name);

   ObjectCreate(0, name, OBJ_RECTANGLE, 0, tA, pH, tB, pL);
   ObjectSetInteger(0, name, OBJPROP_COLOR,      fillColor);
   ObjectSetInteger(0, name, OBJPROP_BGCOLOR,    ZoneFillColor(fillColor));
   ObjectSetInteger(0, name, OBJPROP_FILL,       true);
   ObjectSetInteger(0, name, OBJPROP_WIDTH,      1);
   ObjectSetInteger(0, name, OBJPROP_STYLE,      STYLE_SOLID);
   ObjectSetInteger(0, name, OBJPROP_BACK,       true);
   ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
   ObjectSetInteger(0, name, OBJPROP_SELECTED,   false);

   datetime tMid = (datetime)((long)tA + ((long)tB - (long)tA) / 2);
   double pMid = (pH + pL) * 0.5;
   CreateText(name + "_Text", tMid, pMid, label,
              textColor, InpZoneFontSize, ANCHOR_CENTER);
  }

color ZoneFillColor(color clr)
  {
   int alpha = InpZoneAlpha;
   if(alpha < 0)
      alpha = 0;
   if(alpha > 255)
      alpha = 255;
   return (color)ColorToARGB(clr, (uchar)alpha);
  }

void CreateTrend(string name, datetime t1, double p1,
                 datetime t2, double p2,
                 color clr, int width,
                 ENUM_LINE_STYLE style, bool rayRight, bool back)
  {
   if(ObjectFind(0, name) >= 0)
      ObjectDelete(0, name);

   ObjectCreate(0, name, OBJ_TREND, 0, t1, p1, t2, p2);
   ObjectSetInteger(0, name, OBJPROP_COLOR,      clr);
   ObjectSetInteger(0, name, OBJPROP_STYLE,      style);
   ObjectSetInteger(0, name, OBJPROP_WIDTH,      width);
   ObjectSetInteger(0, name, OBJPROP_RAY_RIGHT,  rayRight);
   ObjectSetInteger(0, name, OBJPROP_RAY_LEFT,   false);
   ObjectSetInteger(0, name, OBJPROP_BACK,       back);
   ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
   ObjectSetInteger(0, name, OBJPROP_SELECTED,   false);
  }

void CreateText(string name, datetime t, double price, string text,
                color clr, int fontSize, ENUM_ANCHOR_POINT anchor)
  {
   if(ObjectFind(0, name) >= 0)
      ObjectDelete(0, name);

   ObjectCreate(0, name, OBJ_TEXT, 0, t, price);
   ObjectSetString(0,  name, OBJPROP_TEXT,       text);
   ObjectSetInteger(0, name, OBJPROP_COLOR,      clr);
   ObjectSetInteger(0, name, OBJPROP_FONTSIZE,   fontSize);
   ObjectSetString(0,  name, OBJPROP_FONT,       "Arial");
   ObjectSetInteger(0, name, OBJPROP_ANCHOR,     anchor);
   ObjectSetInteger(0, name, OBJPROP_BACK,       false);
   ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
   ObjectSetInteger(0, name, OBJPROP_SELECTED,   false);
  }

//============================================================
// ARRAY HELPERS
//============================================================
void PushDouble(double &arr[], double value)
  {
   int n = ArraySize(arr);
   ArrayResize(arr, n + 1);
   arr[n] = value;
  }

void PushTime(datetime &arr[], datetime value)
  {
   int n = ArraySize(arr);
   ArrayResize(arr, n + 1);
   arr[n] = value;
  }

void PushInt(int &arr[], int value)
  {
   int n = ArraySize(arr);
   ArrayResize(arr, n + 1);
   arr[n] = value;
  }
//+------------------------------------------------------------------+
