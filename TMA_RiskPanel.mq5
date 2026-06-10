//+------------------------------------------------------------------+
//|                                                TMA_RiskPanel.mq5 |
//|                       Open-source risk & position size dashboard |
//|                https://github.com/trendmasterakademi/TMARiskPanel |
//+------------------------------------------------------------------+
//| A lightweight on-chart panel for MetaTrader 5 that answers the   |
//| one question every trader asks before clicking Buy/Sell:         |
//|                                                                  |
//|   "How many lots can I open if I risk X% with this stop?"        |
//|                                                                  |
//| Features                                                         |
//|  - Live spread, ATR and session clock                            |
//|  - Position size from risk % (or fixed money) and SL distance    |
//|  - SL distance defined in points OR as an ATR multiple           |
//|  - Correct contract math: tick size / tick value scaling,        |
//|    volume step/min/max normalization (works on FX, metals,       |
//|    indices and crypto CFDs)                                      |
//|  - Zero trading code: indicator only, safe on any account        |
//|                                                                  |
//| License: MIT                                                     |
//+------------------------------------------------------------------+
#property copyright "Trend Master Akademi"
#property link      "https://github.com/trendmasterakademi"
#property version   "1.00"
#property description "Risk & position-size dashboard. Indicator only - never trades."
#property indicator_chart_window
#property indicator_plots 0

//--- inputs: risk model
input double InpRiskPercent    = 1.0;     // Risk per trade (% of equity)
input double InpRiskMoney      = 0.0;     // OR fixed risk amount (>0 overrides %)
input bool   InpUseATRStop     = true;    // SL distance = ATR multiple?
input double InpATRMultiplier  = 1.5;     // SL = ATR x this (when ATR mode on)
input int    InpSLPoints       = 300;     // SL distance in points (when ATR mode off)
input int    InpATRPeriod      = 14;      // ATR period

//--- inputs: panel appearance
input ENUM_BASE_CORNER InpCorner = CORNER_LEFT_UPPER; // Panel corner
input int    InpX              = 10;      // X offset (px)
input int    InpY              = 25;      // Y offset (px)
input int    InpFontSize       = 9;       // Font size
input color  InpColorBg        = C'18,22,30';  // Background
input color  InpColorTitle     = clrGoldenrod; // Title text
input color  InpColorText      = clrGainsboro; // Body text
input color  InpColorValue     = clrDeepSkyBlue;// Value text

//--- internal
#define PANEL_PREFIX "TMARP_"
#define PANEL_ROWS   8
#define PANEL_WIDTH  240
#define ROW_HEIGHT   18

int g_atrHandle = INVALID_HANDLE;

//+------------------------------------------------------------------+
//| Initialization                                                   |
//+------------------------------------------------------------------+
int OnInit()
  {
   g_atrHandle = iATR(_Symbol, _Period, InpATRPeriod);
   if(g_atrHandle == INVALID_HANDLE)
     {
      Print("TMA_RiskPanel: failed to create ATR handle");
      return INIT_FAILED;
     }

   CreatePanel();
   EventSetTimer(1); // refresh once per second even without ticks
   return INIT_SUCCEEDED;
  }

//+------------------------------------------------------------------+
//| Deinitialization - remove every panel object we created          |
//+------------------------------------------------------------------+
void OnDeinit(const int reason)
  {
   EventKillTimer();
   if(g_atrHandle != INVALID_HANDLE)
      IndicatorRelease(g_atrHandle);
   ObjectsDeleteAll(0, PANEL_PREFIX);
   ChartRedraw();
  }

//+------------------------------------------------------------------+
//| Required indicator event - we only refresh the panel             |
//+------------------------------------------------------------------+
int OnCalculate(const int rates_total,
                const int prev_calculated,
                const datetime &time[],
                const double &open[],
                const double &high[],
                const double &low[],
                const double &close[],
                const long &tick_volume[],
                const long &volume[],
                const int &spread[])
  {
   UpdatePanel();
   return rates_total;
  }

//+------------------------------------------------------------------+
void OnTimer()
  {
   UpdatePanel();
  }

//+------------------------------------------------------------------+
//| Build the static panel objects once                              |
//+------------------------------------------------------------------+
void CreatePanel()
  {
   const string bg = PANEL_PREFIX "BG";
   ObjectCreate(0, bg, OBJ_RECTANGLE_LABEL, 0, 0, 0);
   ObjectSetInteger(0, bg, OBJPROP_CORNER, InpCorner);
   ObjectSetInteger(0, bg, OBJPROP_XDISTANCE, InpX);
   ObjectSetInteger(0, bg, OBJPROP_YDISTANCE, InpY);
   ObjectSetInteger(0, bg, OBJPROP_XSIZE, PANEL_WIDTH);
   ObjectSetInteger(0, bg, OBJPROP_YSIZE, ROW_HEIGHT * (PANEL_ROWS + 1) + 8);
   ObjectSetInteger(0, bg, OBJPROP_BGCOLOR, InpColorBg);
   ObjectSetInteger(0, bg, OBJPROP_BORDER_TYPE, BORDER_FLAT);
   ObjectSetInteger(0, bg, OBJPROP_COLOR, clrDimGray);
   ObjectSetInteger(0, bg, OBJPROP_BACK, false);
   ObjectSetInteger(0, bg, OBJPROP_SELECTABLE, false);
   ObjectSetInteger(0, bg, OBJPROP_HIDDEN, true);

   for(int i = 0; i <= PANEL_ROWS; i++)
      CreateLabel(PANEL_PREFIX "ROW" + (string)i, i);
  }

//+------------------------------------------------------------------+
void CreateLabel(const string name, const int row)
  {
   ObjectCreate(0, name, OBJ_LABEL, 0, 0, 0);
   ObjectSetInteger(0, name, OBJPROP_CORNER, InpCorner);
   ObjectSetInteger(0, name, OBJPROP_XDISTANCE, InpX + 8);
   ObjectSetInteger(0, name, OBJPROP_YDISTANCE, InpY + 6 + row * ROW_HEIGHT);
   ObjectSetInteger(0, name, OBJPROP_FONTSIZE, InpFontSize);
   ObjectSetInteger(0, name, OBJPROP_COLOR, row == 0 ? InpColorTitle : InpColorText);
   ObjectSetString(0, name, OBJPROP_FONT, "Consolas");
   ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
   ObjectSetInteger(0, name, OBJPROP_HIDDEN, true);
  }

//+------------------------------------------------------------------+
//| Set one row of text                                              |
//+------------------------------------------------------------------+
void SetRow(const int row, const string text, const color clr = clrNONE)
  {
   const string name = PANEL_PREFIX "ROW" + (string)row;
   ObjectSetString(0, name, OBJPROP_TEXT, text);
   if(clr != clrNONE)
      ObjectSetInteger(0, name, OBJPROP_COLOR, clr);
  }

//+------------------------------------------------------------------+
//| Current ATR value (last closed bar)                              |
//+------------------------------------------------------------------+
double CurrentATR()
  {
   double buf[1];
   if(CopyBuffer(g_atrHandle, 0, 1, 1, buf) != 1)
      return 0.0;
   return buf[0];
  }

//+------------------------------------------------------------------+
//| Money lost per 1.00 lot if price moves slDistance against us     |
//+------------------------------------------------------------------+
double LossPerLot(const double slDistance)
  {
   const double tickSize  = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_SIZE);
   const double tickValue = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_VALUE);
   if(tickSize <= 0.0 || tickValue <= 0.0)
      return 0.0;
   return slDistance / tickSize * tickValue;
  }

//+------------------------------------------------------------------+
//| Clamp a raw lot value to the symbol's volume constraints         |
//+------------------------------------------------------------------+
double NormalizeLots(double lots)
  {
   const double minLot = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN);
   const double maxLot = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MAX);
   const double step   = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_STEP);
   if(step > 0.0)
      lots = MathFloor(lots / step) * step; // round DOWN: never exceed risk
   return MathMin(MathMax(lots, minLot), maxLot);
  }

//+------------------------------------------------------------------+
//| Refresh all panel rows                                           |
//+------------------------------------------------------------------+
void UpdatePanel()
  {
   const double equity = AccountInfoDouble(ACCOUNT_EQUITY);
   const string ccy    = AccountInfoString(ACCOUNT_CURRENCY);
   const double point  = SymbolInfoDouble(_Symbol, SYMBOL_POINT);
   const long   spread = SymbolInfoInteger(_Symbol, SYMBOL_SPREAD);
   const double atr    = CurrentATR();

   // --- stop distance in price units
   double slDistance = InpUseATRStop ? atr * InpATRMultiplier
                                     : InpSLPoints * point;

   // --- risk amount: fixed money wins if provided
   double riskMoney = (InpRiskMoney > 0.0) ? InpRiskMoney
                                           : equity * InpRiskPercent / 100.0;

   // --- position size
   const double lossPerLot = LossPerLot(slDistance);
   double lots = 0.0;
   bool   sized = false;
   if(lossPerLot > 0.0 && slDistance > 0.0)
     {
      lots  = NormalizeLots(riskMoney / lossPerLot);
      sized = true;
     }
   const double actualRisk = sized ? lots * lossPerLot : 0.0;

   SetRow(0, "TMA RISK PANEL  [" + _Symbol + " " + StringSubstr(EnumToString(_Period), 7) + "]");
   SetRow(1, StringFormat("Equity     : %.2f %s", equity, ccy));
   SetRow(2, StringFormat("Spread     : %d pts", (int)spread));
   SetRow(3, StringFormat("ATR(%d)    : %s", InpATRPeriod,
                          DoubleToString(atr, _Digits)), InpColorText);
   SetRow(4, StringFormat("SL dist    : %s (%s)",
                          DoubleToString(slDistance, _Digits),
                          InpUseATRStop ? StringFormat("%.1fxATR", InpATRMultiplier)
                                        : (string)InpSLPoints + " pts"));
   SetRow(5, StringFormat("Risk       : %.2f %s%s", riskMoney, ccy,
                          InpRiskMoney > 0.0 ? " (fixed)"
                                             : StringFormat(" (%.2f%%)", InpRiskPercent)));
   SetRow(6, sized ? StringFormat("LOT SIZE   : %.2f", lots)
                   : "LOT SIZE   : n/a (no data)", InpColorValue);
   SetRow(7, sized ? StringFormat("Real risk  : %.2f %s", actualRisk, ccy)
                   : "Real risk  : -");
   SetRow(8, TimeToString(TimeCurrent(), TIME_DATE | TIME_SECONDS) + " srv");

   ChartRedraw();
  }
//+------------------------------------------------------------------+
