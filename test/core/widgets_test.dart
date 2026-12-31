import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/core/theme.dart';
import 'package:qirsh/core/widgets/hero_amount_field.dart';
import 'package:qirsh/core/widgets/money_text.dart';
import 'package:qirsh/core/widgets/widgets.dart';
import 'package:qirsh/data/tables.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/rate.dart';

import '../widget_helpers.dart';

/// Where the [i]th character of [text] (one rendered paragraph) is drawn.
double _xOf(WidgetTester tester, Finder text, String plain, String char) {
  final paragraph = tester.renderObject<RenderParagraph>(text);
  final i = plain.indexOf(char);
  expect(i, isNot(-1), reason: '"$char" in "$plain"');
  final box = paragraph
      .getBoxesForSelection(TextSelection(baseOffset: i, extentOffset: i + 1))
      .single;
  return box.left;
}

/// Every Arabic-RTL, text-scale-1.3 case below fails on any overflow, through
/// pumpInArabic.
void main() {
  displayCurrencyLineTests();
  for (final direction in TextDirection.values) {
    testWidgets('a ValueRow puts a short value at the end, $direction', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: direction,
            child: const Material(
              child: ValueRow(label: 'Rate', value: '18%'),
            ),
          ),
        ),
      );
      final row = tester.getRect(find.byType(ValueRow));
      final text = tester.renderObject<RenderParagraph>(find.text('18%'));
      final box = text
          .getBoxesForSelection(
            const TextSelection(baseOffset: 0, extentOffset: 3),
          )
          .map((b) => b.toRect().shift(text.localToGlobal(Offset.zero)))
          .reduce((a, b) => a.expandToInclude(b));
      expect(
        direction == TextDirection.ltr
            ? row.right - box.right
            : box.left - row.left,
        closeTo(16, 1),
      );
    });
  }
  group('MoneyText', () {
    testWidgets('in Arabic, the + and the code stay left of the number', (
      tester,
    ) async {
      await pumpInArabic(
        tester,
        MoneyText(Money(2500000, 'EGP'), income: true),
      );
      final text = find.byType(RichText).first;
      final plain = tester.widget<RichText>(text).text.toPlainText();

      final plus = _xOf(tester, text, plain, '+');
      final code = _xOf(tester, text, plain, 'E');
      final number = _xOf(tester, text, plain, '2');
      expect(plus, lessThan(code));
      expect(code, lessThan(number));
    });

    testWidgets('income is green; amounts show no minus sign, a word instead', (
      tester,
    ) async {
      await pumpInArabic(
        tester,
        Column(
          children: [
            MoneyText(Money(2500000, 'EGP'), income: true),
            MoneyText(Money(-1250, 'EGP')),
          ],
        ),
      );
      final income = tester.widget<Text>(find.byType(Text).first);
      expect(income.style!.color, const Color(0xFF1E9E1E));

      final below = find.textContaining('EGP 12.50', findRichText: true);
      expect(below, findsOneWidget);
      final plain = tester.widget<RichText>(below).text.toPlainText();
      expect(plain, isNot(contains('-')));
      expect(plain, contains('تحت الصفر'));
    });

    testWidgets('in Arabic, "below zero" follows the amount, on its left', (
      tester,
    ) async {
      await pumpInArabic(tester, MoneyText(Money(-1250, 'EGP')));
      final text = find.byType(RichText).first;
      final plain = tester.widget<RichText>(text).text.toPlainText();

      final code = _xOf(tester, text, plain, 'E');
      final words = _xOf(tester, text, plain, 'ت');
      // Right-to-left reading: the amount first (rightmost), then the words.
      expect(words, lessThan(code));
      expect(plain.indexOf('E'), lessThan(plain.indexOf('ت')));
    });

    testWidgets('the hero style is light, with smaller muted code and cents', (
      tester,
    ) async {
      await pumpInArabic(tester, MoneyText(Money(785000, 'EGP'), hero: true));
      final text = tester.widget<Text>(
        find.descendant(
          of: find.byType(MoneyText),
          matching: find.byType(Text),
        ),
      );
      expect(text.style!.fontWeight, FontWeight.w300);
      final spans = <String, TextStyle?>{};
      text.textSpan!.visitChildren((span) {
        if (span is TextSpan && span.text != null) {
          spans[span.text!.trim()] = span.style;
        }
        return true;
      });
      const muted = Color(0xFF7B8085);
      expect(spans['7,850']?.color, isNull); // the base colour, not muted
      expect(spans['.00']!.color, muted);
      expect(spans['.00']!.fontSize, lessThan(text.style!.fontSize!));
      expect(spans['EGP']!.color, muted);
    });

    testWidgets('shows Arabic-Indic digits when the phone is set to', (
      tester,
    ) async {
      await pumpInArabic(
        tester,
        MoneyText(Money(1250, 'EGP')),
        phoneStorage: {'arabicIndicDigits': true},
      );
      expect(find.textContaining('١٢٫٥٠', findRichText: true), findsOneWidget);
    });
  });

  testWidgets('EntryRow shows the converted amount, the original underneath', (
    tester,
  ) async {
    await pumpInArabic(
      tester,
      EntryRow(
        category: 'entertainment',
        title: 'اشتراك نتفليكس الشهري للعائلة كلها',
        amount: Money(39470, 'EGP'),
        original: Money(799, 'USD'),
      ),
    );
    final converted = tester.getRect(
      find.textContaining('EGP 394.70', findRichText: true),
    );
    final original = tester.getRect(
      find.textContaining('USD 7.99', findRichText: true),
    );
    expect(original.top, greaterThanOrEqualTo(converted.bottom));
    expect(find.byIcon(Icons.movie_outlined), findsOneWidget);
  });

  testWidgets('EntryRow keeps a long amount on one line (#129)', (
    tester,
  ) async {
    double heightOf(String text) =>
        tester.getSize(find.textContaining(text, findRichText: true)).height;
    await pumpInArabic(
      tester,
      Center(
        child: SizedBox(
          width: 340,
          child: Column(
            children: [
              for (final minor in [100, 60000000])
                EntryRow(
                  category: 'food',
                  title: 'A Title long enough to need all of the row',
                  amount: Money(minor, 'EGP'),
                ),
            ],
          ),
        ),
      ),
    );
    expect(heightOf('EGP 600,000.00'), heightOf('EGP 1.00'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('EntryRow hides the original when it is in the same currency', (
    tester,
  ) async {
    await pumpInArabic(
      tester,
      EntryRow(
        category: 'food',
        title: 'قهوة',
        amount: Money(8500, 'EGP'),
        original: Money(8500, 'EGP'),
      ),
    );
    expect(
      find.textContaining('EGP 85.00', findRichText: true),
      findsOneWidget,
    );
  });

  testWidgets('DayGroupHeader shows the date and the day total', (
    tester,
  ) async {
    await pumpInArabic(
      tester,
      DayGroupHeader(label: 'الأربعاء 9 ديسمبر', total: Money(120030, 'EGP')),
    );
    expect(find.text('الأربعاء 9 ديسمبر'), findsOneWidget);
    expect(
      find.textContaining('EGP 1,200.30', findRichText: true),
      findsOneWidget,
    );
  });

  testWidgets('QuickEntryBar types, submits, and opens the form on +', (
    tester,
  ) async {
    var opened = 0;
    final submitted = <String>[];
    var accept = false;
    await pumpInArabic(
      tester,
      QuickEntryBar(
        onAdd: () => opened++,
        onScan: () {},
        onSubmit: (text) async {
          submitted.add(text);
          return accept;
        },
      ),
    );
    expect(find.text('85 قهوة كاش'), findsOneWidget);
    // The keyboard has its own microphone.
    expect(find.byIcon(Icons.mic_none), findsNothing);
    await tester.tap(find.byIcon(Icons.add));
    expect(opened, 1);

    // It is a plain text field, so dictation from the keyboard lands in it.
    await tester.enterText(find.byType(TextField), '٨٥ قهوة');
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await settle(tester);
    expect(submitted, ['٨٥ قهوة']);
    // Not accepted (could not be read): the text stays to be fixed.
    expect(find.text('٨٥ قهوة'), findsOneWidget);

    accept = true;
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await settle(tester);
    expect(find.text('٨٥ قهوة'), findsNothing);
  });

  testWidgets('FloatingNavBar offers Home, Entries, Reports and Accounts', (
    tester,
  ) async {
    NavTab? picked;
    await pumpInArabic(
      tester,
      Align(
        alignment: Alignment.bottomCenter,
        child: FloatingNavBar(
          selected: NavTab.home,
          onSelected: (tab) => picked = tab,
        ),
      ),
    );
    for (final label in ['الرئيسية', 'القيود', 'التقارير', 'الحسابات']) {
      expect(find.byTooltip(label), findsOneWidget);
    }
    await tester.tap(find.byTooltip('التقارير'));
    expect(picked, NavTab.reports);
  });

  testWidgets('InboxBanner shows the Pending count and Review', (tester) async {
    var tapped = false;
    await pumpInArabic(
      tester,
      InboxBanner(pending: 3, onTap: () => tapped = true),
    );
    expect(find.text('3 معلّقة'), findsOneWidget);
    await tester.tap(find.text('راجِع'));
    expect(tapped, isTrue);
  });

  testWidgets('AccountChip shows an icon, the name and the balance', (
    tester,
  ) async {
    await pumpInArabic(
      tester,
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            AccountChip(
              icon: Icons.payments_outlined,
              name: 'محفظة نقدية',
              balance: Money(95000, 'EGP'),
              onPressed: () {},
            ),
            AccountChip(
              icon: Icons.credit_card,
              name: 'Visa ••4521',
              onPressed: () {},
            ),
          ],
        ),
      ),
    );
    expect(find.text('محفظة نقدية'), findsOneWidget);
    expect(
      find.textContaining('EGP 950.00', findRichText: true),
      findsOneWidget,
    );
  });

  testWidgets('SectionCaption is UPPERCASE and muted', (tester) async {
    await pumpInArabic(tester, const SectionCaption('This month'));
    final caption = tester.widget<Text>(find.text('THIS MONTH'));
    expect(caption.style!.color, const Color(0xFF7B8085));
  });

  testWidgets('InsetGroupedRows puts dividers between its rows', (
    tester,
  ) async {
    await pumpInArabic(
      tester,
      const InsetGroupedRows(
        children: [
          ListTile(
            title: Text('تاريخ الدفع'),
            trailing: Text('السبت، 12 ديسمبر'),
          ),
          ListTile(title: Text('التغطية'), trailing: Text('اليوم فقط')),
          ListTile(title: Text('ملاحظة')),
        ],
      ),
    );
    expect(find.byType(Divider), findsNWidgets(2));
  });

  testWidgets('CategoryGrid shows every built-in Category, 4 to a row, and '
      'picks one on tap', (tester) async {
    String? picked;
    await pumpInArabic(
      tester,
      SingleChildScrollView(
        child: CategoryGrid(
          categories: [
            for (final key in builtInCategories)
              CategoryChoice(id: 'id-$key', builtIn: key, label: key),
          ],
          selected: 'id-food',
          onSelected: (id) => picked = id,
        ),
      ),
    );
    for (final key in builtInCategories) {
      expect(find.byIcon(categoryStyles[key]!.icon), findsOneWidget);
    }
    final food = tester.getCenter(find.byIcon(categoryStyles['food']!.icon));
    final shopping = tester.getCenter(
      find.byIcon(categoryStyles['shopping']!.icon),
    );
    expect(shopping.dy, greaterThan(food.dy)); // the 5th starts a new row
    await tester.tap(find.text('transport'));
    expect(picked, 'id-transport');
  });

  testWidgets('CategoryGrid shows a Category the user added by its name, with '
      'its own icon, and a New Category cell', (tester) async {
    var added = 0;
    await pumpInArabic(
      tester,
      SingleChildScrollView(
        child: CategoryGrid(
          categories: const [
            CategoryChoice(id: 'a', builtIn: 'food', label: 'طعام'),
            CategoryChoice(id: 'b', builtIn: null, label: 'حيوانات أليفة'),
          ],
          selected: 'b',
          onSelected: (_) {},
          onAdd: () => added++,
        ),
      ),
    );
    expect(find.text('حيوانات أليفة'), findsOneWidget);
    expect(find.byIcon(customCategoryStyle.icon), findsOneWidget);
    // It is not shown as the built-in Other.
    expect(find.byIcon(categoryStyles['other']!.icon), findsNothing);
    await tester.tap(find.text('فئة جديدة'));
    expect(added, 1);
  });

  testWidgets(
    'EntryRow shows a user Category\'s icon, and Income with a plus',
    (tester) async {
      await pumpInArabic(
        tester,
        EntryRow(
          category: null,
          title: 'راتب',
          amount: Money(2500000, 'EGP'),
          income: true,
        ),
      );
      expect(find.byIcon(customCategoryStyle.icon), findsOneWidget);
      expect(
        find.textContaining('+EGP 25,000.00', findRichText: true),
        findsOneWidget,
      );
    },
  );

  group('fix round (#35)', () {
    testWidgets('OneLineMoney keeps "owed" on one line in Arabic at 1.3x', (
      tester,
    ) async {
      await pumpInArabic(
        tester,
        Row(
          children: [
            const Expanded(child: Text('موعد سداد Visa الطويل جدًا')),
            OneLineMoney(Money(-430500, 'EGP'), owed: true),
          ],
        ),
      );
      final money = find.descendant(
        of: find.byType(OneLineMoney),
        matching: find.byType(RichText),
      );
      final paragraph = tester.renderObject<RenderParagraph>(money.first);
      // One line at 14 x 1.3 is under 30 high; two would be over 45.
      expect(paragraph.size.height, lessThan(32));
    });

    testWidgets('ChipRow keeps its chips on one line and scrolls', (
      tester,
    ) async {
      await pumpInArabic(
        tester,
        ChipRow(
          children: [
            for (var i = 0; i < 6; i++)
              ChoiceChip(label: Text('نوع $i'), selected: i == 0),
          ],
        ),
      );
      final tops = {
        for (final e in find.byType(ChoiceChip).evaluate())
          tester.getTopLeft(find.byWidget(e.widget)).dy,
      };
      expect(tops, hasLength(1));
      expect(find.byType(Scrollable), findsOneWidget);
    });

    test('HeroAmountController mutes and shrinks the cents', () {
      final c = HeroAmountController(text: '85.50');
      addTearDown(c.dispose);
      final span = c.buildTextSpan(
        context: _FakeContext(),
        style: const TextStyle(fontSize: 56),
        withComposing: false,
      );
      final parts = span.children!.cast<TextSpan>();
      expect(parts.first.text, '85');
      expect(parts.last.text, '.50');
      expect(parts.last.style!.fontSize, 22);
    });
  });
}

void displayCurrencyLineTests() {
  testWidgets('DisplayCurrencyLine reads "≈ USD 645", whole units', (
    tester,
  ) async {
    await pumpInArabic(
      tester,
      DisplayCurrencyLine(
        Money(3500000, 'EGP'),
        currency: 'USD',
        rate: Rate.tryParse('0.018428')!,
      ),
    );
    final text = tester
        .widget<RichText>(
          find.descendant(
            of: find.byType(DisplayCurrencyLine),
            matching: find.byType(RichText),
          ),
        )
        .text
        .toPlainText();
    expect(text.replaceAll(RegExp('[\u2066-\u2069]'), ''), '≈ USD 645');
  });

  Future<String> line(
    WidgetTester tester,
    Money amount,
    String currency,
    String rate,
  ) async {
    await pumpInArabic(
      tester,
      DisplayCurrencyLine(
        amount,
        currency: currency,
        rate: Rate.tryParse(rate)!,
      ),
    );
    return tester
        .widget<RichText>(
          find.descendant(
            of: find.byType(DisplayCurrencyLine),
            matching: find.byType(RichText),
          ),
        )
        .text
        .toPlainText()
        .replaceAll(RegExp('[\u2066-\u2069]'), '');
  }

  testWidgets('DisplayCurrencyLine says a negative amount in words', (
    tester,
  ) async {
    // EGP -1,000.00 at 0.02 is USD -20.00.
    expect(
      await line(tester, Money(-100000, 'EGP'), 'USD', '0.02'),
      '≈ USD 20 تحت الصفر',
    );
  });

  testWidgets('DisplayCurrencyLine in a 0-decimal currency', (tester) async {
    // EGP 100.00 at 3.5 is JPY 350.
    expect(await line(tester, Money(10000, 'EGP'), 'JPY', '3.5'), '≈ JPY 350');
  });

  testWidgets('DisplayCurrencyLine rounds a half unit away from zero', (
    tester,
  ) async {
    // EGP 25.00 at 0.02 is exactly USD 0.50.
    expect(await line(tester, Money(2500, 'EGP'), 'USD', '0.02'), '≈ USD 1');
    expect(
      await line(tester, Money(-2500, 'EGP'), 'USD', '0.02'),
      '≈ USD 1 تحت الصفر',
    );
  });
}

class _FakeContext extends Fake implements BuildContext {
  @override
  T? dependOnInheritedWidgetOfExactType<T extends InheritedWidget>({
    Object? aspect,
  }) => null;
}
