//+------------------------------------------------------------------+
//|                         SHOX ROBOT EA v1.0                       |
//|              SHOX_indikator2_v11 signalidan ishlaydi             |
//|                  Copyright 2024-2025, SHOX AI                    |
//+------------------------------------------------------------------+
#property copyright "SHOX AI Trading System"
#property link      "https://t.me/SHOX_EA"
#property version   "1.00"
#property strict

#include <Trade\Trade.mqh>
#include <Trade\PositionInfo.mqh>
#include <Trade\OrderInfo.mqh>

//+------------------------------------------------------------------+
// INPUTS
//+------------------------------------------------------------------+
input group "=== INDIKATOR SOZLAMALARI ==="
input string   IndikatorNomi      = "SHOX_indikator2_v11"; // Indikator fayl nomi
input int      IndikatorShift     = 1;                      // O'qish shifti (1=yopilgan bar)

input group "=== LOT SOZLAMALARI ==="
input double   BaseLot            = 0.01;   // Boshlang'ich lot
input double   MaxLot             = 10.0;   // Maksimal lot
input bool     MartingaleOn       = true;   // Zarardan keyin lot 2x oshirish
input int      MaxMartingaleStep  = 6;      // Maksimal martingale qadami (0=cheksiz)

input group "=== XAVFSIZLIK ==="
input double   MaxDailyLossPercent = 5.0;   // Kunlik maksimal zarar (% hisobdan)
input bool     EnableTrading       = true;   // Savdoni yoqish/o'chirish

input group "=== MAGIC ==="
input long     MagicNumber         = 202411; // EA magic raqami

//+------------------------------------------------------------------+
// GLOBAL O'ZGARUVCHILAR
//+------------------------------------------------------------------+
CTrade         trade;
CPositionInfo  posInfo;

// Indikator buffer indekslari
#define BUF_BUY      0
#define BUF_SELL     1
#define BUF_STRENGTH 2
#define BUF_SL       3
#define BUF_TP1      4
#define BUF_TP2      5
#define BUF_TP3      6

// Martingale holati
int    g_martingaleStep  = 0;    // Hozirgi qadam (0=boshlang'ich)
double g_lastLot         = 0;    // Oxirgi ishlatilgan lot
bool   g_lastWasSL       = false; // Oxirgi savdo SL bilan tugadimi

// Signal tracking — bir signalga bir marta kirish
datetime g_lastSignalTime = 0;   // Oxirgi signal vaqti
int      g_lastSignalDir  = 0;   // 1=buy, -1=sell

// Kunlik zarar tracking
double g_dayStartBalance  = 0;
datetime g_dayStartTime   = 0;

//+------------------------------------------------------------------+
int OnInit()
{
   trade.SetExpertMagicNumber(MagicNumber);
   trade.SetDeviationInPoints(30);

   // SetTypeFilling void qaytaradi — if() bilan ishlatib bo'lmaydi
   // Broker filling turini avtomatik aniqlash
   ENUM_ORDER_TYPE_FILLING filling = ORDER_FILLING_FOK;
   uint fillFlags = (uint)SymbolInfoInteger(Symbol(), SYMBOL_FILLING_MODE);
   if((fillFlags & SYMBOL_FILLING_FOK) != 0)      filling = ORDER_FILLING_FOK;
   else if((fillFlags & SYMBOL_FILLING_IOC) != 0) filling = ORDER_FILLING_IOC;
   else                                            filling = ORDER_FILLING_RETURN;
   trade.SetTypeFilling(filling);

   g_dayStartBalance = AccountInfoDouble(ACCOUNT_BALANCE);
   g_dayStartTime    = TimeCurrent();

   Print("SHOX Robot: Ishga tushdi. Magic=", MagicNumber,
         " BaseLot=", BaseLot, " Martingale=", (MartingaleOn ? "ON" : "OFF"));
   return INIT_SUCCEEDED;
}

void OnDeinit(const int reason)
{
   Print("SHOX Robot: To'xtatildi. Sabab=", reason);
}

//+------------------------------------------------------------------+
// LOT HISOBLASH
//+------------------------------------------------------------------+
double CalcLot()
{
   if(!MartingaleOn || g_martingaleStep == 0)
      return NormalizeLot(BaseLot);

   // 2^step * BaseLot
   int step = g_martingaleStep;
   if(MaxMartingaleStep > 0 && step > MaxMartingaleStep)
      step = MaxMartingaleStep;

   double lot = BaseLot * MathPow(2.0, step);
   return NormalizeLot(lot);
}

double NormalizeLot(double lot)
{
   double minLot  = SymbolInfoDouble(Symbol(), SYMBOL_VOLUME_MIN);
   double maxLot  = SymbolInfoDouble(Symbol(), SYMBOL_VOLUME_MAX);
   double lotStep = SymbolInfoDouble(Symbol(), SYMBOL_VOLUME_STEP);

   lot = MathMax(lot, minLot);
   lot = MathMin(lot, MathMin(maxLot, MaxLot));
   lot = MathRound(lot / lotStep) * lotStep;
   return NormalizeDouble(lot, 2);
}

//+------------------------------------------------------------------+
// INDIKATORDAN SIGNAL O'QISH
//+------------------------------------------------------------------+
struct SignalData
{
   int      dir;       // 1=BUY, -1=SELL, 0=signal yo'q
   double   sl;
   double   tp1;
   double   tp2;
   double   tp3;
   double   entryPrice;
   datetime barTime;
};

SignalData ReadSignalForShift(int shift)
{
   SignalData sig;
   sig.dir = 0;

   double buyVal = iCustom(Symbol(), PERIOD_CURRENT, IndikatorNomi,
                           BUF_BUY, shift);
   double sellVal = iCustom(Symbol(), PERIOD_CURRENT, IndikatorNomi,
                            BUF_SELL, shift);
   double slVal   = iCustom(Symbol(), PERIOD_CURRENT, IndikatorNomi, BUF_SL,  shift);
   double tp1Val  = iCustom(Symbol(), PERIOD_CURRENT, IndikatorNomi, BUF_TP1, shift);
   double tp2Val  = iCustom(Symbol(), PERIOD_CURRENT, IndikatorNomi, BUF_TP2, shift);
   double tp3Val  = iCustom(Symbol(), PERIOD_CURRENT, IndikatorNomi, BUF_TP3, shift);

   Print("SHOX Robot: ReadSignal shift=", shift,
         " buy=", buyVal,
         " sell=", sellVal,
         " sl=", slVal,
         " tp1=", tp1Val,
         " tp2=", tp2Val,
         " tp3=", tp3Val);

   bool hasBuy  = (buyVal  != EMPTY_VALUE && buyVal  > 0);
   bool hasSell = (sellVal != EMPTY_VALUE && sellVal > 0);

   if(!hasBuy && !hasSell)
   {
      Print("SHOX Robot: ReadSignalForShift no signal variant. hasBuy=", hasBuy, " hasSell=", hasSell);
      return sig;
   }

   // Ikkalasi bir vaqtda kelsa — kuchliroqini olamiz (yoki birinchisini)
   if(hasBuy)
   {
      sig.dir        = 1;
      sig.entryPrice = buyVal;
   }
   else
   {
      sig.dir        = -1;
      sig.entryPrice = sellVal;
   }

   sig.sl  = slVal;
   sig.tp1 = tp1Val;
   sig.tp2 = tp2Val;
   sig.tp3 = tp3Val;

   Print("SHOX Robot: ReadSignalForShift signal taklif qilindi. shift=", shift,
         " dir=", sig.dir,
         " entry=", sig.entryPrice,
         " sl=", sig.sl,
         " tp1=", sig.tp1,
         " tp2=", sig.tp2,
         " tp3=", sig.tp3);

   // Asosiy validatsiya
   if(sig.sl <= 0 || sig.tp1 <= 0 || sig.tp2 <= 0 || sig.tp3 <= 0)
   {
      Print("SHOX Robot: Signal rad etildi — TP/SL noto'g'ri. sl=", sig.sl,
            " tp1=", sig.tp1, " tp2=", sig.tp2, " tp3=", sig.tp3);
      sig.dir = 0;
      return sig;
   }

   // Mantiqiy tekshiruv
   if(sig.dir == 1)
   {
      if(sig.sl >= sig.entryPrice || sig.tp1 <= sig.entryPrice)
      {
         Print("SHOX Robot: Buy signal rad etildi — SL yoki TP1 entry narxga mos emas. entry=", sig.entryPrice,
               " sl=", sig.sl, " tp1=", sig.tp1);
         sig.dir = 0;
         return sig;
      }
   }
   else
   {
      if(sig.sl <= sig.entryPrice || sig.tp1 >= sig.entryPrice)
      {
         Print("SHOX Robot: Sell signal rad etildi — SL yoki TP1 entry narxga mos emas. entry=", sig.entryPrice,
               " sl=", sig.sl, " tp1=", sig.tp1);
         sig.dir = 0;
         return sig;
      }
   }

   sig.barTime = iTime(Symbol(), PERIOD_CURRENT, shift);
   Print("SHOX Robot: ReadSignalForShift qabul qilindi. barTime=", TimeToString(sig.barTime, TIME_DATE|TIME_SECONDS));
   return sig;
}

SignalData ReadSignal()
{
   SignalData sig = ReadSignalForShift(IndikatorShift);
   if(sig.dir == 0 && IndikatorShift == 1)
   {
      Print("SHOX Robot: IndikatorShift=1 signal yo'q, endi shift=0 tekshirilyapti.");
      sig = ReadSignalForShift(0);
   }
   if(sig.dir != 0)
   {
      Print("SHOX Robot: Signal o'qildi. dir=", sig.dir,
            " entry=", sig.entryPrice,
            " sl=", sig.sl,
            " tp1=", sig.tp1,
            " tp2=", sig.tp2,
            " tp3=", sig.tp3,
            " barTime=", TimeToString(sig.barTime, TIME_DATE|TIME_SECONDS));
   }
   return sig;
}

//+------------------------------------------------------------------+
// SIGNAL YANGI MI?
//+------------------------------------------------------------------+
bool IsNewSignal(const SignalData &sig)
{
   if(sig.dir == 0) return false;
   if(sig.barTime == g_lastSignalTime && sig.dir == g_lastSignalDir)
      return false;
   return true;
}

//+------------------------------------------------------------------+
// POZITSIYALAR SONI (magic bo'yicha)
//+------------------------------------------------------------------+
int CountPositions(int dir = 0)
{
   // dir=0: hammasi, dir=1: buy, dir=-1: sell
   int count = 0;
   for(int i = PositionsTotal() - 1; i >= 0; i--)
   {
      if(!posInfo.SelectByIndex(i)) continue;
      if(posInfo.Magic() != MagicNumber) continue;
      if(posInfo.Symbol() != Symbol()) continue;

      if(dir == 0) count++;
      else if(dir == 1  && posInfo.PositionType() == POSITION_TYPE_BUY)  count++;
      else if(dir == -1 && posInfo.PositionType() == POSITION_TYPE_SELL) count++;
   }
   return count;
}

//+------------------------------------------------------------------+
// BARCHA POZITSIYALARNI YOPISH
//+------------------------------------------------------------------+
void CloseAllPositions(string reason = "")
{
   for(int i = PositionsTotal() - 1; i >= 0; i--)
   {
      if(!posInfo.SelectByIndex(i)) continue;
      if(posInfo.Magic() != MagicNumber) continue;
      if(posInfo.Symbol() != Symbol()) continue;

      bool closed = trade.PositionClose(posInfo.Ticket());
      if(closed)
         Print("SHOX Robot: Pozitsiya yopildi #", posInfo.Ticket(),
               " Sabab: ", reason, " Natija: ", posInfo.Profit());
      else
         Print("SHOX Robot: Yopishda xato #", posInfo.Ticket(),
               " Xato: ", trade.ResultRetcodeDescription());
   }
}

//+------------------------------------------------------------------+
// QARAMA-QARSHI POZITSIYALAR BORMI?
//+------------------------------------------------------------------+
bool HasOppositePositions(int newDir)
{
   int oppositeDir = (newDir == 1) ? -1 : 1;
   return CountPositions(oppositeDir) > 0;
}

//+------------------------------------------------------------------+
// OXIRGI SAVDO NATIJALARI — SL URILDIMI?
//+------------------------------------------------------------------+
void CheckLastTradeSLHit()
{
   // Tarix orqali oxirgi yopilgan pozitsiyalarni tekshirish
   HistorySelect(TimeCurrent() - 86400 * 3, TimeCurrent());

   bool anyTP  = false;
   bool anySL  = false;
   datetime lastDealTime = 0;

   for(int i = HistoryDealsTotal() - 1; i >= 0; i--)
   {
      ulong ticket = HistoryDealGetTicket(i);
      if(ticket == 0) continue;
      if(HistoryDealGetInteger(ticket, DEAL_MAGIC) != MagicNumber) continue;
      if(HistoryDealGetString(ticket, DEAL_SYMBOL) != Symbol()) continue;
      if(HistoryDealGetInteger(ticket, DEAL_ENTRY) != DEAL_ENTRY_OUT) continue;

      datetime dealTime = (datetime)HistoryDealGetInteger(ticket, DEAL_TIME);
      if(dealTime <= g_lastSignalTime) continue; // Bu signaldan keyingi bitimlar

      double profit = HistoryDealGetDouble(ticket, DEAL_PROFIT);
      ENUM_DEAL_REASON reason = (ENUM_DEAL_REASON)HistoryDealGetInteger(ticket, DEAL_REASON);

      if(reason == DEAL_REASON_SL || profit < 0) anySL = true;
      else anyTP = true;
   }

   // Agar faqat SL bilan yopilgan bo'lsa → martingale oshir
   if(anySL && !anyTP)
   {
      if(!g_lastWasSL)
      {
         g_martingaleStep++;
         g_lastWasSL = true;
         Print("SHOX Robot: SL urdi → Martingale qadam: ", g_martingaleStep,
               " Keyingi lot: ", CalcLot());
      }
   }
   else if(anyTP)
   {
      // TP urdi → martingale reset
      if(g_martingaleStep > 0)
      {
         Print("SHOX Robot: TP urdi → Martingale reset (", g_martingaleStep, " → 0)");
         g_martingaleStep = 0;
      }
      g_lastWasSL = false;
   }
}

//+------------------------------------------------------------------+
// KUNLIK ZARAR CHEGARASI
//+------------------------------------------------------------------+
bool IsDailyLossLimitReached()
{
   if(MaxDailyLossPercent <= 0) return false;

   // Yangi kun boshimi?
   MqlDateTime nowDt, startDt;
   TimeToStruct(TimeCurrent(), nowDt);
   TimeToStruct(g_dayStartTime, startDt);
   if(nowDt.day != startDt.day)
   {
      g_dayStartBalance = AccountInfoDouble(ACCOUNT_BALANCE);
      g_dayStartTime    = TimeCurrent();
      return false;
   }

   double balance   = AccountInfoDouble(ACCOUNT_BALANCE);
   double equity    = AccountInfoDouble(ACCOUNT_EQUITY);
   double lossLimit = g_dayStartBalance * MaxDailyLossPercent / 100.0;
   double loss      = g_dayStartBalance - MathMin(balance, equity);

   if(loss >= lossLimit)
   {
      Print("SHOX Robot: Kunlik zarar limiti yetildi! Zarar=",
            DoubleToString(loss, 2), " Limit=", DoubleToString(lossLimit, 2));
      return true;
   }
   return false;
}

//+------------------------------------------------------------------+
// 3 TA BITIM OCHISH (TP1, TP2, TP3 uchun alohida)
//+------------------------------------------------------------------+
bool OpenThreeTrades(const SignalData &sig)
{
   double lot     = CalcLot();
   double point   = SymbolInfoDouble(Symbol(), SYMBOL_POINT);
   int    digits  = (int)SymbolInfoInteger(Symbol(), SYMBOL_DIGITS);
   double ask     = SymbolInfoDouble(Symbol(), SYMBOL_ASK);
   double bid  = SymbolInfoDouble(Symbol(), SYMBOL_BID);

   double sl  = NormalizeDouble(sig.sl,  digits);
   double tp1 = NormalizeDouble(sig.tp1, digits);
   double tp2 = NormalizeDouble(sig.tp2, digits);
   double tp3 = NormalizeDouble(sig.tp3, digits);

   string comment = "SHOX_" + (sig.dir == 1 ? "BUY" : "SELL");
   int opened = 0;

   for(int i = 1; i <= 3; i++)
   {
      double tp = (i == 1) ? tp1 : (i == 2) ? tp2 : tp3;
      string cmt = comment + "_TP" + IntegerToString(i);

      bool ok = false;
      if(sig.dir == 1)
         ok = trade.Buy(lot, Symbol(), ask, sl, tp, cmt);
      else
         ok = trade.Sell(lot, Symbol(), bid, sl, tp, cmt);

      if(ok)
      {
         opened++;
         Print("SHOX Robot: ", (sig.dir == 1 ? "BUY" : "SELL"), " #", i,
               " Lot=", lot, " SL=", sl, " TP", i, "=", tp,
               " Ticket=", trade.ResultOrder());
      }
      else
      {
         Print("SHOX Robot: Bitim ochishda xato #", i,
               " Kod=", trade.ResultRetcode(),
               " Xato=", trade.ResultRetcodeDescription());
      }
   }

   return opened == 3;
}

//+------------------------------------------------------------------+
// ASOSIY OnTick
//+------------------------------------------------------------------+
void OnTick()
{
   if(!EnableTrading)
   {
      Print("SHOX Robot: EnableTrading=false, savdo o'chirilgan.");
      return;
   }

   // Faqat yangi bar boshida ishlash (har tickda emas)
   static datetime lastBarTime = 0;
   datetime currentBarTime = iTime(Symbol(), PERIOD_CURRENT, 0);
   bool isNewBar = (currentBarTime != lastBarTime);
   if(isNewBar)
   {
      Print("SHOX Robot: Yangi bar. currentBarTime=", TimeToString(currentBarTime, TIME_DATE|TIME_SECONDS));
      lastBarTime = currentBarTime;
   }

   // Kunlik zarar tekshiruv
   if(IsDailyLossLimitReached())
   {
      if(CountPositions() > 0)
         CloseAllPositions("Kunlik zarar limiti");
      return;
   }

   // Yangi barda martingale va SL holatini yangilash
   if(isNewBar && CountPositions() == 0)
      CheckLastTradeSLHit();

   // Signalni o'qish (har tickda — tez javob uchun)
   SignalData sig = ReadSignal();
   Print("SHOX Robot: ReadSignal returned dir=", sig.dir,
         " barTime=", TimeToString(sig.barTime, TIME_DATE|TIME_SECONDS),
         " entry=", sig.entryPrice);
   if(sig.dir == 0)
   {
      Print("SHOX Robot: Signal yo'q. OnTick tugadi.");
      return;
   }
   if(!IsNewSignal(sig))
   {
      Print("SHOX Robot: Signal eski yoki takror. g_lastSignalTime=", TimeToString(g_lastSignalTime, TIME_DATE|TIME_SECONDS),
            " g_lastSignalDir=", g_lastSignalDir);
      return;
   }

   // Yangi signal — qarama-qarshi pozitsiyalar yopiladi
   if(HasOppositePositions(sig.dir))
   {
      Print("SHOX Robot: Qarama-qarshi pozitsiyalar yopilmoqda...");
      CloseAllPositions("Qarama-qarshi signal");
      Sleep(500); // Serverga jo'natish uchun qisqa kutish
   }

   // Allaqachon shu yo'nalishda pozitsiya bor — qayta kirmaslik
   if(CountPositions(sig.dir) > 0) return;

   // 3 ta bitim ochish
   bool success = OpenThreeTrades(sig);

   if(success)
   {
      // Signal vaqtini saqlash — qayta kirishni oldini olish
      g_lastSignalTime = sig.barTime;
      g_lastSignalDir  = sig.dir;
      g_lastWasSL      = false;

      Print("SHOX Robot: Yangi signal qabul qilindi. ",
            (sig.dir == 1 ? "BUY" : "SELL"),
            " | SL=", sig.sl,
            " | TP1=", sig.tp1,
            " | TP2=", sig.tp2,
            " | TP3=", sig.tp3,
            " | Lot=", CalcLot(),
            " | Martingale qadam=", g_martingaleStep);
   }
}

//+------------------------------------------------------------------+
// OnTradeTransaction — real-time SL/TP kuzatish
//+------------------------------------------------------------------+
void OnTradeTransaction(const MqlTradeTransaction &trans,
                        const MqlTradeRequest      &request,
                        const MqlTradeResult       &result)
{
   // Pozitsiya yopilganda (SL yoki TP)
   if(trans.type != TRADE_TRANSACTION_DEAL_ADD) return;

   ulong dealTicket = trans.deal;
   if(!HistoryDealSelect(dealTicket)) return;

   if(HistoryDealGetInteger(dealTicket, DEAL_MAGIC) != MagicNumber) return;
   if(HistoryDealGetString(dealTicket, DEAL_SYMBOL) != Symbol()) return;
   if(HistoryDealGetInteger(dealTicket, DEAL_ENTRY) != DEAL_ENTRY_OUT) return;

   double profit = HistoryDealGetDouble(dealTicket, DEAL_PROFIT);
   ENUM_DEAL_REASON reason = (ENUM_DEAL_REASON)HistoryDealGetInteger(dealTicket, DEAL_REASON);
   string comment = HistoryDealGetString(dealTicket, DEAL_COMMENT);

   if(reason == DEAL_REASON_SL)
   {
      Print("SHOX Robot: SL urildi | Ticket=", dealTicket,
            " | Zarar=", DoubleToString(profit, 2));
      // Martingale OnTick da yangi barda yangilanadi
   }
   else if(reason == DEAL_REASON_TP)
   {
      Print("SHOX Robot: TP urildi | Ticket=", dealTicket,
            " | Foyda=", DoubleToString(profit, 2),
            " | Comment=", comment);

      // Agar 3 ta pozitsiyadan barcha TP urilsa → reset
      if(CountPositions() == 0)
      {
         g_martingaleStep = 0;
         g_lastWasSL = false;
         Print("SHOX Robot: Barcha pozitsiyalar yopildi → Martingale reset");
      }
   }
}
//+------------------------------------------------------------------+
