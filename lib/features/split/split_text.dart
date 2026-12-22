import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/digits.dart';
import '../../core/format_money.dart';
import '../../core/number_marks.dart';
import '../../domain/bill_split.dart';
import '../../domain/money.dart';

/// Says a Bill Split's names and amounts in the phone's language and digits.
class SplitText {
  SplitText(this.context, this.ref);

  final BuildContext context;
  final WidgetRef ref;

  String money(int minor, String currency) => isolate(
    moneyLine(
      Money(minor, currency),
      context.locale.languageCode,
      marks: ref.marksNow,
      arabicIndic: ref.arabicIndic,
    ),
  );

  String name(BillSplit split, String id) => id == splitMe
      ? context.tr('you')
      : split.people.firstWhere((p) => p.id == id).name;

  String dish(SplitDish dish) => dish.quantity == 1
      ? dish.name
      : '${isolate(dish.name)} ${ref.digits('×${dish.quantity}')}';

  String percent(int percent) => ref.digits('$percent%');

  String step(SplitStep step) => context.tr('splitStep_${step.name}');
}
