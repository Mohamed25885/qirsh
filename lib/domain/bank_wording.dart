import 'money.dart';
import 'quick_entry_parser.dart';

/// How many matching answers in a row it takes until Qirsh stops asking
/// (ADR 0066).
const answersToLearn = 3;

/// The only words a wording can hold, in [normaliseKeyword] form: what banks
/// say, and never a name. Changing the list makes Qirsh forget what it learned,
/// since every wording is then another one.
final _words = {
  ...('a account acct added after amount an and approved at atm auth '
          'incoming outgoing spent declined charge atm statement otp password offer '
          'وارده صادره الوارد الصادر مرفوض مرفوضه كشف رمز عرض '
          'authorization available avl bal balance bank been bill by card cash '
          'charged code collected commission completed confirmed credit credited '
          'customer date dear debit debited deducted deposit deposited due ending '
          'expires failed fee fees for from has have hold in installment instalment '
          'instapay interest into is limit loan made merchant mobile money new no not '
          'number of on online order paid payment pending points pos posted processed '
          'purchase received ref reference refund refunded request requested required '
          'reserved reversed salary sent service settled successful successfully the '
          'time to top transaction transfer transferred trx txn up used using via '
          'wallet was were will with withdrawal withdrawn you your '
          'تم تمت سيتم عمليه العمليه حركه معامله شراء مشتريات سحب ايداع تحويل حواله '
          'دفع سداد خصم اضافه اضيف استلام استقبال وارد صادر رسوم مصاريف عموله فائده '
          'فوائد قسط قرض راتب مرتب استرداد استرجاع قيد الانتظار معلق حجز مبلغ بمبلغ '
          'بقيمه قيمه من الي على علي في عند لدي بطاقه بطاقتك البطاقه ببطاقتك ببطاقه '
          'الائتمان الخصم المباشر حساب حسابك الحساب لحسابك بحسابك رصيد رصيدك الرصيد '
          'المتاح الحد بتاريخ يوم الساعه رقم المنتهيه المنتهي عزيزي العميل ناجحه '
          'بنجاح انستاباي محفظه محفظتك نقدي نقدا الصراف الالي ماكينه فاتوره طلب مرجع '
          'باستخدام عبر بواسطه شحن كود رمز و او هو هي لم لن ')
      .trim()
      .split(' '),
};

/// How a bank wrote [text], without what it says: its words from a fixed list,
/// and one `_` for whatever stands between them. So the same message about
/// another amount, card, day or shop is the same wording, and nobody's name or
/// number can be in one. Null when too little is left to tell it by.
String? bankWording(String text) {
  final said = <String>[];
  for (final m in RegExp(
    r'\d[\d.,:/*-]*|\p{L}+',
    unicode: true,
  ).allMatches(normaliseKeyword(Money.normaliseDigits(text)))) {
    final word = _words.contains(m[0]) ? m[0]! : '_';
    if (word != '_' || said.lastOrNull != '_') said.add(word);
  }
  return said.where((w) => w != '_').length < 3 ? null : said.join(' ');
}
