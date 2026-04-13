//+------------------------------------------------------------------+
// Refactored: Sectioned and organized source code for readability
// Original file: SHOX_indikator2_v7.mq5
// New file: SHOX_indikator2_v7_clean.mq5
//+------------------------------------------------------------------+
//|                        SHOX ROBOT V1.6 Indikator                 |
//|                      SHOX  Trading System                        |
//|                  Copyright 2024-2025, SHOX AI                    |
//+------------------------------------------------------------------+

#property copyright   "SHOX AI Trading System"
#property link        "https://t.me/SHOX_EA"
#property version     "1.11 indikator"
#property description "══════════════════════════════════════════"
#property description "         🤖 SHOX ROBOT V1.6 indikator"
#property description "      Gann Square Trading System"
#property description "══════════════════════════════════════════"
#property description ""
#property description "📢 Telegram Kanal: https://t.me/SHOX_EA"
#property description ""
#property description "══════════════════════════════════════════"
#property description "⚠️ RISK OGOHLANTIRISHLARI:"
#property description "══════════════════════════════════════════"
#property description "• Forex va CFD savdosi yuqori riskli."
#property description "• Sarmoyangizni yo'qotish ehtimoli bor."
#property description "• Faqat yo'qotishga tayyor mablag' bilan savdo qiling."
#property description "• O'tmishdagi natijalar kelajakni kafolatlamaydi."
#property description "• Indikator faqat yordamchi vosita, mas'uliyat sizdа."
#property description ""
#property description "✅ Savdo qilishdan oldin demo hisobda sinab ko'ring!"
#property indicator_chart_window
#property indicator_plots 7
#property indicator_label1  "BUY Signal"
#property indicator_type1   DRAW_ARROW
#property indicator_color1  clrDodgerBlue
#property indicator_width1  2
#property indicator_label2  "SELL Signal"
#property indicator_type2   DRAW_ARROW
#property indicator_color2  clrOrangeRed
#property indicator_width2  2
#property indicator_label3  "Signal Strength"
#property indicator_type3   DRAW_LINE
#property indicator_color3  clrSilver
#property indicator_label4  "SL"
#property indicator_type4   DRAW_LINE
#property indicator_color4  clrRed
#property indicator_width4  1
#property indicator_label5  "TP1"
#property indicator_type5   DRAW_LINE
#property indicator_color5  clrLimeGreen
#property indicator_width5  1
#property indicator_label6  "TP2"
#property indicator_type6   DRAW_LINE
#property indicator_color6  clrTurquoise
#property indicator_width6  1
#property indicator_label7  "TP3"
#property indicator_type7   DRAW_LINE
#property indicator_color7  clrDodgerBlue
#property indicator_width7  1


//+------------------------------------------------------------------+
// SECTION 1: GLOBAL BUFFERS, SETTINGS, INPUTS
//+------------------------------------------------------------------+
double g_buyBuffer[];
double g_sellBuffer[];
double g_strengthBuffer[];
double g_slBuffer[];
double g_tp1Buffer[];
double g_tp2Buffer[];
double g_tp3Buffer[];

#define LICENSE_YEAR   2026
#define LICENSE_MONTH  4
#define LICENSE_DAY    20

 int   BoxWidth     = 2;                 // Border width
 color Color_0845   = clrRoyalBlue;      // 08:45-09:00
 color Color_1345   = clrDarkOrange;     // 13:45-14:00
 color Color_1700   = clrMediumSeaGreen; // 17:00-17:15
 color Color_0150   = clrMediumVioletRed; // 01:50-02:10
 color Color_0320   = clrYellowGreen;    // 03:20-03:45
// Broker UTC offset avtomatik aniqlanadi — qo'lda sozlash shart emas

//--- Sessiyalarni yoqish/o'chirish
input bool  Enable_0150    = true;             // Birinchi sessiya
input bool  Enable_0320    = true;             // Ikkinchi Sessiya
input bool  Enable_0845    = true;             // Uchinchi Sessiya
input bool  Enable_1345    = true;             // To'rtinchi sessiya'
input bool  Enable_1700    = true;             // Beshinchi Sessiya
//--- Tarix va signal sozlamalari
input int      HistoryDays         = 10;        // Tarix kunlari (3-30)
 input bool     ShowOnlyStrongSignals = false;    // Faqat kuchli signallarni ko'rsatish
 double   OptimalRangeMin     = 5.0;      // Optimal range min (signal kuchi uchun)
 double   OptimalRangeMax     = 35.0;     // Optimal range max (signal kuchi uchun)
 double   BadgeIdealRangeMin  = 4.0;      // Badge uchun ideal range min (punkt)
 double   BadgeIdealRangeMax  = 20.0;     // Badge uchun ideal range max (punkt)

//--- Kelajakdagi sessiya vertikal chiziqlar
 bool     ShowSessionVLines   = true;     // Sessiya vaqti vertikal chiziqlari (ON/OFF)
 int      VLinesFutureDays    = 5;        // Necha kun oldinga vertikal chiziq (1-14)

//--- Alert sozlamalari
input bool     EnableSoundAlert    = true;     // Ovozli alert (ON/OFF)
input bool     EnablePushNotification = true; // Push notification (ON/OFF)


// Broker UTC offset
int g_brokerOffset  = 0;
string g_detectMethod = "Auto(TimeGMT)"; // Avtomatik aniqlash usuli

// OnCalculate dagi rates_total — buffer indeks hisoblash uchun (WriteActiveSignalsToBuffers)
int g_ratesTotal = 0;

//+------------------------------------------------------------------+
// BROKER UTC OFFSET AVTOMATIK ANIQLASH
// Faqat TimeCurrent() - TimeGMT() usuli ishlatiladi.
// Bu MT5 ning barcha versiyalarida, har qanday brokerda to'g'ri ishlaydi.
// Hech qanday qo'lda sozlash talab qilinmaydi.
//+------------------------------------------------------------------+
int DetectBrokerOffset()
{
   datetime tc = TimeCurrent();
   datetime tg = TimeGMT();

   if(tc > 0 && tg > 0)
   {
      int offset = (int)MathRound((double)(tc - tg) / 3600.0);
      if(offset >= -12 && offset <= 14)
      {
         g_detectMethod = "Auto(TimeGMT)";
         Print("SHOX: Broker UTC offset avtomatik aniqlandi: UTC",
               (offset >= 0 ? "+" : ""), offset);
         return offset;
      }
   }

   // TimeGMT() ishlamagan holat (juda kam uchraydi) — UTC+0 fallback
   g_detectMethod = "Fallback(UTC+0)";
   Print("SHOX OGOHLANTIRISH: TimeGMT() dan offset aniqlab bo'lmadi. UTC+0 ishlatiladi.");
   return 0;
}

//+------------------------------------------------------------------+
datetime ToUTC(datetime brokerTime) { return brokerTime - g_brokerOffset * 3600; }

// Yil va oy berilganda, o'sha oyning 1-kuni UTC unix timestamp ni qaytaradi.
// StructToTime ISHLATILMAYDI — u broker TZ da ishlaydi, biz UTC kerak.
// Gregorian kalendar formulasi (Zeller yoki standart):
datetime UTC_MonthStart(int year, int mon)
{
   // Kunlar soni 1970.01.01 UTC dan (year, mon, 1) gacha
   // Sodda formula: har oy uchun kunlar yig'indisi
   int y = year; int m = mon;
   // Leapyear
   bool leap = ((y%4==0 && y%100!=0) || y%400==0);
   int daysInMonth[13] = {0,31,28,31,30,31,30,31,31,30,31,30,31};
   if(leap) daysInMonth[2] = 29;
   // 1970.01.01 dan (y,m,1) gacha kunlar
   long days = 0;
   for(int yr = 1970; yr < y; yr++)
   {
      bool ly = ((yr%4==0 && yr%100!=0) || yr%400==0);
      days += ly ? 366 : 365;
   }
   for(int mo = 1; mo < m; mo++) days += daysInMonth[mo];
   return (datetime)(days * 86400);
}

// UTC unix timestamp uchun haftaning kuni: 0=Yakshanba, 1=Dushanba, ..., 6=Shanba
// 1970.01.01 Payshanba (4) edi
int UTC_DayOfWeek(datetime utcTime)
{
   long days = (long)utcTime / 86400;
   return (int)((days + 4) % 7); // 4 = Payshanba offset
}

// Berlin DST: Mart oxirgi yakshanbasi 01:00 UTC dan Okt oxirgi yakshanbasi 01:00 UTC gacha
int GetBerlinOffset(datetime utcTime)
{
   // utcTime dan yilni topish (taxminiy, keyin aniqlaymiz)
   // 365.25 kun/yil taxmin
   int year = 1970 + (int)((long)utcTime / 31557600);
   // Mart 31, soat 01:00 UTC
   datetime march31_01 = UTC_MonthStart(year, 3) + 30*86400 + 3600; // 30 kun (1-31) + 1 soat
   int dow_m = UTC_DayOfWeek(march31_01);
   datetime dstStart = march31_01 - (datetime)(dow_m * 86400); // oxirgi yakshanba
   // Oktabr 31, soat 01:00 UTC
   datetime oct31_01 = UTC_MonthStart(year, 10) + 30*86400 + 3600;
   int dow_o = UTC_DayOfWeek(oct31_01);
   datetime dstEnd = oct31_01 - (datetime)(dow_o * 86400); // oxirgi yakshanba
   return (utcTime >= dstStart && utcTime < dstEnd) ? 2 : 1;
}

datetime ToBerlinTime(datetime brokerTime)
{
   datetime utc = ToUTC(brokerTime);
   return utc + GetBerlinOffset(utc) * 3600;
}

// berlinTime uchun O'SHA VAQTNING DST sini ishlatadi (hozirgi vaqtning emas)
datetime ToBrokerTime(datetime berlinTime)
{
   // berlinTime → UTC: iterativ (DST chegara ambiguity uchun)
   datetime utcGuess = berlinTime - 2 * 3600;
   datetime utcFinal = berlinTime - GetBerlinOffset(utcGuess) * 3600;
   utcFinal          = berlinTime - GetBerlinOffset(utcFinal)  * 3600;
   return utcFinal + g_brokerOffset * 3600;
}

// dateStr = Berlin SANASI ("YYYY.MM.DD"), sessionH:sessionM = Berlin vaqti
// StringToTime ISHLATILMAYDI — u broker TZ da ishlaydi
datetime BerlinSessionToBroker(string dateStr, int sessionH, int sessionM)
{
   // dateStr dan yil/oy/kun ajratib olamiz
   int year = (int)StringToInteger(StringSubstr(dateStr, 0, 4));
   int mon  = (int)StringToInteger(StringSubstr(dateStr, 5, 2));
   int day  = (int)StringToInteger(StringSubstr(dateStr, 8, 2));
   // O'sha kun UTC midnight (unix epoch dan)
   datetime utcMidnight = UTC_MonthStart(year, mon) + (datetime)((day-1) * 86400);
   // Berlin sessiya vaqti UTC da
   datetime utcSession  = utcMidnight + (datetime)(sessionH * 3600 + sessionM * 60);
   // Berlin UTC+1 yoki UTC+2 — o'sha vaqt uchun aniqlash
   int berlinOff = GetBerlinOffset(utcSession - 2*3600); // taxminiy UTC dan offset
   berlinOff     = GetBerlinOffset(utcSession - berlinOff*3600); // aniqlashtirish
   // Berlin sessiya UTC = utcMidnight + session - 0 (chunki utcMidnight allaqachon UTC)
   // Lekin Berlin 00:00 = UTC (00:00 - berlinOff), demak Berlin sessionH:M = UTC (sessionH:M - berlinOff)
   datetime utcSessionFinal = utcMidnight + (datetime)(sessionH*3600 + sessionM*60) - (datetime)(berlinOff*3600);
   // UTC → broker
   return utcSessionFinal + (datetime)(g_brokerOffset * 3600);
}

void UpdateIndicatorBuffers()
{
   // SetIndexBuffer bilan bog'langan bufferlarni ArrayResize qilish man etilgan
   // MT5 ularni avtomatik boshqaradi — bu funksiya endi kerak emas
}

//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
// SECTION 2: SESSION STATE AND PANEL DATA STRUCTURES
//+------------------------------------------------------------------+
struct SessionState
{
   string   dateStr;
   double   high;
   double   low;
   datetime boxStart;
   datetime boxEnd;      // karopka tugash vaqti (breakout chiziq boshi)
   string   brkHighName; // breakout high chiziq nomi
   string   brkLowName;  // breakout low chiziq nomi
   int      fiboDir;     // 1=buy, -1=sell, 0=yo'q
   bool     fiboHit;
   int      fiboCount;
   bool     signalDrawn; // strelka + SL/TP allaqachon chizilganmi
   string   sigPfx;      // joriy signal ob'ektlar prefiksi
   double   sigSL;       // SL narxi
   double   sigTP1;      // TP1 narxi
   double   sigTP2;      // TP2 narxi
   double   sigTP3;      // TP3 narxi
   int      sigDir;      // signal yo'nalishi (1=buy, -1=sell)
   bool     sigActive;   // chiziqlar hali cho'zilmoqdami (TP3 yoki SL gacha)
   datetime sigTime;     // signal boshlanish vaqti
   int      sigPhase;    // 0=yangi, 1=TP1 urildi, 2=TP2 urildi, 3=TP3 tugadi
   bool     sigSlHit;    // SL urilgan
   datetime sigHitTime;  // oxirgi muhim voqea vaqti
   datetime frSl, frTp1, frTp2, frTp3; // muzlatilgan chiziq tugashi (0=cho'zilmoqda)
   bool     sigLinesFromHistory;       // RunHistorical chizgan — jonli cho'zilishni iTime(0) bilan bekor qilmaslik
   double   lastRangeClose;             // oxirgi session range shamining close qiymati
   double   firstPostRangeClose;        // range aniqlangandan keyingi birinchi sham yopilishi
   int      sigBarIndex;               // signal chiqqan barlning rates_total indeksi (buffer uchun)
   double   sigEntryPrice;             // signal entry narxi (buffer yangilash uchun)
   double   sigRange;                  // signal range (buffer yangilash uchun)
};

SessionState S0845, S1345, S1700, S0150, S0320;

// Panel statistika
struct PanelStats
{
   int totalSignals;
   int buyCount;
   int sellCount;
   int tp1Hit;
   int tp2Hit;
   int tp3Hit;
   int slHit;
};
PanelStats g_stats;
void InitStats() { g_stats.totalSignals=0; g_stats.buyCount=0; g_stats.sellCount=0; g_stats.tp1Hit=0; g_stats.tp2Hit=0; g_stats.tp3Hit=0; g_stats.slHit=0; }

// Litsenziya holati
bool     g_licenseValid   = false;
string   g_licenseExpiry  = "";

#define PNL_PFX "SHOX_PNL_"

bool     g_panelVisible      = true;
bool     g_helpVisible       = false;
datetime g_popupExpire       = 0;
string   g_popupText         = "";

struct SignalHistoryItem
{
   string time;
   string dir;
   string label;
   string result;
   string range;
   color  signalColor;
   string strength;
};
SignalHistoryItem g_signalHistory[10];
int g_signalHistoryCount = 0;
const int HISTORY_MAX = 6;


//+------------------------------------------------------------------+
// SECTION 3: SIGNAL STRENGTH AND RANGE HELPERS
//+------------------------------------------------------------------+
color ARGB(int a, int r, int g, int b)
{
   return (color)(((uint)a << 24) | ((uint)r << 16) | ((uint)g << 8) | (uint)b);
}

//+------------------------------------------------------------------+
// Signal kuchini hisoblash (range asosida)
//+------------------------------------------------------------------+
enum SIGNAL_STRENGTH { STRENGTH_WEAK, STRENGTH_NORMAL, STRENGTH_STRONG };
SIGNAL_STRENGTH GetSignalStrength(double range)
{
   if(range < OptimalRangeMin) return STRENGTH_WEAK;
   if(range > OptimalRangeMax) return STRENGTH_STRONG;
   return STRENGTH_NORMAL;
}

string GetSignalStrengthText(SIGNAL_STRENGTH strength)
{
   switch(strength)
   {
      case STRENGTH_WEAK:   return "Kuchsiz";
      case STRENGTH_NORMAL: return "Normal";
      case STRENGTH_STRONG: return "Kuchli";
   }
   return "Noma'lum";
}

color GetSignalStrengthColor(SIGNAL_STRENGTH strength)
{
   switch(strength)
   {
      case STRENGTH_WEAK:   return clrOrangeRed;
      case STRENGTH_NORMAL: return clrLimeGreen;
      case STRENGTH_STRONG: return clrDodgerBlue;
   }
   return clrGray;
}

//+------------------------------------------------------------------+
// Range baza asosida signalni kuchli deb baholash
//+------------------------------------------------------------------+
bool IsStrongRangeClose(double rangeHigh, double rangeLow,
                          double lastClose, double requiredPercent = 0.10)
{
   double range = rangeHigh - rangeLow;
   if(range <= 0.0) return false;
   if(range < BadgeIdealRangeMin || range > BadgeIdealRangeMax) return false;

   double lowerLimit = rangeLow + range * requiredPercent;
   double upperLimit = rangeHigh - range * requiredPercent;
   return(lastClose >= lowerLimit && lastClose <= upperLimit);
}

bool IsFirstPostRangeCandleNotBreakout(double rangeHigh, double rangeLow,
                                        double firstClose)
{
   if(firstClose <= 0.0) return false;
   double range = rangeHigh - rangeLow;
   if(range <= 0.0) return false;

   double filter127buy  = rangeHigh + range * 0.27;
   double filter127sell = rangeLow  - range * 0.27;
   if(firstClose > rangeHigh && firstClose < filter127buy) return false;
   if(firstClose < rangeLow && firstClose > filter127sell) return false;
   return true;
}

bool ShouldDisplaySignal(bool strongSignal)
{
   return(!ShowOnlyStrongSignals || strongSignal);
}

bool IsStrongSignal(double high, double low, double lastRangeClose, double firstPostRangeClose)
{
   return IsStrongRangeClose(high, low, lastRangeClose)
          && IsFirstPostRangeCandleNotBreakout(high, low, firstPostRangeClose);
}


//+------------------------------------------------------------------+
// SECTION 4: OBJECT DRAWING HELPERS
//+------------------------------------------------------------------+
void DrawSignalBadge(string pfx, datetime sigTime, double sigPrice, double tp1,
                     int dir, color sigColor)
{
   string badgeName = pfx + "_badge";
   if(ObjectFind(0, badgeName) >= 0) return;

   double arrowPrice = (dir == 1) ? sigPrice - (tp1 - sigPrice) * 0.8
                                   : sigPrice + (sigPrice - tp1) * 0.8;
   double range = MathAbs(tp1 - sigPrice);
   double minOffset = SymbolInfoDouble(Symbol(), SYMBOL_POINT) * 40.0;
   double offset = MathMax(range * 0.50, minOffset);
   double badgePrice = (dir == 1) ? arrowPrice - offset : arrowPrice + offset;

   ObjectCreate(0, badgeName, OBJ_TEXT, 0, sigTime, badgePrice);
   ObjectSetString (0, badgeName, OBJPROP_TEXT,      "★");
   ObjectSetInteger(0, badgeName, OBJPROP_COLOR,     sigColor);
   ObjectSetInteger(0, badgeName, OBJPROP_FONTSIZE,  14);
   ObjectSetInteger(0, badgeName, OBJPROP_SELECTABLE,false);
   ObjectSetInteger(0, badgeName, OBJPROP_HIDDEN,    false);
   ObjectSetInteger(0, badgeName, OBJPROP_BACK,      false);
   ObjectSetInteger(0, badgeName, OBJPROP_ANCHOR,    dir == 1 ? ANCHOR_TOP : ANCHOR_BOTTOM);
}

//+------------------------------------------------------------------+
// Alert va notification yuborish
//+------------------------------------------------------------------+
void SendAlerts(string sessionLabel, int dir, double entryPrice, double range)
{
   SIGNAL_STRENGTH strength = GetSignalStrength(range);
   string dirStr = (dir == 1) ? "BUY" : "SELL";
   string strengthStr = GetSignalStrengthText(strength);
   string message = StringFormat("SHOX Signal [%s] %s | Narx: %.5f | Range: %.2f | Kuch: %s",
                                 sessionLabel, dirStr, entryPrice, range, strengthStr);

   // Signal tarixi va pop-up
   AddSignalHistory(sessionLabel, dir, range, "ACTIVE");
   ShowPopup(StringFormat("%s %s signal | Range: %.2f | %s", sessionLabel, dirStr, range, strengthStr), 4);

   // Ovozli alert
   if(EnableSoundAlert)
   {
      Alert(message);
      PlaySound("alert.wav");  // MT5 ning default tovushi
   }

   // Push notification
   if(EnablePushNotification)
   {
      SendNotification(message);
   }
}

//+------------------------------------------------------------------+
// Muddat tekshirish
// Quyidagi sanani o'zgartiring — shu kungacha ishlaydi
//+------------------------------------------------------------------+


//+------------------------------------------------------------------+
// SECTION 5: LICENSE, TIME CONVERSION, AND BROKER OFFSET HELPERS
//+------------------------------------------------------------------+
bool ValidateLicense()
{
   if(MQLInfoInteger(MQL_TESTER)) return true;

   g_licenseExpiry = StringFormat("%04d.%02d.%02d", LICENSE_YEAR, LICENSE_MONTH, LICENSE_DAY);

   MqlDateTime dtNow;
   TimeCurrent(dtNow);
   int nowVal = dtNow.year * 10000 + dtNow.mon * 100 + dtNow.day;
   int expVal = LICENSE_YEAR * 10000 + LICENSE_MONTH * 100 + LICENSE_DAY;

   return (nowVal <= expVal);
}

//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
// SECTION 6: SESSION CONTROL UTILITIES
//+------------------------------------------------------------------+
void InitSession(SessionState &s)
{
   s.dateStr    = "";
   s.high       = 0;
   s.low        = 0;
   s.boxStart   = 0;
   s.boxEnd     = 0;
   s.brkHighName= "";
   s.brkLowName = "";
   s.fiboDir    = 0;
   s.fiboHit    = false;
   s.fiboCount  = 0;
   s.signalDrawn= false;
   s.sigPfx     = "";
   s.sigSL      = 0;
   s.sigTP1     = 0;
   s.sigTP2     = 0;
   s.sigTP3     = 0;
   s.sigDir     = 0;
   s.sigActive  = false;
   s.sigTime    = 0;
   s.sigPhase   = 0;
   s.sigSlHit   = false;
   s.sigHitTime = 0;
   s.frSl = s.frTp1 = s.frTp2 = s.frTp3 = 0;
   s.sigLinesFromHistory = false;
   s.lastRangeClose = 0.0;
   s.firstPostRangeClose = 0.0;
   s.sigBarIndex    = -1;
   s.sigEntryPrice  = 0.0;
   s.sigRange       = 0.0;
}

void StopSessionIfActive(SessionState &s, string targetDate, datetime cutTime)
{
   if(s.sigActive && s.dateStr == targetDate)
      StopSessionSignal(s, cutTime);
}

void StopSessionIfActiveForDates(SessionState &s, string dateA, string dateB, datetime cutTime)
{
   if(s.sigActive && (s.dateStr == dateA || s.dateStr == dateB))
      StopSessionSignal(s, cutTime);
}

void FinalizeSessionForNewDay(SessionState &s, datetime newStart)
{
   if(s.brkHighName != "")
   {
      if(ObjectFind(0, s.brkHighName) >= 0)
         ObjectSetInteger(0, s.brkHighName, OBJPROP_TIME, 1, newStart);
      if(ObjectFind(0, s.brkLowName) >= 0)
         ObjectSetInteger(0, s.brkLowName,  OBJPROP_TIME, 1, newStart);
   }

   if(StringLen(s.sigPfx) > 0 && s.sigActive)
      StopSessionSignal(s, newStart);

   InitSession(s);
}

//+------------------------------------------------------------------+
// Yashirin ob'ektni yaratish yordamchisi
//+------------------------------------------------------------------+
void SetHidden(string name)
{
   ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
   ObjectSetInteger(0, name, OBJPROP_HIDDEN,     true);  // ob'ekt ro'yxatdan ham yashiriladi
}

//+------------------------------------------------------------------+
// Strelka chizish
//+------------------------------------------------------------------+
void DrawArrow(string name, color col, datetime t, double price, int dir)
{
   if(ObjectFind(0, name) >= 0) return;
   ObjectCreate(0, name, OBJ_ARROW, 0, t, price);
   // dir=1 BUY: pastdan yuqoriga ko'rsatuvchi strelka (233)
   // dir=-1 SELL: yuqoridan pastga ko'rsatuvchi strelka (234)
   ObjectSetInteger(0, name, OBJPROP_ARROWCODE, dir == 1 ? 233 : 234);
   ObjectSetInteger(0, name, OBJPROP_COLOR,     col);
   ObjectSetInteger(0, name, OBJPROP_WIDTH,     4);
   ObjectSetInteger(0, name, OBJPROP_SELECTABLE,false);
   ObjectSetInteger(0, name, OBJPROP_HIDDEN,    false);
   // Strelkani sham ustiga/ostiga joylashtirish
   ObjectSetInteger(0, name, OBJPROP_ANCHOR,    dir == 1 ? ANCHOR_TOP : ANCHOR_BOTTOM);
}

//+------------------------------------------------------------------+
// Gorizontal chiziq — startTime dan endPrice chiziqli uzunlikda
// Faqat startTime dan endTime gacha cho'ziladi (trend liniya)
//+------------------------------------------------------------------+
void DrawLine(string name, color col, int width,
              datetime t1, double p1, datetime t2, double p2,
              ENUM_LINE_STYLE style = STYLE_DASH)
{
   if(ObjectFind(0, name) >= 0)
   {
      ObjectSetInteger(0, name, OBJPROP_TIME,  0, t1);
      ObjectSetDouble (0, name, OBJPROP_PRICE, 0, p1);
      ObjectSetInteger(0, name, OBJPROP_TIME,  1, t2);
      ObjectSetDouble (0, name, OBJPROP_PRICE, 1, p2);
      ObjectSetInteger(0, name, OBJPROP_COLOR, col);
      ObjectSetInteger(0, name, OBJPROP_WIDTH, width);
      ObjectSetInteger(0, name, OBJPROP_STYLE, style);
      return;
   }
   ObjectCreate(0, name, OBJ_TREND, 0, t1, p1, t2, p2);
   ObjectSetInteger(0, name, OBJPROP_COLOR,     col);
   ObjectSetInteger(0, name, OBJPROP_WIDTH,     width);
   ObjectSetInteger(0, name, OBJPROP_STYLE,     style);
   ObjectSetInteger(0, name, OBJPROP_RAY_RIGHT, false);
   ObjectSetInteger(0, name, OBJPROP_SELECTABLE,false);
   ObjectSetInteger(0, name, OBJPROP_HIDDEN,    false);
}

//+------------------------------------------------------------------+
// Signal ob'ektlarini chizish: strelka + SL + 3xTP
//+------------------------------------------------------------------+
void DrawSignal(string pfx, color col, int dir,
                datetime sigTime, double sigPrice,
                double slPrice,
                double tp1, double tp2, double tp3,
                bool strongSignal = false)
{
   // BUY = ko'k, SELL = qizil
   color sigColor = (dir == 1) ? clrDodgerBlue : clrRed;
   color slColor  = (dir == 1) ? clrDodgerBlue : clrRed;  // SL = signal rangi bilan bir xil

   // Strelkani breakout shamining open narxidan bir oz yuqori/pastga
   double arrowPrice = (dir == 1) ? sigPrice - (tp1 - sigPrice) * 0.8
                                  : sigPrice + (sigPrice - tp1) * 0.8;
   DrawArrow(pfx + "_arrow", sigColor, sigTime, arrowPrice, dir);

   if(strongSignal)
      DrawSignalBadge(pfx, sigTime, sigPrice, tp1, dir, sigColor);

   // Boshlang'ich uzunlik: 15 sham (keyin har tick cho'ziladi)
   datetime endTime = sigTime + 25 * PeriodSeconds(PERIOD_M1);

   // SL chiziq — qalinroq, boshqa uslub
   DrawLine(pfx + "_sl",  slColor,   2, sigTime, slPrice, endTime, slPrice, STYLE_DASHDOTDOT);

   // TP chiziqlar — signal rangi, TP1 jonli va aniq chiziq
   DrawLine(pfx + "_tp1", sigColor,  2, sigTime, tp1, endTime, tp1, STYLE_SOLID);
   DrawLine(pfx + "_tp2", sigColor,  1, sigTime, tp2, endTime, tp2, STYLE_DOT);
   DrawLine(pfx + "_tp3", sigColor,  1, sigTime, tp3, endTime, tp3, STYLE_DASH);

   // Chiziq nomlari (signal shamida, chapda)
   string lblNames [4]; lblNames[0]=pfx+"_sl_lbl"; lblNames[1]=pfx+"_tp1_lbl"; lblNames[2]=pfx+"_tp2_lbl"; lblNames[3]=pfx+"_tp3_lbl";
   double lblPrices[4]; lblPrices[0]=slPrice; lblPrices[1]=tp1; lblPrices[2]=tp2; lblPrices[3]=tp3;
   string lblTexts [4]; lblTexts[0]="SL"; lblTexts[1]="TP1"; lblTexts[2]="TP2"; lblTexts[3]="TP3";
   color  lblColors[4]; lblColors[0]=slColor; lblColors[1]=sigColor; lblColors[2]=sigColor; lblColors[3]=sigColor;
   for(int i = 0; i < 4; i++)
   {
      if(ObjectFind(0, lblNames[i]) >= 0) continue;
      ObjectCreate(0, lblNames[i], OBJ_TEXT, 0, sigTime, lblPrices[i]);
      ObjectSetString (0, lblNames[i], OBJPROP_TEXT,      lblTexts[i]);
      ObjectSetInteger(0, lblNames[i], OBJPROP_COLOR,     lblColors[i]);
      ObjectSetInteger(0, lblNames[i], OBJPROP_FONTSIZE,  8);
     // ObjectSetInteger(0, lblNames[i], OBJPROP_BOLD,      true);
      ObjectSetInteger(0, lblNames[i], OBJPROP_SELECTABLE,false);
      ObjectSetInteger(0, lblNames[i], OBJPROP_HIDDEN,    false);
   }

   ChartRedraw(0);
}

// WriteSignalBuffers o'chirildi — buffer boshqaruvi WriteActiveSignalsToBuffers() ga ko'chirildi

string BuildSignalPrefix(string boxLabel, string dateStr, int count)
{
   return "Sig_" + boxLabel + "_" + dateStr + "_" + IntegerToString(count);
}

bool CreateSignal(SessionState &s, string boxLabel, color boxColor, int dir, datetime sigTime,
                  double entryPrice, double sl, double tp1, double tp2, double tp3, double range)
{
   string pfx = BuildSignalPrefix(boxLabel, s.dateStr, s.fiboCount);
   bool strongSignal = IsStrongSignal(s.high, s.low, s.lastRangeClose, s.firstPostRangeClose);

   if(!ShouldDisplaySignal(strongSignal))
      return false;

   DrawSignal(pfx, boxColor, dir, sigTime, entryPrice, sl, tp1, tp2, tp3, strongSignal);

   // Signal ma'lumotlarini sessiyaga saqlash — buffer OnCalculate dan yoziladi
   s.sigPfx        = pfx;
   s.sigSL         = sl;
   s.sigTP1        = tp1;
   s.sigTP2        = tp2;
   s.sigTP3        = tp3;
   s.sigDir        = dir;
   s.sigActive     = true;
   s.sigTime       = sigTime;
   s.sigPhase      = 0;
   s.sigSlHit      = false;
   s.frSl = s.frTp1 = s.frTp2 = s.frTp3 = 0;
   s.sigHitTime    = 0;
   s.sigLinesFromHistory = false;
   s.sigBarIndex   = -1;
   s.sigEntryPrice = entryPrice;
   s.sigRange      = range;

   int bufIndex = iBarShift(Symbol(), PERIOD_CURRENT, sigTime, false);
   if(bufIndex < 1) bufIndex = 1;
   Print("SHOX: CreateSignal preparing buffers. sigTime=", TimeToString(sigTime, TIME_DATE|TIME_SECONDS),
         " entry=", entryPrice, " sl=", sl, " tp1=", tp1,
         " tp2=", tp2, " tp3=", tp3, " bufIndex=", bufIndex,
         " g_ratesTotal=", g_ratesTotal);

   // Indicator bufferlarini hozirgina to'ldiramiz — robot iCustom orqali qiymatni o'qishi uchun.
   WriteSignalBuffersByTime(sigTime, dir, entryPrice, sl, tp1, tp2, tp3, range);

   if(bufIndex >= 0 && bufIndex < g_ratesTotal)
      s.sigBarIndex = bufIndex;

   if(s.brkHighName != "")
   {
      if(ObjectFind(0, s.brkHighName) >= 0) ObjectSetInteger(0, s.brkHighName, OBJPROP_TIME, 1, sigTime);
      if(ObjectFind(0, s.brkLowName)  >= 0) ObjectSetInteger(0, s.brkLowName,  OBJPROP_TIME, 1, sigTime);
   }

   Print(StringFormat("[Signal_%s] %s | SL=%.5f | TP1=%.5f | TP2=%.5f | TP3=%.5f",
         boxLabel, (dir == 1 ? "BUY" : "SELL"), sl, tp1, tp2, tp3));
   SendAlerts(boxLabel, dir, entryPrice, range);
   return true;
}

//+------------------------------------------------------------------+
// TP/SL urilgan joyda marker va label chizish
//+------------------------------------------------------------------+
void DrawHitMarker(string pfx, datetime hitTime, double hitPrice, string text, color col)
{
   string markerName = pfx + "_hit";
   if(ObjectFind(0, markerName) < 0)
   {
      ObjectCreate(0, markerName, OBJ_ARROW, 0, hitTime, hitPrice);
      ObjectSetInteger(0, markerName, OBJPROP_ARROWCODE, 159);
      ObjectSetInteger(0, markerName, OBJPROP_COLOR,     col);
      ObjectSetInteger(0, markerName, OBJPROP_WIDTH,     2);
      ObjectSetInteger(0, markerName, OBJPROP_SELECTABLE,false);
      ObjectSetInteger(0, markerName, OBJPROP_HIDDEN,    false);
   }
   string lblName = pfx + "_hit_lbl";
   if(ObjectFind(0, lblName) < 0)
   {
      ObjectCreate(0, lblName, OBJ_TEXT, 0, hitTime, hitPrice);
      ObjectSetString (0, lblName, OBJPROP_TEXT,      text);
      ObjectSetInteger(0, lblName, OBJPROP_COLOR,     col);
      ObjectSetInteger(0, lblName, OBJPROP_FONTSIZE,  8);
      ObjectSetInteger(0, lblName, OBJPROP_SELECTABLE,false);
      ObjectSetInteger(0, lblName, OBJPROP_HIDDEN,    false);
   }
}

//+------------------------------------------------------------------+
// Barcha SL/TP chiziqlarini bir vaqtda kesish (yangi signal vaqti)
//+------------------------------------------------------------------+
void CutAllSignalLinesAt(string pfx, datetime t)
{
   if(StringLen(pfx) < 1) return;
   string lnames[4];
   lnames[0] = pfx + "_sl";
   lnames[1] = pfx + "_tp1";
   lnames[2] = pfx + "_tp2";
   lnames[3] = pfx + "_tp3";
   for(int j = 0; j < 4; j++)
      if(ObjectFind(0, lnames[j]) >= 0)
         ObjectSetInteger(0, lnames[j], OBJPROP_TIME, 1, t);
}

//+------------------------------------------------------------------+
// Faqat hali aktiv qolgan chiziqlarni kesish.
// Oldinroq TP/SL da muzlagan chiziqlar o'z vaqtida qoladi.
// Phase tekshiriladi: agar SL va TP1 allaqachon muzlagan bo'lsa (frSl > 0, frTp1 > 0),
// ularni qayta o'zgartirma — faqat frTp2/frTp3 ni muzlat (agar hali 0 bo'lsa).
//+------------------------------------------------------------------+
void FreezeRemainingSignalLines(string pfx, datetime sigTime, datetime cutTime,
                                datetime &frSl, datetime &frTp1, datetime &frTp2, datetime &frTp3)
{
   if(StringLen(pfx) < 1) return;

   datetime freezeTime = (datetime)MathMax((long)cutTime, (long)sigTime);
   if((long)freezeTime <= (long)sigTime)
      freezeTime = (datetime)((long)sigTime + PeriodSeconds(PERIOD_M1));

   // Faqat hali muzlatilmagan chiziqlarni muzlat (fr* == 0)
   // Allaqachon muzlagan chiziqlar (fr* > 0) o'z vaqtida qoladi
   if(frSl  == 0) frSl  = freezeTime;
   if(frTp1 == 0) frTp1 = freezeTime;
   if(frTp2 == 0) frTp2 = freezeTime;
   if(frTp3 == 0) frTp3 = freezeTime;

   ApplyStagedLineEndsForPfx(pfx, sigTime, frSl, frTp1, frTp2, frTp3, freezeTime, false);
}

void StopSessionSignal(SessionState &s, datetime cutTime)
{
   if(StringLen(s.sigPfx) < 1 || !s.signalDrawn)
      return;

   FreezeRemainingSignalLines(s.sigPfx, s.sigTime, cutTime, s.frSl, s.frTp1, s.frTp2, s.frTp3);
   s.sigActive = false;
   s.sigLinesFromHistory = false;
   if(s.sigHitTime == 0)
      s.sigHitTime = cutTime;
}

string PreviousDateString(string dateStr)
{
   if(StringLen(dateStr) < 8)
      return "";

   datetime dayMidnight = StringToTime(dateStr + " 00:00");
   if(dayMidnight <= 0)
      return "";

   MqlDateTime prevDt;
   TimeToStruct(dayMidnight - 86400, prevDt);
   return StringFormat("%04d.%02d.%02d", prevDt.year, prevDt.mon, prevDt.day);
}

bool IsSessionEnabled(string sessionLabel)
{
   if(sessionLabel == "0150") return Enable_0150;
   if(sessionLabel == "0320") return Enable_0320;
   if(sessionLabel == "0845") return Enable_0845;
   if(sessionLabel == "1345") return Enable_1345;
   if(sessionLabel == "1700") return Enable_1700;
   return false;
}

void StopSessionStateForDateIfActive(string sessionLabel, string targetDate, datetime cutTime)
{
   if(StringLen(targetDate) < 8)
      return;

   if(sessionLabel == "0150")
   {
      if(S0150.sigActive && S0150.dateStr == targetDate)
         StopSessionSignal(S0150, cutTime);
      return;
   }

   if(sessionLabel == "0320")
   {
      if(S0320.sigActive && S0320.dateStr == targetDate)
         StopSessionSignal(S0320, cutTime);
      return;
   }

   if(sessionLabel == "0845")
   {
      if(S0845.sigActive && S0845.dateStr == targetDate)
         StopSessionSignal(S0845, cutTime);
      return;
   }

   if(sessionLabel == "1345")
   {
      if(S1345.sigActive && S1345.dateStr == targetDate)
         StopSessionSignal(S1345, cutTime);
      return;
   }

   if(sessionLabel == "1700")
   {
      if(S1700.sigActive && S1700.dateStr == targetDate)
         StopSessionSignal(S1700, cutTime);
      return;
   }
}

void CutSessionForDate(string sessionLabel, string targetDate, datetime cutTime)
{
   if(!IsSessionEnabled(sessionLabel) || StringLen(targetDate) < 8)
      return;

   CutAllSessionSignalsForDateAt(sessionLabel, targetDate, cutTime);
   StopSessionStateForDateIfActive(sessionLabel, targetDate, cutTime);
}

void ApplyHistoricalSessionCutoff(string boxLabel, string dateStr, datetime cutTime)
{
   string prevDateStr = PreviousDateString(dateStr);

   if(boxLabel == "0150")
   {
      CutSessionForDate("1700", prevDateStr, cutTime);
      CutSessionForDate("1345", prevDateStr, cutTime);
      CutSessionForDate("0845", prevDateStr, cutTime);
      CutSessionForDate("0320", prevDateStr, cutTime);
      return;
   }

   if(boxLabel == "0320")
   {
      CutSessionForDate("0150", dateStr, cutTime);
      CutSessionForDate("1700", prevDateStr, cutTime);
      CutSessionForDate("1345", prevDateStr, cutTime);
      CutSessionForDate("0845", prevDateStr, cutTime);
      return;
   }

   if(boxLabel == "0845")
   {
      CutSessionForDate("0320", dateStr, cutTime);
      CutSessionForDate("0150", dateStr, cutTime);
      CutSessionForDate("1700", prevDateStr, cutTime);
      CutSessionForDate("1345", prevDateStr, cutTime);
      return;
   }

   if(boxLabel == "1345")
   {
      CutSessionForDate("0845", dateStr, cutTime);
      CutSessionForDate("0320", dateStr, cutTime);
      CutSessionForDate("0150", dateStr, cutTime);
      CutSessionForDate("1700", prevDateStr, cutTime);
      return;
   }

   if(boxLabel == "1700")
   {
      CutSessionForDate("1345", dateStr, cutTime);
      CutSessionForDate("0845", dateStr, cutTime);
      CutSessionForDate("0320", dateStr, cutTime);
      CutSessionForDate("0150", dateStr, cutTime);
      return;
   }
}

//+------------------------------------------------------------------+
// Kelajakdagi N kun uchun sessiya vertikal chiziqlarini chizish
// Har sessiyaning karopka tugash vaqtiga (ya'ni signal chiqishi kutilgan vaqtga) vertikal chiziq
//+------------------------------------------------------------------+
void DrawSessionVLines()
{
   if(!ShowSessionVLines) return;

   // Avval eski VLine ob'ektlarini tozala
   for(int i = ObjectsTotal(0) - 1; i >= 0; i--)
   {
      string nm = ObjectName(0, i);
      if(StringFind(nm, "VLine_") == 0)
         ObjectDelete(0, nm);
   }

   // Sessiya ta'riflari: {Berlin soat, daqiqa (signal kutilgan vaqt), nomi, rangi}
   // Signal karopka tugagandan keyin chiqadi — karopka tugash vaqtini ko'rsatamiz
   struct SessInfo { int h; int m; string label; color col; };
   SessInfo sessions[5];
   sessions[0].h=2;  sessions[0].m=10; sessions[0].label="0150"; sessions[0].col=Color_0150;
   sessions[1].h=3;  sessions[1].m=45; sessions[1].label="0320"; sessions[1].col=Color_0320;
   sessions[2].h=9;  sessions[2].m=0;  sessions[2].label="0845"; sessions[2].col=Color_0845;
   sessions[3].h=14; sessions[3].m=0;  sessions[3].label="1345"; sessions[3].col=Color_1345;
   sessions[4].h=17; sessions[4].m=15; sessions[4].label="1700"; sessions[4].col=Color_1700;

   datetime now_berlin = ToBerlinTime(TimeCurrent());
   MqlDateTime nowDt;
   TimeToStruct(now_berlin, nowDt);
   int nowMin = nowDt.hour * 60 + nowDt.min;

   int days = MathMin(MathMax(VLinesFutureDays, 1), 14);

   for(int d = 0; d <= days; d++)
   {
      datetime dayBerlin = now_berlin + d * 86400;
      MqlDateTime dt;
      TimeToStruct(dayBerlin, dt);

      // Dam olish kunlarini o'tkazib yuborish
      if(dt.day_of_week == 0 || dt.day_of_week == 6) continue;

      string dateStr = StringFormat("%04d.%02d.%02d", dt.year, dt.mon, dt.day);

      for(int s = 0; s < 5; s++)
      {
         if(!IsSessionEnabled(sessions[s].label)) continue;

         // Berlin vaqtini broker vaqtiga to'g'ri o'tkazish
         datetime brokerTime = BerlinSessionToBroker(dateStr, sessions[s].h, sessions[s].m);

         // O'tib ketgan vaqtlarni chizmaslik
         if(brokerTime <= TimeCurrent()) continue;

         string vname = "VLine_" + sessions[s].label + "_" + dateStr;

         if(ObjectFind(0, vname) >= 0) continue;

         ObjectCreate(0, vname, OBJ_VLINE, 0, brokerTime, 0);
         ObjectSetInteger(0, vname, OBJPROP_COLOR,     sessions[s].col);
         ObjectSetInteger(0, vname, OBJPROP_STYLE,     STYLE_DOT);
         ObjectSetInteger(0, vname, OBJPROP_WIDTH,     1);
         ObjectSetInteger(0, vname, OBJPROP_SELECTABLE,false);
         ObjectSetInteger(0, vname, OBJPROP_HIDDEN,    false);
         ObjectSetInteger(0, vname, OBJPROP_BACK,      true);  // Grafik orqasida
         ObjectSetString (0, vname, OBJPROP_TOOLTIP,
            sessions[s].label + "  " + dateStr +
            "  (Berlin " + IntegerToString(sessions[s].h) + ":" +
            StringFormat("%02d", sessions[s].m) + ")");
      }
   }
   ChartRedraw(0);
}

void CutSignalLinesKeepingFrozenAt(string pfx, datetime cutTime)
{
   if(StringLen(pfx) < 1) return;

   string lnames[4];
   lnames[0] = pfx + "_sl";
   lnames[1] = pfx + "_tp1";
   lnames[2] = pfx + "_tp2";
   lnames[3] = pfx + "_tp3";

   for(int j = 0; j < 4; j++)
   {
      if(ObjectFind(0, lnames[j]) < 0)
         continue;

      datetime lineStart = (datetime)ObjectGetInteger(0, lnames[j], OBJPROP_TIME, 0);
      datetime lineEnd   = (datetime)ObjectGetInteger(0, lnames[j], OBJPROP_TIME, 1);

      // Agar chiziq allaqachon cutTime dan OLDIN tugagan bo'lsa — muzlagan, o'zgartirma
      // Agar cutTime dan KEYIN tugasa — cutTime da kesish (yangi signal keldi)
      // Shuningdek, agar lineEnd == cutTime bo'lsa ham o'zgartirishga hojat yo'q
      if((long)lineEnd <= (long)cutTime)
         continue;

      // lineEnd > cutTime: kesish kerak
      datetime safeCut = cutTime;
      if((long)safeCut <= (long)lineStart)
         safeCut = (datetime)((long)lineStart + PeriodSeconds(PERIOD_M1));

      ObjectSetInteger(0, lnames[j], OBJPROP_TIME, 1, safeCut);
   }
}

//+------------------------------------------------------------------+
// Bir kun uchun ma'lum sessiya prefiksidagi barcha signal chiziqlarini t da kesish
// Faol qolgan chiziqlargina kesiladi, TP/SL da muzlaganlari o'zgarmaydi.
//+------------------------------------------------------------------+
void CutAllSessionSignalsForDateAt(string sessionLabel, string dateStr, datetime cutTime)
{
   if(StringLen(dateStr) < 8) return;
   string basePfx = "Sig_" + sessionLabel + "_" + dateStr + "_";
   for(int k = 1; k <= 64; k++)
   {
      string pfx = basePfx + IntegerToString(k);
      if(ObjectFind(0, pfx + "_sl") < 0 && ObjectFind(0, pfx + "_tp1") < 0)
         continue;
      CutSignalLinesKeepingFrozenAt(pfx, cutTime);
   }
}

//+------------------------------------------------------------------+
// Yangi sessiya boshlanganida barcha AKTIV sessiyalarni to'xtat.
// Faqat o'z dateStr bilan mos keladigan va hali aktiv bo'lgan sessiyalar to'xtatiladi.
//+------------------------------------------------------------------+
void ApplyLiveSessionCutoff(string boxLabel, string dateStr, datetime cutTime)
{
   string prevDateStr = PreviousDateString(dateStr);

   // 0150 boshlanayotgan bo'lsa — oldingi kun barcha sessiyalarini to'xtat
   // va bugungi kun sessiyalarini ham (agar avvalroq boshlangan bo'lsa)
   if(boxLabel == "0150")
   {
      StopSessionIfActiveForDates(S1700, prevDateStr, dateStr, cutTime);
      StopSessionIfActiveForDates(S1345, prevDateStr, dateStr, cutTime);
      StopSessionIfActiveForDates(S0845, prevDateStr, dateStr, cutTime);
      StopSessionIfActiveForDates(S0320, prevDateStr, dateStr, cutTime);
      return;
   }

   if(boxLabel == "0320")
   {
      StopSessionIfActive(S0150, dateStr, cutTime);
      // Ehtiyot sifatida oldingi kunning sessiyalari ham tekshiriladi
      StopSessionIfActive(S1700, prevDateStr, cutTime);
      StopSessionIfActive(S1345, prevDateStr, cutTime);
      StopSessionIfActive(S0845, prevDateStr, cutTime);
      return;
   }

   if(boxLabel == "0845")
   {
      StopSessionIfActive(S0320, dateStr, cutTime);
      StopSessionIfActive(S0150, dateStr, cutTime);
      StopSessionIfActive(S1700, prevDateStr, cutTime);
      StopSessionIfActive(S1345, prevDateStr, cutTime);
      return;
   }

   if(boxLabel == "1345")
   {
      StopSessionIfActive(S0845, dateStr, cutTime);
      StopSessionIfActive(S0320, dateStr, cutTime);
      StopSessionIfActive(S0150, dateStr, cutTime);
      StopSessionIfActive(S1700, prevDateStr, cutTime);
      return;
   }

   if(boxLabel == "1700")
   {
      StopSessionIfActive(S1345, dateStr, cutTime);
      StopSessionIfActive(S0845, dateStr, cutTime);
      StopSessionIfActive(S0320, dateStr, cutTime);
      StopSessionIfActive(S0150, dateStr, cutTime);
      return;
   }
}

//+------------------------------------------------------------------+
// Bosqichli muzlatish: har bir chiziq o'z vaqtida to'xtaydi yoki cho'ziladi
//+------------------------------------------------------------------+
void ApplyStagedLineEndsForPfx(string pfx, datetime sigTime,
                               datetime frSl, datetime frTp1, datetime frTp2, datetime frTp3,
                               datetime nowOrLastBar,
                               bool enforceMinLineLength = true)
{
   if(StringLen(pfx) < 1) return;
   // Minimal uzunlik: signal boshidan 25 sham (vizual uchun)
   datetime minEnd = sigTime + 25 * PeriodSeconds(PERIOD_M1);
   datetime ext;
   if(enforceMinLineLength)
      ext = (datetime)MathMax((long)nowOrLastBar, (long)minEnd);
   else
   {
      ext = (datetime)MathMax((long)nowOrLastBar, (long)sigTime);
      if((long)ext == (long)sigTime)
         ext = (datetime)((long)sigTime + PeriodSeconds(PERIOD_M1));
   }
   // Har bir chiziq: fr* o'rnatilgan bo'lsa — o'sha vaqtda to'xtaydi (muzlagan)
   //                 fr* = 0 bo'lsa — ext (hozirgi bar) gacha cho'ziladi
   // Shu tarzda: TP1 urilsa → SL va TP1 to'xtaydi, TP2/TP3 davom etadi
   //             TP2 urilsa → TP2 to'xtaydi, TP3 davom etadi
   //             TP3 urilsa → TP3 ham to'xtaydi
   //             SL urilsa  → hammasi to'xtaydi
   datetime eSl  = (frSl  > 0) ? frSl  : ext;
   datetime eTp1 = (frTp1 > 0) ? frTp1 : ext;
   datetime eTp2 = (frTp2 > 0) ? frTp2 : ext;
   datetime eTp3 = (frTp3 > 0) ? frTp3 : ext;
   if(ObjectFind(0, pfx + "_sl")  >= 0) ObjectSetInteger(0, pfx + "_sl",  OBJPROP_TIME, 1, eSl);
   if(ObjectFind(0, pfx + "_tp1") >= 0) ObjectSetInteger(0, pfx + "_tp1", OBJPROP_TIME, 1, eTp1);
   if(ObjectFind(0, pfx + "_tp2") >= 0) ObjectSetInteger(0, pfx + "_tp2", OBJPROP_TIME, 1, eTp2);
   if(ObjectFind(0, pfx + "_tp3") >= 0) ObjectSetInteger(0, pfx + "_tp3", OBJPROP_TIME, 1, eTp3);
}

void ApplyStagedSignalLineEnds(SessionState &s, datetime nowTime, datetime minEndTime)
{
   datetime ext = (datetime)MathMax((long)nowTime, (long)minEndTime);
   ApplyStagedLineEndsForPfx(s.sigPfx, s.sigTime, s.frSl, s.frTp1, s.frTp2, s.frTp3, ext, true);
}

//+------------------------------------------------------------------+
// Bitta kunning bitta sessiyasini tarixdan skanerlash
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
// SECTION 7: HISTORICAL ANALYSIS AND LIVE SESSION PROCESSING
//+------------------------------------------------------------------+
void ScanHistoricalSession(int startH, int startM, int endH, int endM,
                            string boxLabel, color boxColor, string dateStr,
                            SessionState &outState)
{
   datetime broker_start   = BerlinSessionToBroker(dateStr, startH, startM);
   datetime broker_lastbar = BerlinSessionToBroker(dateStr, endH, endM) - 60;

   int bar_start   = iBarShift(Symbol(), PERIOD_M1, broker_start,   false);
   int bar_lastbar = iBarShift(Symbol(), PERIOD_M1, broker_lastbar, false);
   if(bar_start < 0 || bar_lastbar < 0) return;

   // Keyingi sessiya boshlanishida avvalgi sessiyaning faqat aktiv qolgan chiziqlari to'xtaydi.
   // Muhim: SessionState.frXxx qiymatlarini ham sinxronlashtirish kerak —
   // aks holda ProcessSession ularni qaytadan cho'zib yuboradi.
   ApplyHistoricalSessionCutoff(boxLabel, dateStr, broker_start);

   int barFrom = MathMax(bar_start, bar_lastbar);
   int barTo   = MathMin(bar_start, bar_lastbar);

   double rangeHigh = iHigh(Symbol(), PERIOD_M1, barFrom);
   double rangeLow  = iLow(Symbol(), PERIOD_M1, barFrom);
   for(int i = barFrom - 1; i >= barTo; i--)
   {
      if(iHigh(Symbol(), PERIOD_M1, i) > rangeHigh) rangeHigh = iHigh(Symbol(), PERIOD_M1, i);
      if(iLow(Symbol(), PERIOD_M1, i) < rangeLow)   rangeLow  = iLow(Symbol(), PERIOD_M1, i);
   }
   if(rangeHigh <= 0 || rangeLow <= 0 || rangeHigh <= rangeLow) return;

   double lastRangeClose = iClose(Symbol(), PERIOD_M1, bar_lastbar);
   double firstPostRangeClose = (bar_lastbar-1 >= 0) ? iClose(Symbol(), PERIOD_M1, bar_lastbar-1) : 0.0;
   double range_val = rangeHigh - rangeLow;
   datetime boxEnd = broker_lastbar + PeriodSeconds(PERIOD_M1);

   double filter127buy  = rangeHigh + range_val * 0.27;
   double filter127sell = rangeLow  - range_val * 0.27;

   int fiboDir = 0;
   bool fiboHit = false;
   int fiboCount = 0;
   bool signalDrawn = false;

   string lastPfx = "";
   double lastSL = 0, lastTP1 = 0, lastTP2 = 0, lastTP3 = 0;
   int lastDir = 0;
   datetime lastSigTime = 0;
   int lastPhase = 0;
   bool lastSlHit = false;
   bool lastSigComplete = false;
   datetime lastFrSl = 0, lastFrTp1 = 0, lastFrTp2 = 0, lastFrTp3 = 0;
   datetime lastHitTime = 0;
   datetime lastLineEnd = boxEnd;
   datetime brkLineEnd = boxEnd;

   for(int i = barTo - 1; i >= 1; i--)
   {
      double close_i = iClose(Symbol(), PERIOD_M1, i);
      double high_i  = iHigh(Symbol(), PERIOD_M1, i);
      double low_i   = iLow(Symbol(), PERIOD_M1, i);
      datetime time_i = iTime(Symbol(), PERIOD_M1, i);

      datetime time_berlin = ToBerlinTime(time_i);
      MqlDateTime dt_berlin;
      TimeToStruct(time_berlin, dt_berlin);
      string barDate = StringFormat("%04d.%02d.%02d", dt_berlin.year, dt_berlin.mon, dt_berlin.day);
      if(barDate != dateStr) break;

      // Karopka va fibo faqat o'z sessiyasi oynasidan keyingi shamlarda — aks holda tungi va kunduzgi sessiyalar aralashadi
      if(time_i < broker_start)
         continue;

      if(!fiboHit) brkLineEnd = time_i;

      if(lastPfx != "" && !lastSigComplete)
      {
         color hitCol = (lastDir == 1) ? clrDodgerBlue : clrRed;
         bool slHit = false, tp1Hit = false, tp2Hit = false, tp3Hit = false;
         if(lastDir == 1)
         { slHit = (low_i <= lastSL); tp1Hit = (high_i >= lastTP1); tp2Hit = (high_i >= lastTP2); tp3Hit = (high_i >= lastTP3); }
         else
         { slHit = (high_i >= lastSL); tp1Hit = (low_i <= lastTP1); tp2Hit = (low_i <= lastTP2); tp3Hit = (low_i <= lastTP3); }

         // Bir shada TP va SL ikkalasi ham tegilishi mumkin — avval TP (optimistik)
         // Qoida: TP1 urilsa → SL+TP1 to'xtaydi, TP2/TP3 davom etadi
         //         TP2 urilsa → SL+TP1+TP2 to'xtaydi, TP3 davom etadi
         //         TP3 urilsa → hammasi to'xtaydi (signal tugadi)
         //         SL urilsa  → hammasi to'xtaydi
         if(tp3Hit && lastPhase <= 2)
         {
            if(lastPhase == 0)
            {
               DrawHitMarker(lastPfx + "_tp1", time_i, lastTP1, "TP1 \x2713", hitCol);
               DrawHitMarker(lastPfx + "_tp2", time_i, lastTP2, "TP2 \x2713", hitCol);
            }
            else if(lastPhase == 1)
               DrawHitMarker(lastPfx + "_tp2", time_i, lastTP2, "TP2 \x2713", hitCol);
            DrawHitMarker(lastPfx + "_tp3", time_i, lastTP3, "TP3 \x2713", hitCol);
            // Hammasi shu bar da to'xtaydi — darhol ob'ektga yoz
            lastFrSl = lastFrTp1 = lastFrTp2 = lastFrTp3 = time_i;
            if(ObjectFind(0, lastPfx + "_sl")  >= 0) ObjectSetInteger(0, lastPfx + "_sl",  OBJPROP_TIME, 1, time_i);
            if(ObjectFind(0, lastPfx + "_tp1") >= 0) ObjectSetInteger(0, lastPfx + "_tp1", OBJPROP_TIME, 1, time_i);
            if(ObjectFind(0, lastPfx + "_tp2") >= 0) ObjectSetInteger(0, lastPfx + "_tp2", OBJPROP_TIME, 1, time_i);
            if(ObjectFind(0, lastPfx + "_tp3") >= 0) ObjectSetInteger(0, lastPfx + "_tp3", OBJPROP_TIME, 1, time_i);
            lastPhase = 3;
            lastSigComplete = true;
            lastHitTime = time_i;
         }
         else if(tp2Hit && lastPhase <= 1)
         {
            if(lastPhase == 0)
            {
               DrawHitMarker(lastPfx + "_tp1", time_i, lastTP1, "TP1 \x2713", hitCol);
               DrawHitMarker(lastPfx + "_tp2", time_i, lastTP2, "TP2 \x2713", hitCol);
               // SL, TP1, TP2 to'xtaydi — TP3 davom etadi — darhol ob'ektga yoz
               lastFrSl = lastFrTp1 = lastFrTp2 = time_i;
               if(ObjectFind(0, lastPfx + "_sl")  >= 0) ObjectSetInteger(0, lastPfx + "_sl",  OBJPROP_TIME, 1, time_i);
               if(ObjectFind(0, lastPfx + "_tp1") >= 0) ObjectSetInteger(0, lastPfx + "_tp1", OBJPROP_TIME, 1, time_i);
               if(ObjectFind(0, lastPfx + "_tp2") >= 0) ObjectSetInteger(0, lastPfx + "_tp2", OBJPROP_TIME, 1, time_i);
            }
            else // phase == 1: SL+TP1 allaqachon to'xtagan
            {
               DrawHitMarker(lastPfx + "_tp2", time_i, lastTP2, "TP2 \x2713", hitCol);
               // TP2 to'xtaydi — TP3 davom etadi — darhol ob'ektga yoz
               lastFrTp2 = time_i;
               if(ObjectFind(0, lastPfx + "_tp2") >= 0) ObjectSetInteger(0, lastPfx + "_tp2", OBJPROP_TIME, 1, time_i);
            }
            lastPhase = 2;
            lastHitTime = time_i;
            // lastSigComplete = false: signal hali faol (TP3 kutilmoqda)
         }
         else if(tp1Hit && lastPhase == 0)
         {
            DrawHitMarker(lastPfx + "_tp1", time_i, lastTP1, "TP1 \x2713", hitCol);
            // SL va TP1 to'xtaydi — TP2 va TP3 davom etadi
            lastFrSl = lastFrTp1 = time_i;
            // Darhol ob'ektga yoz — keyingi cho'zishlar o'zgartira olmasin
            if(ObjectFind(0, lastPfx + "_sl")  >= 0) ObjectSetInteger(0, lastPfx + "_sl",  OBJPROP_TIME, 1, time_i);
            if(ObjectFind(0, lastPfx + "_tp1") >= 0) ObjectSetInteger(0, lastPfx + "_tp1", OBJPROP_TIME, 1, time_i);
            // lastFrTp2 va lastFrTp3 = 0 qoladi (davom etadi)
            lastPhase = 1;
            lastHitTime = time_i;
            // lastSigComplete = false: signal hali faol
         }
         else if(slHit && lastPhase == 0)
         {
            DrawHitMarker(lastPfx + "_sl",  time_i, lastSL,  "SL \x2717",  clrRed);
            lastSlHit = true;
            lastSigComplete = true;
            lastHitTime = time_i;
            // Hammasi shu bar da to'xtaydi — darhol ob'ektga yoz
            lastFrSl = lastFrTp1 = lastFrTp2 = lastFrTp3 = time_i;
            if(ObjectFind(0, lastPfx + "_sl")  >= 0) ObjectSetInteger(0, lastPfx + "_sl",  OBJPROP_TIME, 1, time_i);
            if(ObjectFind(0, lastPfx + "_tp1") >= 0) ObjectSetInteger(0, lastPfx + "_tp1", OBJPROP_TIME, 1, time_i);
            if(ObjectFind(0, lastPfx + "_tp2") >= 0) ObjectSetInteger(0, lastPfx + "_tp2", OBJPROP_TIME, 1, time_i);
            if(ObjectFind(0, lastPfx + "_tp3") >= 0) ObjectSetInteger(0, lastPfx + "_tp3", OBJPROP_TIME, 1, time_i);
         }
      }

      if(lastPfx != "" && !lastSigComplete) lastLineEnd = time_i;

      // Yangi signal shu shamda chizilgandan keyin cho'zish (mantiq jonli rejim bilan bir xil)
      if(!fiboHit)
      {
         if(fiboDir == 0)
         {
            if(close_i > rangeHigh && close_i < filter127buy)
            {
               fiboDir = 1; fiboCount++;
               if(!signalDrawn)
               {
                  signalDrawn = true;
                  // Yangi signal oldidan mavjud chiziqlarni shu bar vaqtida kes
                  if(lastPfx != "") CutSignalLinesKeepingFrozenAt(lastPfx, time_i);
                  double sl  = rangeLow  - range_val * 0.2;
                  double tp1 = rangeHigh + range_val * 0.618;
                  double tp2 = rangeHigh + range_val * 1.618;
                  double tp3 = rangeLow  + range_val * 2.618;
                  string pfx = BuildSignalPrefix(boxLabel, dateStr, fiboCount);
                  bool strongSignal = IsStrongSignal(rangeHigh, rangeLow, lastRangeClose, firstPostRangeClose);
                  if(ShouldDisplaySignal(strongSignal))
                  {
                     DrawSignal(pfx, boxColor, 1, time_i, close_i, sl, tp1, tp2, tp3, strongSignal);
                     lastPfx = pfx; lastSL = sl; lastTP1 = tp1; lastTP2 = tp2; lastTP3 = tp3; lastDir = 1;
                     lastSigTime = time_i; lastPhase = 0; lastSlHit = false; lastSigComplete = false;
                     lastFrSl = lastFrTp1 = lastFrTp2 = lastFrTp3 = 0; lastHitTime = 0; lastLineEnd = time_i;
                  }
               }
               if(high_i >= rangeHigh + range_val * 0.618) fiboHit = true;
            }
            else if(close_i < rangeLow && close_i > filter127sell)
            {
               fiboDir = -1; fiboCount++;
               if(!signalDrawn)
               {
                  signalDrawn = true;
                  // Yangi signal oldidan mavjud chiziqlarni shu bar vaqtida kes
                  if(lastPfx != "") CutSignalLinesKeepingFrozenAt(lastPfx, time_i);
                  double sl  = rangeHigh + range_val * 0.2;
                  double tp1 = rangeLow  - range_val * 0.618;
                  double tp2 = rangeLow  - range_val * 1.618;
                  double tp3 = rangeLow  - range_val * 2.618;
                  string pfx = BuildSignalPrefix(boxLabel, dateStr, fiboCount);
                  bool strongSignal = IsStrongSignal(rangeHigh, rangeLow, lastRangeClose, firstPostRangeClose);
                  if(ShouldDisplaySignal(strongSignal))
                  {
                     DrawSignal(pfx, boxColor, -1, time_i, close_i, sl, tp1, tp2, tp3, strongSignal);
                     lastPfx = pfx; lastSL = sl; lastTP1 = tp1; lastTP2 = tp2; lastTP3 = tp3; lastDir = -1;
                     lastSigTime = time_i; lastPhase = 0; lastSlHit = false; lastSigComplete = false;
                     lastFrSl = lastFrTp1 = lastFrTp2 = lastFrTp3 = 0; lastHitTime = 0; lastLineEnd = time_i;
                  }
               }
               if(low_i <= rangeLow - range_val * 0.618) fiboHit = true;
            }
         }
         else
         {
            if(fiboDir == 1 && high_i >= rangeHigh + range_val * 0.618) { fiboHit = true; }
            else if(fiboDir == -1 && low_i <= rangeLow - range_val * 0.618) { fiboHit = true; }
            else if(fiboDir == 1 && close_i < rangeLow && close_i > filter127sell)
            {
               // Oldingi signal chiziqlarini to'xtating — muzlamagan chiziqlar time_i da kesiladi
               if(lastPfx != "") CutSignalLinesKeepingFrozenAt(lastPfx, time_i);
               fiboDir = -1; fiboCount++; signalDrawn = true;
               double sl  = rangeHigh + range_val * 0.2;
               double tp1 = rangeLow  - range_val * 0.618;
               double tp2 = rangeLow  - range_val * 1.618;
               double tp3 = rangeLow  - range_val * 2.618;
               string pfx = BuildSignalPrefix(boxLabel, dateStr, fiboCount);
               bool strongSignal = IsStrongSignal(rangeHigh, rangeLow, lastRangeClose, firstPostRangeClose);
               if(ShouldDisplaySignal(strongSignal))
               {
                  DrawSignal(pfx, boxColor, -1, time_i, close_i, sl, tp1, tp2, tp3, strongSignal);
                  lastPfx = pfx; lastSL = sl; lastTP1 = tp1; lastTP2 = tp2; lastTP3 = tp3; lastDir = -1;
                  lastSigTime = time_i; lastPhase = 0; lastSlHit = false; lastSigComplete = false;
                  lastFrSl = lastFrTp1 = lastFrTp2 = lastFrTp3 = 0; lastHitTime = 0; lastLineEnd = time_i;
               }
            }
            else if(fiboDir == -1 && close_i > rangeHigh && close_i < filter127buy)
            {
               // Oldingi signal chiziqlarini to'xtating — muzlamagan chiziqlar time_i da kesiladi
               if(lastPfx != "") CutSignalLinesKeepingFrozenAt(lastPfx, time_i);
               fiboDir = 1; fiboCount++; signalDrawn = true;
               double sl  = rangeLow  - range_val * 0.2;
               double tp1 = rangeHigh + range_val * 0.618;
               double tp2 = rangeHigh + range_val * 1.618;
               double tp3 = rangeHigh + range_val * 2.618;
               string pfx = BuildSignalPrefix(boxLabel, dateStr, fiboCount);
               bool strongSignal = IsStrongSignal(rangeHigh, rangeLow, lastRangeClose, firstPostRangeClose);
               if(ShouldDisplaySignal(strongSignal))
               {
                  DrawSignal(pfx, boxColor, 1, time_i, close_i, sl, tp1, tp2, tp3, strongSignal);
                  lastPfx = pfx; lastSL = sl; lastTP1 = tp1; lastTP2 = tp2; lastTP3 = tp3; lastDir = 1;
                  lastSigTime = time_i; lastPhase = 0; lastSlHit = false; lastSigComplete = false;
                  lastFrSl = lastFrTp1 = lastFrTp2 = lastFrTp3 = 0; lastHitTime = 0; lastLineEnd = time_i;
               }
            }
         }
      }

      if(lastPfx != "" && !lastSigComplete)
         ApplyStagedLineEndsForPfx(lastPfx, lastSigTime, lastFrSl, lastFrTp1, lastFrTp2, lastFrTp3, lastLineEnd, false);
   }

   // Signal hali yopilmagan bo'lsa — muzlatilmagan chiziqlarni uzoq vaqtgacha cho'z
   // (CutAllSessionSignalsForDateAt keyingi sessiya boshida ularni ishonchli kesadi)
   // Muzlagan chiziqlar (frXxx > 0) o'z vaqtida qoladi
   if(lastPfx != "")
   {
      datetime farFuture = TimeCurrent() + 30 * 86400; // 30 kun oldinga
      if(!lastSigComplete)
         ApplyStagedLineEndsForPfx(lastPfx, lastSigTime, lastFrSl, lastFrTp1, lastFrTp2, lastFrTp3, farFuture, false);
      else
         ApplyStagedLineEndsForPfx(lastPfx, lastSigTime, lastFrSl, lastFrTp1, lastFrTp2, lastFrTp3, lastLineEnd, false);
   }

   DrawLine("Brk_" + boxLabel + "_" + dateStr + "_high", boxColor, BoxWidth, boxEnd, rangeHigh, brkLineEnd, rangeHigh, STYLE_SOLID);
   DrawLine("Brk_" + boxLabel + "_" + dateStr + "_low",  boxColor, BoxWidth, boxEnd, rangeLow,  brkLineEnd, rangeLow,  STYLE_SOLID);
   ChartRedraw(0);

   outState.dateStr     = dateStr;
   outState.high        = rangeHigh;
   outState.low         = rangeLow;
   outState.lastRangeClose = lastRangeClose;
   outState.firstPostRangeClose = firstPostRangeClose;
   outState.boxStart    = broker_start;
   outState.boxEnd      = boxEnd;
   outState.brkHighName = "Brk_" + boxLabel + "_" + dateStr + "_high";
   outState.brkLowName  = "Brk_" + boxLabel + "_" + dateStr + "_low";
   outState.fiboDir     = fiboDir;
   outState.fiboHit     = fiboHit;
   outState.fiboCount   = fiboCount;
   outState.signalDrawn = signalDrawn;
   outState.sigPfx      = lastPfx;
   outState.sigSL       = lastSL;
   outState.sigTP1      = lastTP1;
   outState.sigTP2      = lastTP2;
   outState.sigTP3      = lastTP3;
   outState.sigDir      = lastDir;
   outState.sigActive   = (lastPfx != "" && !lastSigComplete);
   outState.sigTime     = lastSigTime;
   outState.sigPhase    = lastPhase;
   outState.sigSlHit    = lastSlHit;
   outState.frSl        = lastFrSl;
   outState.frTp1       = lastFrTp1;
   outState.frTp2       = lastFrTp2;
   outState.frTp3       = lastFrTp3;
   outState.sigHitTime  = lastHitTime;
   outState.sigLinesFromHistory = (StringLen(lastPfx) > 0);
}

void ConditionalScanHistoricalSession(int startH, int startM, int endH, int endM,
                                      string boxLabel, color boxColor,
                                      string dateStr, SessionState &s,
                                      bool isToday, int nowMin, int minRequired)
{
   if(!IsSessionEnabled(boxLabel)) return;
   if(isToday && nowMin < minRequired) return;
   ScanHistoricalSession(startH, startM, endH, endM, boxLabel, boxColor, dateStr, s);
}

//+------------------------------------------------------------------+
// Oxirgi N kunni tarixdan skanerlash
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
// SECTION 8: MAIN PROCESSING LOOP
//+------------------------------------------------------------------+
void RunHistorical(int daysBack)
{
   datetime now_berlin = ToBerlinTime(TimeCurrent());
   MqlDateTime nowDt;
   TimeToStruct(now_berlin, nowDt);
   string todayStr = StringFormat("%04d.%02d.%02d", nowDt.year, nowDt.mon, nowDt.day);
   int nowMin = nowDt.hour * 60 + nowDt.min;

   string dateList[40];
   int dateCount = 0;
   for(int d = 0; dateCount < daysBack && d < daysBack + 10; d++)
   {
      datetime dayBerlin = now_berlin - d * 86400;
      MqlDateTime dt;
      TimeToStruct(dayBerlin, dt);
      if(dt.day_of_week == 0 || dt.day_of_week == 6) continue;

      dateList[dateCount] = StringFormat("%04d.%02d.%02d", dt.year, dt.mon, dt.day);
      dateCount++;
   }

   for(int idx = dateCount - 1; idx >= 0; idx--)
   {
      string dateStr = dateList[idx];
      bool isToday = (dateStr == todayStr);
      if(isToday)
      {
         ConditionalScanHistoricalSession(1, 50, 2, 10, "0150", Color_0150, dateStr, S0150, true, nowMin, 2 * 60 + 10);
         ConditionalScanHistoricalSession(3, 20, 3, 45, "0320", Color_0320, dateStr, S0320, true, nowMin, 3 * 60 + 45);
         ConditionalScanHistoricalSession(8, 45, 9, 0,  "0845", Color_0845, dateStr, S0845, true, nowMin, 9 * 60);
         ConditionalScanHistoricalSession(13, 45, 14, 0, "1345", Color_1345, dateStr, S1345, true, nowMin, 14 * 60);
         ConditionalScanHistoricalSession(17, 0, 17, 15, "1700", Color_1700, dateStr, S1700, true, nowMin, 17 * 60 + 15);
      }
      else
      {
         SessionState tmp;
         InitSession(tmp);
         ConditionalScanHistoricalSession(1, 50, 2, 10, "0150", Color_0150, dateStr, tmp, false, 0, 0);
         InitSession(tmp);
         ConditionalScanHistoricalSession(3, 20, 3, 45, "0320", Color_0320, dateStr, tmp, false, 0, 0);
         InitSession(tmp);
         ConditionalScanHistoricalSession(8, 45, 9, 0,  "0845", Color_0845, dateStr, tmp, false, 0, 0);
         InitSession(tmp);
         ConditionalScanHistoricalSession(13, 45, 14, 0, "1345", Color_1345, dateStr, tmp, false, 0, 0);
         InitSession(tmp);
         ConditionalScanHistoricalSession(17, 0, 17, 15, "1700", Color_1700, dateStr, tmp, false, 0, 0);
      }
      
      
      
      
      
   }
}

//+------------------------------------------------------------------+
bool TryDrawBox(int startH, int startM, int endH, int endM,
                string boxLabel, color boxColor, SessionState &s)
{
   datetime now_berlin = ToBerlinTime(TimeCurrent());
   MqlDateTime dt;
   TimeToStruct(now_berlin, dt);

   if(dt.day_of_week == 0 || dt.day_of_week == 6) return false;
   if(dt.hour * 60 + dt.min < endH * 60 + endM)   return false;

   string dateStr = StringFormat("%04d.%02d.%02d", dt.year, dt.mon, dt.day);
   if(s.dateStr == dateStr) return true;

   if(s.dateStr != "" && s.dateStr != dateStr)
   {
      datetime newStart = BerlinSessionToBroker(dateStr, startH, startM);
      FinalizeSessionForNewDay(s, newStart);
   }

   datetime broker_start   = BerlinSessionToBroker(dateStr, startH, startM);
   datetime broker_lastbar = BerlinSessionToBroker(dateStr, endH, endM) - 60;

   int bar_start   = iBarShift(Symbol(), PERIOD_M1, broker_start,   false);
   int bar_lastbar = iBarShift(Symbol(), PERIOD_M1, broker_lastbar, false);
   if(bar_start < 0 || bar_lastbar < 0) return false;

   ApplyLiveSessionCutoff(boxLabel, dateStr, broker_start);

   int barFrom = MathMax(bar_start, bar_lastbar);
   int barTo   = MathMin(bar_start, bar_lastbar);

   double rangeHigh = iHigh(Symbol(), PERIOD_M1, barFrom);
   double rangeLow  = iLow (Symbol(), PERIOD_M1, barFrom);
   for(int i = barFrom - 1; i >= barTo; i--)
   {
      if(iHigh(Symbol(), PERIOD_M1, i) > rangeHigh) rangeHigh = iHigh(Symbol(), PERIOD_M1, i);
      if(iLow (Symbol(), PERIOD_M1, i) < rangeLow)  rangeLow  = iLow (Symbol(), PERIOD_M1, i);
   }
   if(rangeHigh <= 0 || rangeLow <= 0 || rangeHigh <= rangeLow) return false;

   s.dateStr        = dateStr;
   s.high           = rangeHigh;
   s.low            = rangeLow;
   s.lastRangeClose = iClose(Symbol(), PERIOD_M1, bar_lastbar);
   s.firstPostRangeClose = (bar_lastbar-1 >= 0) ? iClose(Symbol(), PERIOD_M1, bar_lastbar-1) : 0.0;
   s.boxStart       = broker_start;
   s.boxEnd         = broker_lastbar + PeriodSeconds(PERIOD_M1); // karopkadan keyingi sham

   // Breakout chiziqlar — karopka high va low darajasida
   datetime brkEnd = s.boxEnd + 5 * PeriodSeconds(PERIOD_M1); // boshlang'ich uzunlik
   s.brkHighName = "Brk_" + boxLabel + "_" + dateStr + "_high";
   s.brkLowName  = "Brk_" + boxLabel + "_" + dateStr + "_low";
   DrawLine(s.brkHighName, boxColor, BoxWidth, s.boxEnd, rangeHigh, brkEnd, rangeHigh, STYLE_SOLID);
   DrawLine(s.brkLowName,  boxColor, BoxWidth, s.boxEnd, rangeLow,  brkEnd, rangeLow,  STYLE_SOLID);
   return true;
}

//+------------------------------------------------------------------+
void ProcessSession(string boxLabel, color boxColor, SessionState &s)
{
   if(s.dateStr == "" || s.high <= 0) return;

   // Breakout chiziqlarni boshqarish
   if(s.brkHighName != "")
   {
      if(!s.fiboHit)
      {
         // Signal chiqmaguncha brkLine cho'ziladi
         datetime nowTime = iTime(Symbol(), PERIOD_M1, 0);
         if(ObjectFind(0, s.brkHighName) >= 0)
            ObjectSetInteger(0, s.brkHighName, OBJPROP_TIME, 1, nowTime);
         if(ObjectFind(0, s.brkLowName) >= 0)
            ObjectSetInteger(0, s.brkLowName, OBJPROP_TIME, 1, nowTime);
      }
      // fiboHit = true bo'lsa — brkLine allaqachon to'xtatilgan (ProcessSession avvalgi tickda muzlatgan)
      // Qayta tegmaslik — ob'ekt o'z vaqtida qoladi
   }

   // Aktiv signal chiziqlarini bosqichlab cho'zish: TP1→faqat TP2/TP3; TP2→faqat TP3; TP3 yoki SL→stop
   if(s.sigActive)
   {
      datetime nowTime    = iTime(Symbol(), PERIOD_M1, 0);
      datetime minEndTime = s.sigTime + 25 * PeriodSeconds(PERIOD_M1);
      color  hitCol = (s.sigDir == 1) ? clrDodgerBlue : clrRed;

      double h0 = iHigh(Symbol(), PERIOD_M1, 0);
      double l0 = iLow (Symbol(), PERIOD_M1, 0);

      bool slHit = false, tp1Hit = false, tp2Hit = false, tp3Hit = false;
      if(s.sigDir == 1)
      {
         slHit  = (l0 <= s.sigSL);
         tp1Hit = (h0 >= s.sigTP1);
         tp2Hit = (h0 >= s.sigTP2);
         tp3Hit = (h0 >= s.sigTP3);
      }
      else
      {
         slHit  = (h0 >= s.sigSL);
         tp1Hit = (l0 <= s.sigTP1);
         tp2Hit = (l0 <= s.sigTP2);
         tp3Hit = (l0 <= s.sigTP3);
      }

      // Avval TP (bir shada SL ham tegilsa TP ustun); SL faqat hech qanday TP dan oldin (phase 0)
      // Qoida: TP1 urilsa → SL+TP1 to'xtaydi, TP2/TP3 davom etadi (sigActive = true)
      //         TP2 urilsa → SL+TP1+TP2 to'xtaydi, TP3 davom etadi (sigActive = true)
      //         TP3 urilsa → hammasi to'xtaydi (sigActive = false)
      //         SL urilsa  → hammasi to'xtaydi (sigActive = false)
      if(tp3Hit && s.sigPhase <= 2)
      {
         if(s.sigPhase == 0)
         {
            DrawHitMarker(s.sigPfx + "_tp1", nowTime, s.sigTP1, "TP1 \x2713", hitCol);
            DrawHitMarker(s.sigPfx + "_tp2", nowTime, s.sigTP2, "TP2 \x2713", hitCol);
         }
         else if(s.sigPhase == 1)
            DrawHitMarker(s.sigPfx + "_tp2", nowTime, s.sigTP2, "TP2 \x2713", hitCol);
         DrawHitMarker(s.sigPfx + "_tp3", nowTime, s.sigTP3, "TP3 \x2713", hitCol);
         s.frSl = s.frTp1 = s.frTp2 = s.frTp3 = nowTime;
         s.sigPhase = 3;
         s.sigActive = false;
         s.sigHitTime = nowTime;
         UpdateLastSignalHistory("TP3");
      }
      else if(tp2Hit && s.sigPhase <= 1)
      {
         if(s.sigPhase == 0)
         {
            DrawHitMarker(s.sigPfx + "_tp1", nowTime, s.sigTP1, "TP1 \x2713", hitCol);
            DrawHitMarker(s.sigPfx + "_tp2", nowTime, s.sigTP2, "TP2 \x2713", hitCol);
            // SL, TP1, TP2 to'xtaydi — TP3 davom etadi (frTp3 = 0 qoladi)
            s.frSl = s.frTp1 = s.frTp2 = nowTime;
         }
         else // phase == 1: SL+TP1 allaqachon to'xtagan
         {
            DrawHitMarker(s.sigPfx + "_tp2", nowTime, s.sigTP2, "TP2 \x2713", hitCol);
            // TP2 to'xtaydi — TP3 davom etadi
            s.frTp2 = nowTime;
         }
         s.sigPhase = 2;
         s.sigHitTime = nowTime;
         // sigActive = true: TP3 hali kutilmoqda
         UpdateLastSignalHistory("TP2");
      }
      else if(tp1Hit && s.sigPhase == 0)
      {
         DrawHitMarker(s.sigPfx + "_tp1", nowTime, s.sigTP1, "TP1 \x2713", hitCol);
         // SL va TP1 to'xtaydi — TP2 va TP3 davom etadi (frTp2, frTp3 = 0 qoladi)
         s.frSl = s.frTp1 = nowTime;
         s.sigPhase = 1;
         s.sigHitTime = nowTime;
         // sigActive = true: TP2/TP3 hali kutilmoqda
         UpdateLastSignalHistory("TP1");
      }
      else if(slHit && s.sigPhase == 0)
      {
         DrawHitMarker(s.sigPfx + "_sl",  nowTime, s.sigSL,  "SL \x2717",  clrRed);
         // Hammasi to'xtaydi
         s.frSl = s.frTp1 = s.frTp2 = s.frTp3 = nowTime;
         s.sigSlHit = true;
         s.sigActive = false;
         s.sigHitTime = nowTime;
         UpdateLastSignalHistory("SL");
      }

      // Chiziqlar: aktiv signal cho'ziladi; tugagan signal (sigActive=false) — chiziqlar allaqachon muzlagan, qayta tegmaslik
      if(!s.sigActive)
      {
         // Hech narsa qilma — barcha fr* muzlagan, chiziqlar o'z vaqtida to'xtagan
      }
      else if(s.sigLinesFromHistory)
         // Tarixdan chizilgan aktiv signal — hozirgi bar (iTime 0) gacha cho'z
         ApplyStagedLineEndsForPfx(s.sigPfx, s.sigTime, s.frSl, s.frTp1, s.frTp2, s.frTp3,
                                   nowTime, false);
      else
      {
         int sigShift = iBarShift(Symbol(), PERIOD_M1, s.sigTime, false);
         if(sigShift >= 0 && sigShift <= 1)
            ApplyStagedSignalLineEnds(s, nowTime, minEndTime);
         else
            ApplyStagedLineEndsForPfx(s.sigPfx, s.sigTime, s.frSl, s.frTp1, s.frTp2, s.frTp3,
                                      nowTime, false);
      }
   }

   if(s.fiboHit) return;

   double   close1  = iClose(Symbol(), PERIOD_M1, 1);
   double   high1   = iHigh (Symbol(), PERIOD_M1, 1);
   double   low1    = iLow  (Symbol(), PERIOD_M1, 1);
   datetime t1      = iTime (Symbol(), PERIOD_M1, 1);
   double   range   = s.high - s.low;

   // 1.27 filter
   double filter127buy  = s.high + range * 0.27;
   double filter127sell = s.low  - range * 0.27;

   if(s.fiboDir == 0)
   {
      // BUY breakout
      if(close1 > s.high && close1 < filter127buy)
      {
         s.fiboDir   = 1;
         s.fiboCount++;
         if(!s.signalDrawn)
         {
            s.signalDrawn = true;
            double sl  = s.low  - range * 0.2;          // SL: karopkadan pastda
            double tp1 = s.high + range * 0.618;         // 161.8%
            double tp2 = s.high + range * 1.618;         // 261.8%
            double tp3 = s.high + range * 2.618;         // 361.8%
            CreateSignal(s, boxLabel, boxColor, 1, t1, close1, sl, tp1, tp2, tp3, range);
         }
         if(high1 >= s.high + range * 0.618) s.fiboHit = true;
      }
      // SELL breakout
      else if(close1 < s.low && close1 > filter127sell)
      {
         s.fiboDir   = -1;
         s.fiboCount++;
         if(!s.signalDrawn)
         {
            s.signalDrawn = true;
            double sl  = s.high + range * 0.2;           // SL: karopkadan ustida
            double tp1 = s.low  - range * 0.618;         // 161.8%
            double tp2 = s.low  - range * 1.618;         // 261.8%
            double tp3 = s.low  - range * 2.618;         // 361.8%
            CreateSignal(s, boxLabel, boxColor, -1, t1, close1, sl, tp1, tp2, tp3, range);
         }
         if(low1 <= s.low - range * 0.618) s.fiboHit = true;
      }
      return;
   }

   // 161.8% ga yetdimi → tugadi
   if(s.fiboDir == 1 && high1 >= s.high + range * 0.618) { s.fiboHit = true; return; }
   if(s.fiboDir == -1 && low1 <= s.low - range * 0.618)  { s.fiboHit = true; return; }

   // Teskari tomon buzildi — yangi signal
   if(s.fiboDir == 1 && close1 < s.low && close1 > filter127sell)
   {
      // Oldingi signal chiziqlarini phase ga qarab to'xtating (hali muzlatilmaganlarini)
      if(StringLen(s.sigPfx) > 0)
      {
         if(s.frSl  == 0) s.frSl  = t1;
         if(s.frTp1 == 0) s.frTp1 = t1;
         if(s.frTp2 == 0) s.frTp2 = t1;
         if(s.frTp3 == 0) s.frTp3 = t1;
         ApplyStagedLineEndsForPfx(s.sigPfx, s.sigTime, s.frSl, s.frTp1, s.frTp2, s.frTp3, t1, false);
      }
      s.fiboDir     = -1;
      s.fiboCount++;
      s.signalDrawn = true;
      double sl  = s.high + range * 0.2;
      double tp1 = s.low  - range * 0.618;
      double tp2 = s.low  - range * 1.618;
      double tp3 = s.low  - range * 2.618;
      CreateSignal(s, boxLabel, boxColor, -1, t1, close1, sl, tp1, tp2, tp3, range);
   }
   else if(s.fiboDir == -1 && close1 > s.high && close1 < filter127buy)
   {
      // Oldingi signal chiziqlarini phase ga qarab to'xtating (hali muzlatilmaganlarini)
      if(StringLen(s.sigPfx) > 0)
      {
         if(s.frSl  == 0) s.frSl  = t1;
         if(s.frTp1 == 0) s.frTp1 = t1;
         if(s.frTp2 == 0) s.frTp2 = t1;
         if(s.frTp3 == 0) s.frTp3 = t1;
         ApplyStagedLineEndsForPfx(s.sigPfx, s.sigTime, s.frSl, s.frTp1, s.frTp2, s.frTp3, t1, false);
      }
      s.fiboDir     = 1;
      s.fiboCount++;
      s.signalDrawn = true;
      double sl  = s.low  - range * 0.2;
      double tp1 = s.high + range * 0.618;
      double tp2 = s.high + range * 1.618;
      double tp3 = s.high + range * 2.618;
      CreateSignal(s, boxLabel, boxColor, 1, t1, close1, sl, tp1, tp2, tp3, range);
   }
}

//+------------------------------------------------------------------+
void Run()
{
   // Har safar litsenziyani qayta tekshirish (muddat tugashi uchun)
   if(!MQLInfoInteger(MQL_TESTER))
      g_licenseValid = ValidateLicense();

   if(!g_licenseValid && !MQLInfoInteger(MQL_TESTER))
   {
      DrawPanel();
      return;
   }
   if(Enable_0845 && TryDrawBox(8,  45, 9,   0, "0845", Color_0845, S0845)) ProcessSession("0845", Color_0845, S0845);
   if(Enable_1345 && TryDrawBox(13, 45, 14,  0, "1345", Color_1345, S1345)) ProcessSession("1345", Color_1345, S1345);
   if(Enable_1700 && TryDrawBox(17,  0, 17, 15, "1700", Color_1700, S1700)) ProcessSession("1700", Color_1700, S1700);
   if(Enable_0150 && TryDrawBox(1, 50, 2, 10, "0150", Color_0150, S0150)) ProcessSession("0150", Color_0150, S0150);
   if(Enable_0320 && TryDrawBox(3, 20, 3, 45, "0320", Color_0320, S0320)) ProcessSession("0320", Color_0320, S0320);
   DrawSessionVLines();
   DrawPanel();
}

//+------------------------------------------------------------------+
// TEKSHIRISH: Experts logida "Farq: 60 daqiqa" va "✓ TO'G'RI" ko'rinishi kerak
//+------------------------------------------------------------------+
void VerifyTimeConversion()
{
   Print("=== SHOX Vaqt Tekshiruvi (v3) ===");
   Print("g_brokerOffset = ", g_brokerOffset);

   datetime berlinNow = ToBerlinTime(TimeCurrent());
   MqlDateTime dtB; TimeToStruct(berlinNow, dtB);
   Print("Hozirgi Berlin vaqti: ", StringFormat("%02d:%02d", dtB.hour, dtB.min));

   int year = dtB.year;
   string janStr = StringFormat("%04d.01.15", year);
   string julStr = StringFormat("%04d.07.15", year);

   datetime jan0845 = BerlinSessionToBroker(janStr, 8, 45);
   datetime jul0845 = BerlinSessionToBroker(julStr, 8, 45);
   MqlDateTime dtJ, dtU;
   TimeToStruct(jan0845, dtJ);
   TimeToStruct(jul0845, dtU);

   Print("0845 Berlin → Broker  |  Yanvar(", janStr, "): ",
         StringFormat("%02d:%02d", dtJ.hour, dtJ.min),
         "  |  Iyul(", julStr, "): ",
         StringFormat("%02d:%02d", dtU.hour, dtU.min));

   int diffMin = (int)(MathAbs((double)(jul0845 - jan0845))) / 60;
   Print("Farq: ", diffMin, " daqiqa  (60 bo'lishi kerak)");

   if(diffMin == 60)
      Print("✓ VAQT TO'G'RI ISHLAYDI");
   else
      Print("✗ XATO! Broker UTC offset noto'g'ri aniqlangan. g_brokerOffset = ", g_brokerOffset);
   Print("==================================");
}

//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
// SECTION 9: MQL5 EVENT HANDLERS
//+------------------------------------------------------------------+
int OnInit()
{
   // Buffer ro'yxatdan o'tkazish
   SetIndexBuffer(0, g_buyBuffer,      INDICATOR_DATA);
   SetIndexBuffer(1, g_sellBuffer,     INDICATOR_DATA);
   SetIndexBuffer(2, g_strengthBuffer, INDICATOR_DATA);
   SetIndexBuffer(3, g_slBuffer,       INDICATOR_DATA);
   SetIndexBuffer(4, g_tp1Buffer,      INDICATOR_DATA);
   SetIndexBuffer(5, g_tp2Buffer,      INDICATOR_DATA);
   SetIndexBuffer(6, g_tp3Buffer,      INDICATOR_DATA);

   ArraySetAsSeries(g_buyBuffer,      false);
   ArraySetAsSeries(g_sellBuffer,     false);
   ArraySetAsSeries(g_strengthBuffer, false);
   ArraySetAsSeries(g_slBuffer,       false);
   ArraySetAsSeries(g_tp1Buffer,      false);
   ArraySetAsSeries(g_tp2Buffer,      false);
   ArraySetAsSeries(g_tp3Buffer,      false);

   // MT5 indikator bufferlarida raw indeks ishlatiladi (ArraySetAsSeries=false)
   // iBarShift ham raw indeks qaytaradi — ikkalasi mos keladi
   // Robot: iCustom(sym, tf, "SHOX...", bufIdx, shift) — shift=1 yopilgan oxirgi bar

   // Arrow kodlari
   PlotIndexSetInteger(0, PLOT_ARROW, 233);
   PlotIndexSetInteger(1, PLOT_ARROW, 234);

   // Bo'sh qiymat — signal bo'lmagan barlarda EMPTY_VALUE
   PlotIndexSetDouble(0, PLOT_EMPTY_VALUE, EMPTY_VALUE);
   PlotIndexSetDouble(1, PLOT_EMPTY_VALUE, EMPTY_VALUE);
   PlotIndexSetDouble(2, PLOT_EMPTY_VALUE, EMPTY_VALUE);
   PlotIndexSetDouble(3, PLOT_EMPTY_VALUE, EMPTY_VALUE);
   PlotIndexSetDouble(4, PLOT_EMPTY_VALUE, EMPTY_VALUE);
   PlotIndexSetDouble(5, PLOT_EMPTY_VALUE, EMPTY_VALUE);
   PlotIndexSetDouble(6, PLOT_EMPTY_VALUE, EMPTY_VALUE);
   
   g_brokerOffset = DetectBrokerOffset();
   Print("SHOX: g_brokerOffset = ", g_brokerOffset, " (", g_detectMethod, ")");
   VerifyTimeConversion();

   // Litsenziya tekshirish
   g_licenseValid = ValidateLicense();
   if(!g_licenseValid && !MQLInfoInteger(MQL_TESTER))
   {
      Print("SHOX: Muddati tugagan! Oxirgi muddat: ", g_licenseExpiry);
   }
   else
      Print("SHOX: Litsenziya tasdiqlandi. Muddat: ", g_licenseExpiry);

   InitSession(S0845); InitSession(S1345); InitSession(S1700); InitSession(S0150); InitSession(S0320);
   if(g_licenseValid || MQLInfoInteger(MQL_TESTER))
      RunHistorical(HistoryDays);
   EventSetTimer(5);
   Run();
   Print("SHOX: OnInit completed");
   return(INIT_SUCCEEDED);
}

void OnDeinit(const int reason)
{
   EventKillTimer();
   DeletePanel();
   // Barcha vizual ob'ektlarni tozalash
   for(int i = ObjectsTotal(0) - 1; i >= 0; i--)
   {
      string nm = ObjectName(0, i);
      if(StringFind(nm, "Sig_") == 0 || StringFind(nm, "VBox_") == 0 || StringFind(nm, "Brk_") == 0 || StringFind(nm, "VLine_") == 0)
         ObjectDelete(0, nm);
   }
}

int OnCalculate(const int rates_total, const int prev_calculated,
                const datetime &time[], const double &open[],
                const double &high[],  const double &low[],
                const double &close[], const long &tick_volume[],
                const long &volume[],  const int &spread[])
{
   // rates_total ni global saqlash — bar indeks hisoblash uchun
   g_ratesTotal = rates_total;

   // MT5 INDICATOR_DATA bufferlarini avtomatik EMPTY_VALUE ga initsializatsiya qiladi.
   // Qo'lda tozalash shart emas va xatoga olib keladi.
   // Biz faqat signal chiqqan barning to'g'ri indeksiga yozamiz.

   Run();
   WriteActiveSignalsToBuffers();

   return(rates_total);
}

void OnTimer() { Run(); }

//+------------------------------------------------------------------+
// Barcha aktiv sessiyalarning signal bufferlarini to'g'ri indeksga yozish.
// Raw indeks (ArraySetAsSeries=false, MT5 default):
//   idx=0 → shakllanayotgan bar (yozilmaydi)
//   idx=1 → yopilgan oxirgi bar ← signal shu yerda
// Robot iCustom(sym, tf, "SHOX...", bufIdx, 1) bilan o'qiydi.
//+------------------------------------------------------------------+
void WriteSingleSessionBuffer(SessionState &s)
{
   if(!s.signalDrawn || s.sigDir == 0 || s.sigTime == 0) return;
   if(g_ratesTotal <= 2) return;

   // iBarShift raw indeks qaytaradi (ArraySetAsSeries=false formatida):
   // idx=0 → eng YANGI (shakllanayotgan) bar
   // idx=1 → yopilgan oxirgi bar  ← signal shu barda
   // idx=N → N ta oldingi bar
   int idx = s.sigBarIndex;
   if(idx < 0)
   {
      idx = iBarShift(Symbol(), PERIOD_CURRENT, s.sigTime, false);
      if(idx < 1) idx = 1; // shakllanayotgan bar (0) ga yozmaslik
   }

   if(idx < 0 || idx >= g_ratesTotal) return;

   // Buffer hajmini tekshirish
   int bufSize = ArraySize(g_buyBuffer);
   if(idx >= bufSize) return;

   double strengthVal = (s.sigRange > 0 && OptimalRangeMax > OptimalRangeMin)
      ? (s.sigRange - OptimalRangeMin) / (OptimalRangeMax - OptimalRangeMin) * 100.0
      : 0.0;

   if(s.sigDir == 1)
   {
      g_buyBuffer[idx]  = s.sigEntryPrice;
      g_sellBuffer[idx] = EMPTY_VALUE;
   }
   else
   {
      g_sellBuffer[idx] = s.sigEntryPrice;
      g_buyBuffer[idx]  = EMPTY_VALUE;
   }
   g_strengthBuffer[idx] = strengthVal;
   g_slBuffer[idx]       = s.sigSL;
   g_tp1Buffer[idx]      = s.sigTP1;
   g_tp2Buffer[idx]      = s.sigTP2;
   g_tp3Buffer[idx]      = s.sigTP3;
}

void WriteSignalBuffersByTime(datetime sigTime, int dir, double entryPrice,
                               double sl, double tp1, double tp2, double tp3, double range)
{
   if(sigTime == 0) return;

   int ratesTotal = g_ratesTotal;
   if(ratesTotal <= 2)
      ratesTotal = Bars(Symbol(), PERIOD_CURRENT);
   if(ratesTotal <= 2) return;

   int idx = iBarShift(Symbol(), PERIOD_CURRENT, sigTime, false);
   if(idx < 1) idx = 1;
   if(idx < 0 || idx >= ratesTotal)
   {
      Print("SHOX: WriteSignalBuffersByTime index out of range. idx=", idx,
            " ratesTotal=", ratesTotal, " sigTime=", TimeToString(sigTime, TIME_DATE|TIME_SECONDS));
      return;
   }

   int bufSize = ArraySize(g_buyBuffer);
   if(idx >= bufSize) return;

   Print("SHOX: Bufferga yozilyapti idx=", idx,
         " entry=", entryPrice,
         " sl=", sl,
         " tp1=", tp1,
         " tp2=", tp2,
         " tp3=", tp3,
         " dir=", dir);

   double strengthVal = (range > 0 && OptimalRangeMax > OptimalRangeMin)
      ? (range - OptimalRangeMin) / (OptimalRangeMax - OptimalRangeMin) * 100.0
      : 0.0;

   if(dir == 1)
   {
      g_buyBuffer[idx]  = entryPrice;
      g_sellBuffer[idx] = EMPTY_VALUE;
   }
   else
   {
      g_sellBuffer[idx] = entryPrice;
      g_buyBuffer[idx]  = EMPTY_VALUE;
   }
   g_strengthBuffer[idx] = strengthVal;
   g_slBuffer[idx]       = sl;
   g_tp1Buffer[idx]      = tp1;
   g_tp2Buffer[idx]      = tp2;
   g_tp3Buffer[idx]      = tp3;
}

void WriteActiveSignalsToBuffers()
{
   WriteSingleSessionBuffer(S0845);
   WriteSingleSessionBuffer(S1345);
   WriteSingleSessionBuffer(S1700);
   WriteSingleSessionBuffer(S0150);
   WriteSingleSessionBuffer(S0320);
}



//+------------------------------------------------------------------+
// Panel yordamchi funksiyalar
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
// SECTION 10: PANEL AND UI HELPERS
//+------------------------------------------------------------------+
void PanelRect(string name, int x, int y, int w, int h, color bgClr, bool draggable=false, bool visible=true)
{
   string nm = PNL_PFX + name;
   if(ObjectFind(0, nm) < 0)
      ObjectCreate(0, nm, OBJ_RECTANGLE_LABEL, 0, 0, 0);
   ObjectSetInteger(0, nm, OBJPROP_CORNER,    CORNER_LEFT_UPPER);
   ObjectSetInteger(0, nm, OBJPROP_XDISTANCE, x);
   ObjectSetInteger(0, nm, OBJPROP_YDISTANCE, y);
   ObjectSetInteger(0, nm, OBJPROP_XSIZE,     w);
   ObjectSetInteger(0, nm, OBJPROP_YSIZE,     h);
   ObjectSetInteger(0, nm, OBJPROP_BGCOLOR,   bgClr);
   ObjectSetInteger(0, nm, OBJPROP_BORDER_TYPE, BORDER_FLAT);
   ObjectSetInteger(0, nm, OBJPROP_BORDER_COLOR, clrDimGray);
   ObjectSetInteger(0, nm, OBJPROP_WIDTH,     1);
   ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, draggable);
   ObjectSetInteger(0, nm, OBJPROP_HIDDEN,    !visible);
   ObjectSetInteger(0, nm, OBJPROP_BACK,       false);
}

void PanelText(string name, int x, int y, string text, color clr, int fontSize=9, string font="Segoe UI Semibold", bool visible=true)
{
   string nm = PNL_PFX + name;
   if(ObjectFind(0, nm) < 0)
      ObjectCreate(0, nm, OBJ_LABEL, 0, 0, 0);
   ObjectSetInteger(0, nm, OBJPROP_CORNER,    CORNER_LEFT_UPPER);
   ObjectSetInteger(0, nm, OBJPROP_ANCHOR,    ANCHOR_LEFT_UPPER);
   ObjectSetInteger(0, nm, OBJPROP_XDISTANCE, x);
   ObjectSetInteger(0, nm, OBJPROP_YDISTANCE, y);
   ObjectSetString (0, nm, OBJPROP_TEXT,       text);
   ObjectSetInteger(0, nm, OBJPROP_COLOR,      clr);
   ObjectSetInteger(0, nm, OBJPROP_FONTSIZE,   fontSize);
   ObjectSetString (0, nm, OBJPROP_FONT,       font);
   ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, false);
   ObjectSetInteger(0, nm, OBJPROP_HIDDEN,     !visible);
}

void PanelButton(string name, int x, int y, int w, int h, string text, color bgClr, color textClr, int fontSize=9, bool visible=true)
{
   string nm = PNL_PFX + name;
   if(ObjectFind(0, nm) < 0)
      ObjectCreate(0, nm, OBJ_RECTANGLE_LABEL, 0, 0, 0);
   ObjectSetInteger(0, nm, OBJPROP_CORNER,    CORNER_LEFT_UPPER);
   ObjectSetInteger(0, nm, OBJPROP_XDISTANCE, x);
   ObjectSetInteger(0, nm, OBJPROP_YDISTANCE, y);
   ObjectSetInteger(0, nm, OBJPROP_XSIZE,     w);
   ObjectSetInteger(0, nm, OBJPROP_YSIZE,     h);
   ObjectSetString (0, nm, OBJPROP_TEXT,       text);
   ObjectSetInteger(0, nm, OBJPROP_COLOR,      textClr);
   ObjectSetString (0, nm, OBJPROP_FONT,       "Segoe UI");
   ObjectSetInteger(0, nm, OBJPROP_FONTSIZE,   fontSize);
   ObjectSetInteger(0, nm, OBJPROP_BGCOLOR,    bgClr);
   ObjectSetInteger(0, nm, OBJPROP_BORDER_TYPE, BORDER_RAISED);
   ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, false);
   ObjectSetInteger(0, nm, OBJPROP_HIDDEN,     !visible);
   ObjectSetInteger(0, nm, OBJPROP_BACK,       false);
}

void PanelPopup(string name, int x, int y, string text, color clr, int fontSize=10, string font="Segoe UI")
{
   string nm = PNL_PFX + name;
   if(ObjectFind(0, nm) < 0)
      ObjectCreate(0, nm, OBJ_LABEL, 0, 0, 0);
   ObjectSetInteger(0, nm, OBJPROP_CORNER,    CORNER_LEFT_UPPER);
   ObjectSetInteger(0, nm, OBJPROP_XDISTANCE, x);
   ObjectSetInteger(0, nm, OBJPROP_YDISTANCE, y);
   ObjectSetString (0, nm, OBJPROP_TEXT,       text);
   ObjectSetInteger(0, nm, OBJPROP_COLOR,      clr);
   ObjectSetInteger(0, nm, OBJPROP_FONTSIZE,   fontSize);
   ObjectSetString (0, nm, OBJPROP_FONT,       font);
   ObjectSetInteger(0, nm, OBJPROP_BGCOLOR,    ARGB(200, 0, 0, 0));
   ObjectSetInteger(0, nm, OBJPROP_BORDER_TYPE, BORDER_RAISED);
   ObjectSetInteger(0, nm, OBJPROP_BORDER_COLOR, clrSilver);
   ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, false);
   ObjectSetInteger(0, nm, OBJPROP_HIDDEN,     false);
   ObjectSetInteger(0, nm, OBJPROP_BACK,       true);
}

void AddSignalHistory(string boxLabel, int dir, double range, string result)
{
   if(g_signalHistoryCount < HISTORY_MAX) g_signalHistoryCount++;
   for(int i = g_signalHistoryCount - 1; i > 0; i--)
      g_signalHistory[i] = g_signalHistory[i - 1];

   SIGNAL_STRENGTH strength = GetSignalStrength(range);
   g_signalHistory[0].time     = TimeToString(TimeCurrent(), TIME_DATE|TIME_MINUTES);
   g_signalHistory[0].dir      = (dir == 1) ? "BUY" : "SELL";
   g_signalHistory[0].label    = boxLabel;
   g_signalHistory[0].result   = result;
   g_signalHistory[0].range       = StringFormat("%.2f", range);
   g_signalHistory[0].strength    = GetSignalStrengthText(strength);
   g_signalHistory[0].signalColor = GetSignalStrengthColor(strength);
}

void UpdateLastSignalHistory(string result)
{
   if(g_signalHistoryCount > 0)
      g_signalHistory[0].result = result;
}

void ShowPopup(string text, int seconds = 3)
{
   g_popupText   = text;
   g_popupExpire = TimeCurrent() + seconds;
}

void DrawPopup()
{
   if(TimeCurrent() <= g_popupExpire && g_popupText != "")
      PanelPopup("popup", 10, 8, g_popupText, clrWhite, 9, "Segoe UI");
   else if(ObjectFind(0, PNL_PFX + "popup") >= 0)
      ObjectDelete(0, PNL_PFX + "popup");
}

void OnChartEvent(const int id, const long &lparam, const double &dparam, const string &sparam)
{
   if(id != CHARTEVENT_OBJECT_CLICK) return;
   string name = sparam;
   if(StringFind(name, PNL_PFX) != 0) return;

   if(StringFind(name, "btn_toggle") >= 0)
   {
      g_panelVisible = !g_panelVisible;
      DrawPanel();
      return;
   }
   if(StringFind(name, "btn_help") >= 0)
   {
      g_helpVisible = !g_helpVisible;
      DrawPanel();
      return;
   }
   if(StringFind(name, "btn_show") >= 0)
   {
      g_panelVisible = true;
      DrawPanel();
      return;
   }
}

string SessionSignalText(SessionState &s, string label)
{
   if(s.dateStr == "" || s.high <= 0 || !s.signalDrawn) return label + ": ---";
   string dir = (s.sigDir == 1) ? "BUY" : "SELL";
   string status;
   if(s.sigSlHit)
      status = "SL";
   else if(s.sigPhase >= 3)
      status = "TP3";
   else if(s.sigActive)
      status = "ACTIVE";
   else
      status = "WAIT";
   return label + ": " + dir + " [" + status + "]";
}

color SessionSignalColor(SessionState &s)
{
   if(s.dateStr == "" || !s.signalDrawn) return clrGray;
   if(s.sigDir == 1) return clrDodgerBlue;
   return clrOrangeRed;
}

//+------------------------------------------------------------------+
// Panelni chizish
//+------------------------------------------------------------------+
void DrawPanel()
{
   int pw = 250;
   int px = 10;
   int py = 25;

   bool isTester = MQLInfoInteger(MQL_TESTER);

   // Litsenziya yaroqsiz — faqat ogohlantirish paneli
   if(!g_licenseValid && !isTester)
   {
      PanelRect("bg",      px, py, pw, 110, ARGB(230, 40, 15, 15));
      PanelRect("header",  px, py, pw, 32,  ARGB(240, 60, 20, 20));
      PanelText("title", px + 10, py + 7, "🤖 SHOX Indikator", clrGold, 12, "Segoe UI Bold");

      int ly = py + 42;
      int lx = px + 10;

      PanelText("lic_msg1", lx, ly, "Muddatingiz tugagan!", clrOrangeRed, 10, "Segoe UI Bold");
      ly += 20;
      PanelText("lic_msg2", lx, ly, "Muddat: " + g_licenseExpiry, clrGray, 9);
      ly += 20;
      PanelText("lic_msg3", lx, ly, "Telegram: wwwwww", clrDodgerBlue, 9);
      ChartRedraw(0);
      return;
   }

   // Asosiy fon
   PanelRect("bg",      px, py, pw, 278, ARGB(230, 25, 25, 35));
   // Sarlavha fon
   PanelRect("header",  px, py, pw, 36,  ARGB(240, 35, 35, 55));

   // Sarlavha
   PanelText("title", px + 10, py + 8, "🤖 SHOX Indikator", clrGold, 12, "Segoe UI Bold");

   int ly = py + 44;
   int lx = px + 10;

   // Keyingi signalgacha qolgan vaqt
   {
      datetime berlinNow = ToBerlinTime(TimeCurrent());
      MqlDateTime dtB;
      TimeToStruct(berlinNow, dtB);
      int nowMin = dtB.hour * 60 + dtB.min;

      string berlinTime = StringFormat("%02d:%02d", dtB.hour, dtB.min);
      PanelText("berlin_time", lx, ly, "🌍 Berlin vaqti: " + berlinTime, clrLightGray, 9);
      ly += 16;

      // 5 ta sessiya: {Berlin soat, daqiqa (karopka tugash = signal vaqti), label}
      int sessH[5]     = {2,  3,  9,  14, 17};
      int sessM[5]     = {10, 45, 0,  0,  15};
      string sessL[5]  = {"Kelgusi signal","Kelgusi signal","Kelgusi signal","Kelgusi signal","Kelgusi signal"};
      color  sessC[5];
      sessC[0]=Color_0150; sessC[1]=Color_0320; sessC[2]=Color_0845;
      sessC[3]=Color_1345; sessC[4]=Color_1700;
      bool   sessEnabled[5];
      sessEnabled[0]=Enable_0150; sessEnabled[1]=Enable_0320; sessEnabled[2]=Enable_0845;
      sessEnabled[3]=Enable_1345; sessEnabled[4]=Enable_1700;

      int    nextDiffMin = 999999;
      string nextLabel   = "";
      color  nextColor   = clrWhite;

      for(int _s = 0; _s < 5; _s++)
      {
         if(!sessEnabled[_s]) continue;
         int sessTotalMin = sessH[_s] * 60 + sessM[_s];
         int diff = sessTotalMin - nowMin;
         if(diff <= 0) diff += 24 * 60; // keyingi kun
         if(diff < nextDiffMin)
         {
            nextDiffMin = diff;
            nextLabel   = sessL[_s];
            nextColor   = sessC[_s];
         }
      }

      if(nextDiffMin == 999999)
      {
         nextLabel = "OFF";
         nextColor = clrGray;
         nextDiffMin = 0;
      }

      string countdownStr;
      if(nextDiffMin >= 60)
         countdownStr = StringFormat("%dh %02dm", nextDiffMin / 60, nextDiffMin % 60);
      else
         countdownStr = StringFormat("%d daqiqa", nextDiffMin);

      PanelText("berlin", lx, ly,
         "⏳ " + nextLabel + " gacha: " + countdownStr, nextColor, 9);
      ly += 20;
   }

   // Ajratuvchi chiziq
   PanelRect("sep1", px, ly, pw, 1, clrDimGray);
   ly += 6;

   // Varianti
   CountStats();
   
   PanelText("st_total", lx, ly, StringFormat("⚡ Signallar: %d", g_stats.totalSignals), clrWhite, 9);
   ly += 16;
   PanelText("st_buy",   lx, ly, StringFormat("📈 BUY: %d", g_stats.buyCount), clrDodgerBlue, 9);
   PanelText("st_sell",  lx + 120, ly, StringFormat("📉 SELL: %d", g_stats.sellCount), clrOrangeRed, 9);
   ly += 18;

   // Signal kuchi
   int strengthPct = 50;
   color strengthColor = clrGray;
   string strengthText = "---";
   if(g_signalHistoryCount > 0)
   {
      SignalHistoryItem last = g_signalHistory[0];
      strengthText = last.strength;
      strengthColor = last.signalColor;
      double rangeVal = StringToDouble(last.range);
      if(rangeVal <= OptimalRangeMin) strengthPct = 20;
      else if(rangeVal >= OptimalRangeMax) strengthPct = 100;
      else strengthPct = (int)MathRound((rangeVal - OptimalRangeMin) * 100.0 / (OptimalRangeMax - OptimalRangeMin));
   }
   PanelText("strength", lx, ly, "💪 Kuchi: " + strengthText, strengthColor, 9);
   ly += 16;
   PanelRect("strength_bg", lx, ly, 140, 8, ARGB(180, 70, 70, 90));
   PanelRect("strength_fill", lx, ly, MathMax(10, strengthPct * 140 / 100), 8, strengthColor);
   ly += 14;

   PanelRect("sep3", px, ly, pw, 1, ARGB(180, 40, 40, 50));
   ly += 6;

   int tp1p = (g_stats.totalSignals > 0) ? (int)MathRound(g_stats.tp1Hit * 100.0 / g_stats.totalSignals) : 0;
   int tp2p = (g_stats.totalSignals > 0) ? (int)MathRound(g_stats.tp2Hit * 100.0 / g_stats.totalSignals) : 0;
   int tp3p = (g_stats.totalSignals > 0) ? (int)MathRound(g_stats.tp3Hit * 100.0 / g_stats.totalSignals) : 0;
   int slp  = (g_stats.totalSignals > 0) ? (int)MathRound(g_stats.slHit * 100.0 / g_stats.totalSignals)  : 0;

   PanelText("st_tp1",  lx, ly, StringFormat("🎯 TP1 urildi: %d (%d%%)", g_stats.tp1Hit, tp1p), clrLimeGreen, 9);
   ly += 16;
   PanelText("st_tp2",  lx, ly, StringFormat("🎯 TP2 urildi: %d (%d%%)", g_stats.tp2Hit, tp2p), clrTurquoise, 9);
   ly += 16;
   PanelText("st_tp3",  lx, ly, StringFormat("🎯 TP3 urildi: %d (%d%%)", g_stats.tp3Hit, tp3p), clrDodgerBlue, 9);
   ly += 16;
   PanelText("st_sl",   lx, ly, StringFormat("🛑 SL urildi: %d (%d%%)", g_stats.slHit, slp), clrOrangeRed, 9);
   ly += 20;

   // Symbol va Broker
   PanelRect("sep4", px, ly, pw, 1, clrDimGray);
   ly += 5;
   PanelText("sym", lx, ly, "📊 " + Symbol() + "  M" + IntegerToString(PeriodSeconds()/60), clrDarkGray, 8);
   ly += 14;
   string brokerModeStr = g_detectMethod;
   PanelText("broker_offset", lx, ly,
      StringFormat("Broker UTC: %+d (%s)", g_brokerOffset, brokerModeStr),
      clrDodgerBlue, 8);

   ChartRedraw(0);
}

//+------------------------------------------------------------------+
// Statistikani hisoblash — ob'ektlardan
//+------------------------------------------------------------------+
void CountStats()
{
   InitStats();
   int total = ObjectsTotal(0);
   for(int i = 0; i < total; i++)
   {
      string nm = ObjectName(0, i);
      if(StringFind(nm, "Sig_") != 0) continue;

      // Signal strelkasi
      if(StringFind(nm, "_arrow") > 0)
      {
         g_stats.totalSignals++;
         int code = (int)ObjectGetInteger(0, nm, OBJPROP_ARROWCODE);
         if(code == 233) g_stats.buyCount++;
         else if(code == 234) g_stats.sellCount++;
         continue;
      }

      // TP/SL urish markerlari (faqat strelka, matn emas)
      if((int)ObjectGetInteger(0, nm, OBJPROP_TYPE) != OBJ_ARROW) continue;
      if(StringFind(nm, "_hit") < 0) continue;

      if(StringFind(nm, "_tp3_hit") > 0) { g_stats.tp3Hit++; continue; }
      if(StringFind(nm, "_tp2_hit") > 0) { g_stats.tp2Hit++; continue; }
      if(StringFind(nm, "_tp1_hit") > 0) { g_stats.tp1Hit++; continue; }
      // _sl_hit markeri sanalmaydi — SL formula bilan hisoblanadi
   }
   // SL = umumiy signallar - TP1 ga yetgan signallar
   // (TP1 ga yetmagan barcha signallar SL hisoblanadi)
   g_stats.slHit = g_stats.totalSignals - g_stats.tp1Hit;
   if(g_stats.slHit < 0) g_stats.slHit = 0;
}


//+------------------------------------------------------------------+
void DeletePanel()
{
   for(int i = ObjectsTotal(0) - 1; i >= 0; i--)
   {
      string nm = ObjectName(0, i);
      if(StringFind(nm, PNL_PFX) == 0)
         ObjectDelete(0, nm);
   }
}
//+------------------------------------------------------------------+
