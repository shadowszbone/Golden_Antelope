//+------------------------------------------------------------------+
//|                                                   Smart SMC.mq5  |
//|                                  Smart Money Concepts Analytics  |
//+------------------------------------------------------------------+
#property copyright   "Smart SMC"
#property version     "1.00"
#property indicator_chart_window
#property indicator_plots 0

//============================================================
// INPUT PARAMETERS
//============================================================

input group "VISUAL STYLE"
input bool            InpCleanMode       = true;
input int             InpMaxStructMarks  = 28;
input int             InpMaxSwingLabels  = 2;

input group "ORDER BLOCKS"
input bool            InpShowOB          = true;
input int             InpOB_Lookback     = 300;
input int             InpOB_MaxBoxes     = 6;
input int             InpOB_ExtendBars   = 0;
input int             InpOB_PivotLength  = 4;
input int             InpOB_ConfirmBars  = 24;
input double          InpOB_Displacement = 1.35;
input int             InpOB_BaseWindow   = 3;
input color           InpBullOB_Color    = C'144,238,144';   // pastel green
input color           InpBearOB_Color    = C'255,160,122';   // pastel salmon
input bool            InpOB_ShowMitigated= true;
input color           InpOB_MitigatedClr = C'100,100,100';

input group "FAIR VALUE GAPS"
input bool            InpShowFVG         = true;
input int             InpFVG_Lookback    = 100;
input int             InpFVG_MaxBoxes    = 3;
input int             InpFVG_ExtendBars  = 12;
input color           InpBullFVG_Color   = C'0,150,220';
input color           InpBearFVG_Color   = C'145,50,230';
input bool            InpFVG_HideFilled  = true;

input group "STRUCTURE (BOS / CHoCH)"
input bool            InpShowBOS         = true;
input bool            InpShowCHoCH       = true;
input bool            InpShowSwingLabels = false;
input int             InpSwingLength     = 5;
input int             InpStructLookback  = 200;
input color           InpBOS_BullColor   = C'0,220,140';
input color           InpBOS_BearColor   = C'255,60,60';
input color           InpCHoCH_BullColor = C'0,220,140';
input color           InpCHoCH_BearColor = C'255,60,60';
input color           InpStrongHigh_Clr  = C'100,220,100';
input color           InpWeakHigh_Clr    = C'220,100,100';
input color           InpStrongLow_Clr   = C'100,220,100';
input color           InpWeakLow_Clr     = C'220,100,100';
input int             InpStructWidth     = 1;

input group "LIQUIDITY (EQH / EQL)"
input bool            InpShowLiquidity   = true;
input int             InpLiq_Lookback    = 150;
input int             InpLiq_MaxLevels   = 2;
input double          InpLiq_Threshold   = 3.0;    // ATR multiplier sensitivity
input color           InpEQH_Color       = C'255,60,60';
input color           InpEQL_Color       = C'0,220,140';
input ENUM_LINE_STYLE InpLiq_Style       = STYLE_SOLID;

input group "PREMIUM & DISCOUNT"
input bool            InpShowPD          = true;
input int             InpPD_Lookback     = 200;
input bool            InpPD_ShowZones    = false;
input color           InpPremium_Color   = C'255,95,0';
input color           InpDiscount_Color  = C'255,95,0';
input color           InpEQ_Color        = C'180,180,180';

input group "MULTI-TIMEFRAME OB"
input bool            InpUseHTF          = false;
input ENUM_TIMEFRAMES InpHTF             = PERIOD_H4;
input int             InpHTF_MaxBoxes    = 2;
input color           InpHTF_BullColor   = C'144,238,144';
input color           InpHTF_BearColor   = C'255,160,122';

//============================================================
// GLOBALS
//============================================================
string PFX = "SmartSMC_";
int    ATR_Handle = INVALID_HANDLE;

//============================================================
int OnInit()
  {
   DeleteAll();
   IndicatorSetString(INDICATOR_SHORTNAME, "Smart SMC");
   ATR_Handle = iATR(_Symbol, PERIOD_CURRENT, 14);
   if(ATR_Handle == INVALID_HANDLE) return INIT_FAILED;
   return INIT_SUCCEEDED;
  }

void OnDeinit(const int reason)
  {
   DeleteAll();
   if(ATR_Handle != INVALID_HANDLE) IndicatorRelease(ATR_Handle);
  }

void DeleteAll()
  {
   ObjectsDeleteAll(0, PFX);
   ObjectsDeleteAll(0, "SMC2_");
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
   if(rates_total < InpSwingLength * 2 + 5) return 0;
   if(prev_calculated == 0) DeleteAll();

   // All arrays: index 0 = newest bar (series mode)
   ArraySetAsSeries(time,  true);
   ArraySetAsSeries(open,  true);
   ArraySetAsSeries(high,  true);
   ArraySetAsSeries(low,   true);
   ArraySetAsSeries(close, true);

   // ATR value
   double atrBuf[];
   ArraySetAsSeries(atrBuf, true);
   double atrVal = 0;
   if(CopyBuffer(ATR_Handle, 0, 0, 1, atrBuf) > 0) atrVal = atrBuf[0];

   int limit = MathMin(rates_total - InpSwingLength - 2,
               MathMax(InpOB_Lookback, InpStructLookback));

   // Draw all layers
   if(InpShowBOS || InpShowCHoCH || InpShowSwingLabels)
      DrawStructure(time, open, high, low, close, rates_total, limit);

   if(InpShowOB)
      DrawOrderBlocks(time, open, high, low, close, rates_total, limit);

   if(InpShowFVG)
      DrawFVG(time, open, high, low, close, rates_total, limit);

   if(InpShowLiquidity && atrVal > 0)
      DrawLiquidity(time, high, low, rates_total, atrVal);

   if(InpShowPD)
      DrawPremiumDiscount(time, high, low, rates_total);

   if(!InpCleanMode && InpUseHTF && InpShowOB)
      DrawHTF_OB(time, rates_total);

   return rates_total;
  }

//============================================================
// STRUCTURE
//============================================================
void DrawStructure(const datetime &time[], const double &open[],
                   const double   &high[], const double &low[],
                   const double   &close[], int total, int limit)
  {
   ObjectsDeleteAll(0, PFX + "STR_");
   string p = PFX + "STR_";
   int swing = InpSwingLength;
   int lback = MathMin(limit, InpStructLookback);

   // Collect swing highs and lows
   double shP[];  datetime shT[];
   double slP[];  datetime slT[];
   ArrayResize(shP, 0); ArrayResize(shT, 0);
   ArrayResize(slP, 0); ArrayResize(slT, 0);

   for(int i = swing; i < lback - swing; i++)
     {
      bool isH = true, isL = true;
      for(int k = 1; k <= swing; k++)
        {
         if(high[i] <= high[i-k] || high[i] <= high[i+k]) isH = false;
         if(low[i]  >= low[i-k]  || low[i]  >= low[i+k])  isL = false;
        }
      if(isH) { PUSH_D(shP, high[i]); PUSH_T(shT, time[i]); }
      if(isL) { PUSH_D(slP, low[i]);  PUSH_T(slT, time[i]); }
     }

   int nH = ArraySize(shP), nL = ArraySize(slP);
   int maxSwingLabels = InpMaxSwingLabels;
   int maxStructMarks = InpMaxStructMarks;
   if(maxSwingLabels < 0) maxSwingLabels = 0;
   if(maxStructMarks < 1) maxStructMarks = 1;

   // Determine trend from most recent swings
   bool bullTrend = true;
   if(nH >= 2) bullTrend = (shP[0] > shP[1]);

   // Swing labels
   if(InpShowSwingLabels)
     {
      int labelLimitH = InpCleanMode ? MathMin(nH, maxSwingLabels) : nH;
      int labelLimitL = InpCleanMode ? MathMin(nL, maxSwingLabels) : nL;
      for(int i = 0; i < labelLimitH; i++)
        {
         // In uptrend: even index (most recent) = strong, odd = weak
         // In downtrend: most recent lower high = weak
         bool strong = bullTrend ? (shP[i] > (i+1 < nH ? shP[i+1] : shP[i])) : false;
         string lbl = strong ? "Strong High" : "Weak High";
         color  clr = strong ? InpStrongHigh_Clr : InpWeakHigh_Clr;
         CreateText(p + "SHL_" + IntegerToString(i), shT[i], shP[i],
                    lbl, clr, 8, ANCHOR_LEFT_LOWER);
        }
      for(int i = 0; i < labelLimitL; i++)
        {
         bool strong = !bullTrend ? (slP[i] < (i+1 < nL ? slP[i+1] : slP[i])) : false;
         string lbl = strong ? "Strong Low" : "Weak Low";
         color  clr = strong ? InpStrongLow_Clr : InpWeakLow_Clr;
         CreateText(p + "SLL_" + IntegerToString(i), slT[i], slP[i],
                    lbl, clr, 8, ANCHOR_LEFT_UPPER);
        }
     }

   // BOS / CHoCH on Highs
   int highStructLimit = nH - 1;
   int lowStructLimit  = nL - 1;
   if(InpCleanMode)
     {
      highStructLimit = MathMin(highStructLimit, maxStructMarks);
      lowStructLimit  = MathMin(lowStructLimit,  maxStructMarks);
     }

   for(int i = 0; i < highStructLimit; i++)
     {
      bool higherHigh = shP[i] > shP[i+1];
      string lbl; color clr;
      if(higherHigh)
        {
         bool choch = !bullTrend;
         lbl = choch ? "CHoCH" : "BOS";
         clr = choch ? InpCHoCH_BullColor : InpBOS_BullColor;
         if((choch && InpShowCHoCH) || (!choch && InpShowBOS))
            DrawStructLine(p + "H_" + IntegerToString(i), shT[i+1], shT[i],
                           shP[i+1], lbl, clr, InpStructWidth);
        }
      else
        {
         bool choch = bullTrend;
         lbl = choch ? "CHoCH" : "BOS";
         clr = choch ? InpCHoCH_BearColor : InpBOS_BearColor;
         if((choch && InpShowCHoCH) || (!choch && InpShowBOS))
            DrawStructLine(p + "H_" + IntegerToString(i), shT[i+1], shT[i],
                           shP[i+1], lbl, clr, InpStructWidth);
        }
     }

   // BOS / CHoCH on Lows
   for(int i = 0; i < lowStructLimit; i++)
     {
      bool lowerLow = slP[i] < slP[i+1];
      string lbl; color clr;
      if(lowerLow)
        {
         bool choch = bullTrend;
         lbl = choch ? "CHoCH" : "BOS";
         clr = choch ? InpCHoCH_BearColor : InpBOS_BearColor;
         if((choch && InpShowCHoCH) || (!choch && InpShowBOS))
            DrawStructLine(p + "L_" + IntegerToString(i), slT[i+1], slT[i],
                           slP[i+1], lbl, clr, InpStructWidth);
        }
      else
        {
         bool choch = !bullTrend;
         lbl = choch ? "CHoCH" : "BOS";
         clr = choch ? InpCHoCH_BullColor : InpBOS_BullColor;
         if((choch && InpShowCHoCH) || (!choch && InpShowBOS))
            DrawStructLine(p + "L_" + IntegerToString(i), slT[i+1], slT[i],
                           slP[i+1], lbl, clr, InpStructWidth);
        }
     }
  }

void DrawStructLine(string name, datetime t1, datetime t2,
                    double price, string label, color clr, int width)
  {
   datetime tA = MathMin(t1, t2);
   datetime tB = MathMax(t1, t2);
   ObjectCreate(0, name, OBJ_TREND, 0, tA, price, tB, price);
   ObjectSetInteger(0, name, OBJPROP_COLOR,      clr);
   ObjectSetInteger(0, name, OBJPROP_WIDTH,      width);
   ObjectSetInteger(0, name, OBJPROP_STYLE,      STYLE_SOLID);
   ObjectSetInteger(0, name, OBJPROP_RAY_RIGHT,  false);
   ObjectSetInteger(0, name, OBJPROP_BACK,       false);
   ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
   CreateText(name + "_L", tB, price, label, clr, 8, ANCHOR_LEFT_LOWER);
  }

//============================================================
// ORDER BLOCKS
//============================================================
void DrawOrderBlocks(const datetime &time[], const double &open[],
                     const double   &high[], const double &low[],
                     const double   &close[], int total, int limit)
  {
   ObjectsDeleteAll(0, PFX + "OB_");
   string p = PFX + "OB_";
   int bullCount = 0;
   int bearCount = 0;
   int maxBoxes = (InpOB_MaxBoxes < 1 ? 1 : InpOB_MaxBoxes);
   int lback = MathMin(limit, InpOB_Lookback);
   int pivot = (InpOB_PivotLength < 2 ? 2 : InpOB_PivotLength);
   int confirmBars = (InpOB_ConfirmBars < 3 ? 3 : InpOB_ConfirmBars);
   int baseWindow = (InpOB_BaseWindow < 1 ? 1 : InpOB_BaseWindow);
   datetime tR = (datetime)(time[0] + (long)PeriodSeconds());
   double avgRange = 0.0;
   int avgBars = (lback < 40 ? lback : 40);
   for(int r = 1; r <= avgBars; r++)
      avgRange += high[r] - low[r];
   if(avgBars > 0) avgRange /= avgBars;
   double minZoneHeight = avgRange * 0.45;
   if(minZoneHeight < _Point * 10) minZoneHeight = _Point * 10;
   double minMove = avgRange * InpOB_Displacement;
   if(minMove < minZoneHeight * 2.0) minMove = minZoneHeight * 2.0;

   double bullZH[], bullZL[], bearZH[], bearZL[];
   ArrayResize(bullZH, 0); ArrayResize(bullZL, 0);
   ArrayResize(bearZH, 0); ArrayResize(bearZL, 0);

   int minorPivot = (pivot > 2 ? 2 : pivot);

   for(int i = pivot + 1; i <= lback - pivot && (bullCount < maxBoxes || bearCount < maxBoxes); i++)
     {
      if(bullCount < maxBoxes &&
         (IsOBSwingLow(low, i, pivot) || IsOBSwingLow(low, i, minorPivot)) &&
         HasBullishDisplacement(high, low, close, i, confirmBars, minMove))
        {
         int base = FindDemandBase(open, high, low, close, total, i, baseWindow);
         double obL = low[base];
         double obH = MathMax(open[base], close[base]);
         if(obH - obL < minZoneHeight) obH = obL + minZoneHeight;
         if(!ZoneInvalidated(close, base, obH, obL, true) &&
            !ZoneOverlaps(obH, obL, bullZH, bullZL, minZoneHeight))
           {
            CreateBox(p + "Bull_" + IntegerToString(i), time[base], tR, obH, obL,
                      InpBullOB_Color, true, 1, STYLE_SOLID);
            CreateBoxText(p + "BullL_" + IntegerToString(i), time[base], tR, obH, obL,
                          "Bullish OB", clrBlack, 9);
            PUSH_D(bullZH, obH);
            PUSH_D(bullZL, obL);
            bullCount++;
           }
        }

      if(bearCount < maxBoxes &&
         (IsOBSwingHigh(high, i, pivot) || IsOBSwingHigh(high, i, minorPivot)) &&
         HasBearishDisplacement(high, low, close, i, confirmBars, minMove))
        {
         int base = FindSupplyBase(open, high, low, close, total, i, baseWindow);
         double obH = high[base];
         double obL = MathMin(open[base], close[base]);
         if(obH - obL < minZoneHeight) obL = obH - minZoneHeight;
         if(!ZoneInvalidated(close, base, obH, obL, false) &&
            !ZoneOverlaps(obH, obL, bearZH, bearZL, minZoneHeight))
           {
            CreateBox(p + "Bear_" + IntegerToString(i), time[base], tR, obH, obL,
                      InpBearOB_Color, true, 1, STYLE_SOLID);
            CreateBoxText(p + "BearL_" + IntegerToString(i), time[base], tR, obH, obL,
                          "Bearish OB", clrBlack, 9);
            PUSH_D(bearZH, obH);
            PUSH_D(bearZL, obL);
            bearCount++;
           }
        }
     }
  }

bool IsOBSwingLow(const double &low[], int index, int len)
  {
   for(int k = 1; k <= len; k++)
      if(low[index] >= low[index-k] || low[index] > low[index+k])
         return false;
   return true;
  }

bool IsOBSwingHigh(const double &high[], int index, int len)
  {
   for(int k = 1; k <= len; k++)
      if(high[index] <= high[index-k] || high[index] < high[index+k])
         return false;
   return true;
  }

bool HasBullishDisplacement(const double &high[], const double &low[],
                            const double &close[], int index,
                            int bars, double minMove)
  {
   int end = index - bars;
   if(end < 0) end = 0;
   for(int j = index - 1; j >= end; j--)
      if(high[j] - low[index] >= minMove && close[j] > high[index])
         return true;
   return false;
  }

bool HasBearishDisplacement(const double &high[], const double &low[],
                            const double &close[], int index,
                            int bars, double minMove)
  {
   int end = index - bars;
   if(end < 0) end = 0;
   for(int j = index - 1; j >= end; j--)
      if(high[index] - low[j] >= minMove && close[j] < low[index])
         return true;
   return false;
  }

int FindDemandBase(const double &open[], const double &high[],
                   const double &low[], const double &close[],
                   int total, int index, int window)
  {
   int from = index - window;
   if(from < 0) from = 0;
   int to = index + window;
   if(to >= total) to = total - 1;
   int best = index;
   double bestLow = 1.0e100;
   for(int i = from; i <= to; i++)
      if(close[i] <= open[i] && low[i] < bestLow)
        {
         bestLow = low[i];
         best = i;
        }
   if(bestLow < 1.0e99) return best;

   for(int i = from; i <= to; i++)
      if(low[i] < bestLow)
        {
         bestLow = low[i];
         best = i;
        }
   return best;
  }

int FindSupplyBase(const double &open[], const double &high[],
                   const double &low[], const double &close[],
                   int total, int index, int window)
  {
   int from = index - window;
   if(from < 0) from = 0;
   int to = index + window;
   if(to >= total) to = total - 1;
   int best = index;
   double bestHigh = -1.0e100;
   for(int i = from; i <= to; i++)
      if(close[i] >= open[i] && high[i] > bestHigh)
        {
         bestHigh = high[i];
         best = i;
        }
   if(bestHigh > -1.0e99) return best;

   for(int i = from; i <= to; i++)
      if(high[i] > bestHigh)
        {
         bestHigh = high[i];
         best = i;
        }
   return best;
  }

bool ZoneInvalidated(const double &close[], int baseIndex,
                     double zoneH, double zoneL, bool bullish)
  {
   for(int j = baseIndex - 1; j >= 0; j--)
     {
      if(bullish && close[j] < zoneL) return true;
      if(!bullish && close[j] > zoneH) return true;
     }
   return false;
  }

bool ZoneOverlaps(double zoneH, double zoneL,
                  double &usedH[], double &usedL[],
                  double padding)
  {
   int n = ArraySize(usedH);
   for(int i = 0; i < n; i++)
      if(!(zoneH < usedL[i] - padding || zoneL > usedH[i] + padding))
         return true;
   return false;
  }

//============================================================
// FAIR VALUE GAPS
//============================================================
void DrawFVG(const datetime &time[], const double &open[],
             const double   &high[], const double &low[],
             const double   &close[], int total, int limit)
  {
   ObjectsDeleteAll(0, PFX + "FVG_");
   string p = PFX + "FVG_";
   int count = 0;
   int lback = MathMin(limit, InpFVG_Lookback);
   int extendBars = (InpFVG_ExtendBars < 3 ? 3 : InpFVG_ExtendBars);
   long ext  = (long)PeriodSeconds() * extendBars;

   for(int i = 2; i <= lback - 1 && count < InpFVG_MaxBoxes; i++)
     {
      // Bullish FVG: high[i+1] < low[i-1]  (gap between left and right candle around middle)
      if(high[i+1] < low[i-1])
        {
         double gH = low[i-1];
         double gL = high[i+1];
         bool filled = false;
         if(InpFVG_HideFilled)
            for(int j = i-1; j >= 0; j--)
               if(low[j] <= gL) { filled = true; break; }
         if(!filled)
           {
            datetime tFrom = time[i+1];
            datetime tR    = (datetime)(tFrom + ext);
            CreateBox(p + "Bull_" + IntegerToString(i), tFrom, tR, gH, gL,
                      InpBullFVG_Color, true, 1, STYLE_SOLID);
            CreateBoxText(p + "BL_" + IntegerToString(i), tFrom, tR, gH, gL,
                          "FVG", clrWhite, 8);
            count++;
           }
        }

      // Bearish FVG: low[i+1] > high[i-1]
      if(low[i+1] > high[i-1])
        {
         double gH = low[i+1];
         double gL = high[i-1];
         bool filled = false;
         if(InpFVG_HideFilled)
            for(int j = i-1; j >= 0; j--)
               if(high[j] >= gH) { filled = true; break; }
         if(!filled)
           {
            datetime tFrom = time[i+1];
            datetime tR    = (datetime)(tFrom + ext);
            CreateBox(p + "Bear_" + IntegerToString(i), tFrom, tR, gH, gL,
                      InpBearFVG_Color, true, 1, STYLE_SOLID);
            CreateBoxText(p + "BrL_" + IntegerToString(i), tFrom, tR, gH, gL,
                          "FVG", clrWhite, 8);
            count++;
           }
        }
     }
  }

//============================================================
// LIQUIDITY
//============================================================
void DrawLiquidity(const datetime &time[], const double &high[],
                   const double   &low[], int total, double atrVal)
  {
   ObjectsDeleteAll(0, PFX + "LIQ_");
   string p = PFX + "LIQ_";
   int lback = MathMin(total - 1, InpLiq_Lookback);
   double thr = atrVal * InpLiq_Threshold / 100.0;
   int cH = 0, cL = 0;
   long ext = (long)PeriodSeconds() * 40;

   for(int i = 2; i <= lback && (cH < InpLiq_MaxLevels || cL < InpLiq_MaxLevels); i++)
     {
      if(cH < InpLiq_MaxLevels)
         for(int j = i-1; j >= MathMax(1, i-50); j--)
            if(MathAbs(high[i] - high[j]) <= thr)
              {
               datetime tA = MathMin(time[i], time[j]);
               datetime tR = (datetime)(time[0] + ext);
               string nm = p + "EQH_" + IntegerToString(i);
               ObjectCreate(0, nm, OBJ_TREND, 0, tA, high[i], tR, high[i]);
               ObjectSetInteger(0, nm, OBJPROP_COLOR, InpEQH_Color);
               ObjectSetInteger(0, nm, OBJPROP_STYLE, InpLiq_Style);
               ObjectSetInteger(0, nm, OBJPROP_WIDTH, 1);
               ObjectSetInteger(0, nm, OBJPROP_RAY_RIGHT, false);
               ObjectSetInteger(0, nm, OBJPROP_BACK, false);
               ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, false);
               CreateText(p + "EQHl_" + IntegerToString(i), tR, high[i],
                          "EQH", InpEQH_Color, 7, ANCHOR_LEFT_LOWER);
               cH++; break;
              }

      if(cL < InpLiq_MaxLevels)
         for(int j = i-1; j >= MathMax(1, i-50); j--)
            if(MathAbs(low[i] - low[j]) <= thr)
              {
               datetime tA = MathMin(time[i], time[j]);
               datetime tR = (datetime)(time[0] + ext);
               string nm = p + "EQL_" + IntegerToString(i);
               ObjectCreate(0, nm, OBJ_TREND, 0, tA, low[i], tR, low[i]);
               ObjectSetInteger(0, nm, OBJPROP_COLOR, InpEQL_Color);
               ObjectSetInteger(0, nm, OBJPROP_STYLE, InpLiq_Style);
               ObjectSetInteger(0, nm, OBJPROP_WIDTH, 1);
               ObjectSetInteger(0, nm, OBJPROP_RAY_RIGHT, false);
               ObjectSetInteger(0, nm, OBJPROP_BACK, false);
               ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, false);
               CreateText(p + "EQLl_" + IntegerToString(i), tR, low[i],
                          "EQL", InpEQL_Color, 7, ANCHOR_LEFT_UPPER);
               cL++; break;
              }
     }
  }

//============================================================
// PREMIUM & DISCOUNT
//============================================================
void DrawPremiumDiscount(const datetime &time[], const double &high[],
                          const double   &low[], int total)
  {
   ObjectsDeleteAll(0, PFX + "PD_");
   string p = PFX + "PD_";
   int lback = MathMin(total - 1, InpPD_Lookback);
   int iH = ArrayMaximum(high, 0, lback);
   int iL = ArrayMinimum(low,  0, lback);
   if(iH < 0 || iL < 0) return;

   double rH = high[iH], rL = low[iL], rng = rH - rL;
   if(rng <= 0) return;

   double eq   = rL + rng * 0.50;
   double prem = rL + rng * 0.75;
   double disc = rL + rng * 0.25;

   datetime tFrom = time[lback];
   datetime tR    = (datetime)(time[0] + (long)PeriodSeconds() * 40);

   if(InpPD_ShowZones)
     {
      CreateBox(p + "Prem", tFrom, tR, rH,   prem, InpPremium_Color,  true, 1, STYLE_SOLID);
      CreateBox(p + "Disc", tFrom, tR, disc, rL,   InpDiscount_Color, true, 1, STYLE_SOLID);
     }

   ObjectCreate(0, p + "High", OBJ_TREND, 0, tFrom, rH, tR, rH);
   ObjectSetInteger(0, p + "High", OBJPROP_COLOR,      InpPremium_Color);
   ObjectSetInteger(0, p + "High", OBJPROP_STYLE,      STYLE_SOLID);
   ObjectSetInteger(0, p + "High", OBJPROP_WIDTH,      1);
   ObjectSetInteger(0, p + "High", OBJPROP_RAY_RIGHT,  false);
   ObjectSetInteger(0, p + "High", OBJPROP_BACK,       false);
   ObjectSetInteger(0, p + "High", OBJPROP_SELECTABLE, false);

   ObjectCreate(0, p + "Low", OBJ_TREND, 0, tFrom, rL, tR, rL);
   ObjectSetInteger(0, p + "Low", OBJPROP_COLOR,      InpDiscount_Color);
   ObjectSetInteger(0, p + "Low", OBJPROP_STYLE,      STYLE_SOLID);
   ObjectSetInteger(0, p + "Low", OBJPROP_WIDTH,      1);
   ObjectSetInteger(0, p + "Low", OBJPROP_RAY_RIGHT,  false);
   ObjectSetInteger(0, p + "Low", OBJPROP_BACK,       false);
   ObjectSetInteger(0, p + "Low", OBJPROP_SELECTABLE, false);

   ObjectCreate(0, p + "EQ", OBJ_TREND, 0, tFrom, eq, tR, eq);
   ObjectSetInteger(0, p + "EQ", OBJPROP_COLOR,      InpEQ_Color);
   ObjectSetInteger(0, p + "EQ", OBJPROP_STYLE,      STYLE_DASH);
   ObjectSetInteger(0, p + "EQ", OBJPROP_WIDTH,      1);
   ObjectSetInteger(0, p + "EQ", OBJPROP_RAY_RIGHT,  false);
   ObjectSetInteger(0, p + "EQ", OBJPROP_BACK,       true);
   ObjectSetInteger(0, p + "EQ", OBJPROP_SELECTABLE, false);

   CreateText(p + "PremL", tR, rH, "PDH",         InpPremium_Color,  9, ANCHOR_LEFT);
   CreateText(p + "DiscL", tR, rL, "PDL",         InpDiscount_Color, 9, ANCHOR_LEFT);
   CreateText(p + "EQL",   tR, eq, "Equilibrium", InpEQ_Color,       9, ANCHOR_LEFT);
  }

//============================================================
// HTF ORDER BLOCKS
//============================================================
void DrawHTF_OB(const datetime &time[], int total)
  {
   ObjectsDeleteAll(0, PFX + "HTF_");
   string p = PFX + "HTF_";

   MqlRates r[];
   ArraySetAsSeries(r, true);
   int copied = CopyRates(_Symbol, InpHTF, 0, InpOB_Lookback, r);
   if(copied < 5) return;

   string tfLbl = "";
   switch(InpHTF)
     {
      case PERIOD_M5:  tfLbl = "M5";  break;
      case PERIOD_M15: tfLbl = "M15"; break;
      case PERIOD_M30: tfLbl = "M30"; break;
      case PERIOD_H1:  tfLbl = "H1";  break;
      case PERIOD_H4:  tfLbl = "H4";  break;
      case PERIOD_D1:  tfLbl = "D1";  break;
      case PERIOD_W1:  tfLbl = "W1";  break;
      default:         tfLbl = "HTF"; break;
     }

   int count = 0;
   long ext  = (long)PeriodSeconds() * 50;

   for(int i = 3; i < copied && count < InpHTF_MaxBoxes; i++)
     {
      double o = r[i].open, c = r[i].close;
      double obH = MathMax(o, c), obL = MathMin(o, c);

      if(c < o) // Bullish OB candidate
        {
         bool broke = false;
         for(int j = i-1; j >= 0; j--)
            if(r[j].close > obH) { broke = true; break; }
         if(broke)
           {
            datetime tR = (datetime)(time[0] + ext);
            CreateBox(p + "Bull_" + IntegerToString(i), r[i].time, tR,
                      obH, obL, InpHTF_BullColor, true, 2, STYLE_SOLID);
            CreateBoxText(p + "BL_" + IntegerToString(i), r[i].time, tR,
                          obH, obL, tfLbl + " Bullish OB", clrBlack, 9);
            count++;
           }
        }
      else if(c > o) // Bearish OB candidate
        {
         bool broke = false;
         for(int j = i-1; j >= 0; j--)
            if(r[j].close < obL) { broke = true; break; }
         if(broke)
           {
            datetime tR = (datetime)(time[0] + ext);
            CreateBox(p + "Bear_" + IntegerToString(i), r[i].time, tR,
                      obH, obL, InpHTF_BearColor, true, 2, STYLE_SOLID);
            CreateBoxText(p + "BrL_" + IntegerToString(i), r[i].time, tR,
                          obH, obL, tfLbl + " Bearish OB", clrBlack, 9);
            count++;
           }
        }
     }
  }

//============================================================
// HELPERS
//============================================================
void CreateBox(string name, datetime t1, datetime t2,
               double pH, double pL, color clr,
               bool fill, int width, ENUM_LINE_STYLE style)
  {
   datetime tA = MathMin(t1, t2);
   datetime tB = MathMax(t1, t2);
   if(ObjectFind(0, name) >= 0) ObjectDelete(0, name);
   ObjectCreate(0, name, OBJ_RECTANGLE, 0, tA, pH, tB, pL);
   ObjectSetInteger(0, name, OBJPROP_COLOR,      clr);
   ObjectSetInteger(0, name, OBJPROP_BGCOLOR,    clr);
   ObjectSetInteger(0, name, OBJPROP_FILL,       fill);
   ObjectSetInteger(0, name, OBJPROP_WIDTH,      width);
   ObjectSetInteger(0, name, OBJPROP_STYLE,      style);
   ObjectSetInteger(0, name, OBJPROP_BACK,       true);
   ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
   ObjectSetInteger(0, name, OBJPROP_SELECTED,   false);
  }

void CreateBoxText(string name, datetime t1, datetime t2,
                   double pH, double pL, string text,
                   color clr, int fontSize)
  {
   datetime tA = MathMin(t1, t2);
   datetime tB = MathMax(t1, t2);
   datetime tM = (datetime)((long)tA + ((long)tB - (long)tA) / 2);
   double   pM = (pH + pL) * 0.5;
   CreateText(name, tM, pM, text, clr, fontSize, ANCHOR_CENTER);
  }

void CreateText(string name, datetime t, double price, string text,
                color clr, int fontSize, ENUM_ANCHOR_POINT anchor)
  {
   if(ObjectFind(0, name) >= 0) ObjectDelete(0, name);
   ObjectCreate(0, name, OBJ_TEXT, 0, t, price);
   ObjectSetString(0,  name, OBJPROP_TEXT,      text);
   ObjectSetInteger(0, name, OBJPROP_COLOR,     clr);
   ObjectSetInteger(0, name, OBJPROP_FONTSIZE,  fontSize);
   ObjectSetString(0,  name, OBJPROP_FONT,      "Arial");
   ObjectSetInteger(0, name, OBJPROP_ANCHOR,    anchor);
   ObjectSetInteger(0, name, OBJPROP_SELECTABLE,false);
   ObjectSetInteger(0, name, OBJPROP_BACK,      false);
  }

// Array push helpers
void PUSH_D(double &arr[], double val)
  { int n = ArraySize(arr); ArrayResize(arr, n+1); arr[n] = val; }
void PUSH_T(datetime &arr[], datetime val)
  { int n = ArraySize(arr); ArrayResize(arr, n+1); arr[n] = val; }
//+------------------------------------------------------------------+
