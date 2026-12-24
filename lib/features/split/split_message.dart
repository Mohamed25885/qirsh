import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/digits.dart';
import '../../core/format_day.dart';
import '../../core/format_money.dart';
import '../../domain/bill_split.dart';
import '../../domain/money.dart';
import '../../domain/number_marks.dart';

/// The app's words in a language, which may not be the one it is in.
final messageWordsProvider =
    FutureProvider.family<Map<String, Object?>, String>(
      (_, language) async => jsonDecode(
        await rootBundle.loadString('assets/translations/$language.json'),
      ) as Map<String, Object?>,
    );

/// [split] as a plain-text message in [language], whose [words] these are
/// (ADR 0034): the whole bill, or with [only] what that one had and pays.
///
/// The whole bill leaves out the user when they paid: it goes to the others.
String splitMessage(
  BillSplit split,
  Map<String, Object?> words, {
  required String language,
  NumberMarks marks = NumberMarks.standard,
  bool arabicIndic = false,
  String? only,
}) {
  // An English message is for someone who may not read Arabic-Indic digits.
  final indic = arabicIndic && language == 'ar';
  String word(String key, [String arg = '']) =>
      (words[key]! as String).replaceFirst('{}', arg);
  String digits(String text) => indic ? toArabicIndic(text) : text;
  String money(int minor) => moneyLine(
    Money(minor, split.currency),
    language,
    marks: marks,
    arabicIndic: indic,
  );
  String amount(int minor) {
    final p = moneyParts(
      Money(minor, split.currency),
      marks: marks,
      arabicIndic: indic,
    );
    return '$ltrIsolateStart${p.sign}${p.whole}${p.fraction}$ltrIsolateEnd';
  }

  String dish(SplitDish d) => d.quantity == 1
      ? isolate(d.name)
      : '${isolate(d.name)} ${digits('×${d.quantity}')}';

  // Names and amounts are isolated, so a chat app that takes each line's
  // direction from its text would find none: an RLM or LRM says it.
  final mark = language == 'ar' ? '\u200f' : '\u200e';
  final shares = split.shares;
  String pays(String id) {
    final name = id == splitMe
        ? word('messageMe')
        : isolate(split.people.firstWhere((p) => p.id == id).name);
    final toPay = shares.toPay(id).minorUnits;
    return [
      toPay < 0
          ? '$name · ${word('getsBack', money(-toPay))}'
          : '$name ${money(toPay)}',
      if (id == split.depositBy && split.deposit > 0)
        word('paidDeposit', money(split.deposit)),
    ].join(' · ');
  }

  final day = formatDay(
    DateTime(split.day.year, split.day.month, split.day.day),
    language,
    arabicIndicDigits: indic,
  );
  return [
    '${split.title.isEmpty ? word('sharedBill') : isolate(split.title)} · $day',
    if (only == null) ...[
      for (final d in split.dishes) '${dish(d)} ${amount(d.price)}',
      for (final (key, minor) in [
        ('service', shares.service.minorUnits),
        ('tax', shares.tax.minorUnits),
        ('tip', split.tip),
        ('delivery', split.delivery),
        ('rounding', split.rounding),
        ('discount', -split.discount),
      ])
        if (minor != 0) '${word('extra_$key')} ${amount(minor)}',
      word('totalAmount', money(shares.total.minorUnits)),
    ] else
      for (final d in split.dishes)
        if (d.eaters.contains(only))
          d.percents == null
              ? dish(d)
              : '${dish(d)} · ${digits('${d.percents![only]}%')}',
    '',
    if (only != null)
      pays(only)
    else
      for (final id in split.everyone)
        if (id != splitMe || !split.iPaid) pays(id),
  ].map((line) => line.isEmpty ? line : '$mark$line').join('\n');
}
