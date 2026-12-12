// PROTOTYPE, throwaway (branch prototype/ui). Not production code.
//
// Question: what should Qirsh's Home and Trip screens look like?
// Three variants of each, mounted on the existing Home route and switched by a
// floating debug pill (variant, language EN/AR, theme light/dark). State lives
// in memory; the data below is hard-coded sample data, nothing is written.
import 'package:easy_localization/easy_localization.dart'
    hide NumberFormat, TextDirection;
import 'package:flutter/foundation.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';

import 'add_expense.dart';
import 'home_variants.dart';
import 'mix_variants.dart';
import 'trip_variants.dart';

final protoThemeMode = ValueNotifier(ThemeMode.dark);
// D · Mix (round 2) opens by default.
final homeVariant = ValueNotifier(3);
final tripVariant = ValueNotifier(3);
final onTrip = ValueNotifier(false);

const homeNames = ['Focus', 'Timeline', 'Tiles', 'Mix'];
const tripNames = ['Ring', 'Day bars', 'Wallet', 'Mix'];

// Palette from the user's STEM reference: a navy ramp (06 = #032371 main),
// a green accent only for money in / under budget, and neutrals.
const navy = [
  Color(0xFFCDD3E3),
  Color(0xFFABB6D0),
  Color(0xFF8191B8),
  Color(0xFF576CA0),
  Color(0xFF2D4889),
  Color(0xFF032371),
  Color(0xFF031D5E),
  Color(0xFF02174B),
  Color(0xFF021239),
  Color(0xFF010C26),
  Color(0xFF010717),
];
const lightBlue = Color(0xFF86A0FA);
const green = Color(0xFF1E9E1E);
const amber = Color(0xFFE0A23B);

/// The good-news green: income, refunds, under budget, savings.
Color positive(BuildContext c) => Theme.of(c).brightness == Brightness.dark
    ? Color.lerp(green, const Color(0xFFD2ECD2), 0.35)!
    : green;

/// The Catch-up line. Copy rule: never encourage spending more. Under budget
/// shows savings (green); only over budget suggests a lower daily spend (amber).
/// [ahead] is USD under budget so far (negative when over).
Widget catchUpLine(
  BuildContext context,
  num ahead, {
  TextAlign align = TextAlign.start,
}) {
  final over = -ahead;
  return Text(
    ahead >= 0
        ? l(
            context,
            '${money('USD', ahead)} saved so far · on track',
            'وفّرت ${money('USD', ahead)} حتى الآن · على المسار',
          )
        : l(
            context,
            '${money('USD', over)} over · spend about ${money('USD', (41 - over / 4).round())}/day for the next 4 days to get back on track',
            'تجاوزت بـ ${money('USD', over)} · أنفق نحو ${money('USD', (41 - over / 4).round())} يوميًا للأيام الأربعة القادمة لتعود إلى المسار',
          ),
    textAlign: align,
    style: TextStyle(color: ahead >= 0 ? positive(context) : amber),
  );
}

/// Charts and rings: Light Blue on dark, navy 06 on light.
Color chart(BuildContext c) =>
    Theme.of(c).brightness == Brightness.dark ? lightBlue : navy[5];

ThemeData protoTheme(Brightness brightness, String lang) {
  final dark = brightness == Brightness.dark;
  final scheme =
      ColorScheme.fromSeed(seedColor: navy[5], brightness: brightness).copyWith(
        primary: dark ? lightBlue : navy[5],
        onPrimary: dark ? navy[9] : Colors.white,
        primaryContainer: dark ? navy[6] : navy[0],
        onPrimaryContainer: dark ? navy[0] : navy[8],
        secondaryContainer: dark ? navy[7] : navy[1],
        onSecondaryContainer: dark ? navy[0] : navy[8],
        tertiary: green,
        surface: dark ? navy[10] : const Color(0xFFFDFDFD),
        onSurface: dark ? const Color(0xFFF5F5F5) : const Color(0xFF0A0A0A),
        onSurfaceVariant: dark
            ? const Color(0xFF7B8085)
            : const Color(0xFF666666),
        surfaceContainerLowest: dark ? navy[10] : Colors.white,
        surfaceContainerLow: dark ? navy[9] : const Color(0xFFF5F5F5),
        surfaceContainer: dark ? navy[8] : const Color(0xFFF0F1F5),
        surfaceContainerHigh: dark ? navy[7] : const Color(0xFFE9EBF2),
        surfaceContainerHighest: dark ? navy[6] : navy[0],
        outline: dark ? navy[3] : navy[2],
        outlineVariant: dark ? navy[7] : navy[0],
      );
  final font = lang == 'ar'
      ? GoogleFonts.ibmPlexSansArabic()
      : GoogleFonts.ibmPlexSans();
  return ThemeData(
    colorScheme: scheme,
    fontFamily: font.fontFamily,
    scaffoldBackgroundColor: scheme.surface,
    // No red accents: badges use the blue.
    badgeTheme: BadgeThemeData(
      backgroundColor: scheme.primary,
      textColor: scheme.onPrimary,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
    ),
  );
}

bool isAr(BuildContext c) => Localizations.localeOf(c).languageCode == 'ar';
String l(BuildContext c, String en, String ar) => isAr(c) ? ar : en;
TextTheme tt(BuildContext c) => Theme.of(c).textTheme;
ColorScheme cs(BuildContext c) => Theme.of(c).colorScheme;

/// Western digits in both languages, isolated as a left-to-right run so
/// "EGP 7,850" stays in that order inside Arabic text. Cents only when there are any.
String money(String currency, num amount) =>
    '\u2066$currency ${NumberFormat(amount == amount.roundToDouble() ? '#,##0' : '#,##0.00', 'en').format(amount)}\u2069';

/// A hero figure: the whole number strong, the currency and cents smaller and dimmer.
class BigMoney extends StatelessWidget {
  const BigMoney(this.currency, this.amount, {super.key, this.style});

  final String currency;
  final num amount;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final base = style ?? tt(context).displayMedium!;
    final dim = base.copyWith(
      fontSize: base.fontSize! * 0.45,
      color: cs(context).onSurfaceVariant,
    );
    final text = NumberFormat(
      currency == 'VND' ? '#,##0' : '#,##0.00',
      'en',
    ).format(amount);
    final parts = text.split('.');
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: '\u2066$currency ', style: dim),
          TextSpan(text: parts[0]),
          if (parts.length > 1) TextSpan(text: '.${parts[1]}', style: dim),
          const TextSpan(text: '\u2069'),
        ],
      ),
      style: base.copyWith(fontWeight: FontWeight.w300),
    );
  }
}

// ---- Sample data -----------------------------------------------------------

typedef Account = (
  IconData icon,
  String name,
  String kindEn,
  String kindAr,
  String currency,
  num balance,
  bool owed,
);

const accounts = <Account>[
  (
    Icons.account_balance_outlined,
    'CIB',
    'Bank Account',
    'حساب بنكي',
    'EGP',
    18400,
    false,
  ),
  (
    Icons.credit_card,
    'Visa ••4521',
    'Credit Card',
    'بطاقة ائتمان',
    'EGP',
    3200,
    true,
  ),
  (
    Icons.payments_outlined,
    'EGP',
    'Cash Wallet',
    'محفظة نقدية',
    'EGP',
    950,
    false,
  ),
  (
    Icons.payments_outlined,
    'USD',
    'Cash Wallet',
    'محفظة نقدية',
    'USD',
    120,
    false,
  ),
];

String accountName(BuildContext c, Account a) =>
    a.$3 == 'Cash Wallet' ? '${l(c, a.$3, a.$4)} · ${a.$2}' : a.$2;

// Category colours: blues, teals, greens and amber only.
const food = Color(0xFFE0A23B);
const transport = Color(0xFF2F80ED);
const lodging = Color(0xFF1C9C8C);
const bills = Color(0xFF5B8DEF);
const shopping = Color(0xFF3FA66B);

/// The 12 built-in Categories with this month's spend (EGP) and Category
/// Limit (0 = none). Spends add up to the month's EGP 7,850.
const categories = <(IconData, String, String, Color, num, num)>[
  (Icons.restaurant_outlined, 'Food', 'طعام', food, 1240, 1500),
  (Icons.shopping_basket_outlined, 'Groceries', 'بقالة', shopping, 2180, 3000),
  (Icons.directions_bus_outlined, 'Transport', 'مواصلات', transport, 920, 1200),
  (Icons.bed_outlined, 'Lodging', 'إقامة', lodging, 0, 0),
  (
    Icons.shopping_bag_outlined,
    'Shopping',
    'تسوق',
    Color(0xFF4DB6AC),
    1105,
    1000,
  ),
  (
    Icons.receipt_long_outlined,
    'Bills & utilities',
    'فواتير ومرافق',
    bills,
    1640,
    2000,
  ),
  (Icons.healing_outlined, 'Health', 'صحة', Color(0xFF26C6DA), 450, 800),
  (Icons.movie_outlined, 'Entertainment', 'ترفيه', Color(0xFF9CCC65), 315, 600),
  (
    Icons.hiking_outlined,
    'Travel activities',
    'أنشطة سفر',
    Color(0xFF00897B),
    0,
    0,
  ),
  (Icons.request_quote_outlined, 'Fees', 'رسوم', Color(0xFF78909C), 0, 0),
  (Icons.card_giftcard_outlined, 'Gifts', 'هدايا', Color(0xFFFFB74D), 0, 0),
  (Icons.more_horiz, 'Other', 'أخرى', Color(0xFF90A4AE), 0, 0),
];

/// EGP spent per day of December so far (1st to 11th, today). Sat 5 to Tue 8
/// were quiet, so this week (from Saturday) is EGP 2,980.
const decemberDays = [
  1620.0,
  980.0,
  1770.0,
  500.0,
  0.0,
  0.0,
  0.0,
  0.0,
  1200.30,
  1054.70,
  725.0,
];

/// An Entry: what was paid in its own currency, and that amount converted.
typedef Entry = (
  IconData icon,
  Color color,
  String en,
  String ar,
  String currency,
  num original,
  num converted,
);

/// Home Mode entries (converted to EGP), newest day first.
const homeDays = <(String, String, List<Entry>)>[
  (
    'Today',
    'اليوم',
    [
      (
        Icons.shopping_basket_outlined,
        shopping,
        'Carrefour groceries',
        'بقالة كارفور',
        'EGP',
        640,
        640,
      ),
      (Icons.local_cafe_outlined, food, 'Coffee', 'قهوة', 'EGP', 85, 85),
    ],
  ),
  (
    'Yesterday',
    'أمس',
    [
      (Icons.movie_outlined, bills, 'Netflix', 'نتفليكس', 'USD', 7.99, 394.70),
      (
        Icons.local_taxi_outlined,
        transport,
        'Uber home',
        'أوبر للبيت',
        'EGP',
        140,
        140,
      ),
      (
        Icons.bolt_outlined,
        bills,
        'Electricity bill',
        'فاتورة الكهرباء',
        'EGP',
        520,
        520,
      ),
    ],
  ),
  (
    'Wed 9 Dec',
    'الأربعاء 9 ديسمبر',
    [
      (Icons.restaurant_outlined, food, 'Koshary', 'كشري', 'EGP', 95, 95),
      (
        Icons.shopping_bag_outlined,
        shopping,
        'Amazon.com',
        'أمازون',
        'USD',
        22.40,
        1105.30,
      ),
    ],
  ),
];

/// The Vietnam Trip, today (day 4), converted to USD.
const tripToday = <Entry>[
  (
    Icons.bed_outlined,
    lodging,
    'Hostel · night 4 of 4',
    'نُزل · الليلة 4 من 4',
    'USD',
    12,
    12,
  ),
  (Icons.ramen_dining_outlined, food, 'Phở bò', 'فو بو', 'VND', 150000, 5.90),
  (
    Icons.two_wheeler_outlined,
    transport,
    'Grab to Old Quarter',
    'جراب إلى الحي القديم',
    'VND',
    85000,
    3.35,
  ),
  (
    Icons.local_cafe_outlined,
    food,
    'Egg coffee',
    'قهوة بالبيض',
    'VND',
    54000,
    2.15,
  ),
];
const hostel = (
  Icons.bed_outlined,
  lodging,
  'Hostel · 4 nights',
  'نُزل · 4 ليالٍ',
  'USD',
  48,
  48,
);

/// USD spent per Trip day so far (25 days, 12 Dec to 5 Jan).
const tripDaySpend = [35.20, 47.30, 40.10, 23.40];
const tripDays = 25;

/// An Entry row: round Category icon, the converted amount on the main line and
/// the original amount underneath when it was paid in another currency.
class EntryRow extends StatelessWidget {
  const EntryRow(this.e, {super.key, required this.home, this.note});

  final Entry e;
  final String home;
  final String? note;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: const EdgeInsetsDirectional.symmetric(horizontal: 20),
    leading: CircleAvatar(
      backgroundColor: e.$2.withValues(alpha: 0.18),
      foregroundColor: e.$2,
      child: Icon(e.$1, size: 20),
    ),
    title: Text(l(context, e.$3, e.$4)),
    subtitle: note == null ? null : Text(note!),
    trailing: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(money(home, e.$7), style: tt(context).bodyLarge),
        if (e.$5 != home)
          Text(
            money(e.$5, e.$6),
            style: tt(context).bodySmall!
                .copyWith(color: cs(context).onSurfaceVariant),
          ),
      ],
    ),
  );
}

/// A day group header: the date, and that day's total at the trailing end.
class DayHeader extends StatelessWidget {
  const DayHeader(this.label, this.total, {super.key});

  final String label;
  final String total;

  @override
  Widget build(BuildContext context) {
    final style = tt(context).labelLarge!
        .copyWith(color: cs(context).onSurfaceVariant);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(20, 20, 20, 4),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          Text(total, style: style),
        ],
      ),
    );
  }
}

// ---- Mounting ----------------------------------------------------------------

/// The Home route's body while prototyping.
class PrototypeHome extends StatelessWidget {
  const PrototypeHome({super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: homeVariant,
    builder: (_, v, _) => [
      const HomeFocus(),
      const HomeTimeline(),
      const HomeTiles(),
      const HomeMix(),
    ][v],
  );
}

Future<void> openTrip(BuildContext context) async {
  onTrip.value = true;
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ValueListenableBuilder(
        valueListenable: tripVariant,
        builder: (_, v, _) => [
          const TripRing(),
          const TripBars(),
          const TripWallet(),
          const TripMix(),
        ][v],
      ),
    ),
  );
  onTrip.value = false;
}

void openAddExpense(BuildContext context) => Navigator.of(context).push(
  MaterialPageRoute<void>(
    fullscreenDialog: true,
    builder: (_) => AddExpense(currency: onTrip.value ? 'VND' : 'EGP'),
  ),
);

/// Wraps the whole app so the pill floats over every route. Debug only.
Widget prototypeBuilder(BuildContext context, Widget? child) =>
    kDebugMode ? Stack(children: [child!, const _Switcher()]) : child!;

// ---- Shared bits -------------------------------------------------------------

/// The typed entry line. Doesn't do anything yet.
class QuickEntryBar extends StatelessWidget {
  const QuickEntryBar({super.key, required this.hintEn, required this.hintAr});

  final String hintEn;
  final String hintAr;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 12),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              // The "full form" path: submitting the line opens Add Expense.
              onSubmitted: (_) => openAddExpense(context),
              decoration: InputDecoration(
                hintText: l(context, hintEn, hintAr),
                filled: true,
                fillColor: cs(context).surfaceContainerHigh,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(28),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsetsDirectional.only(start: 20),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.mic_none),
                  onPressed: () {},
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filled(
            onPressed: () => openAddExpense(context),
            icon: const Icon(Icons.add),
            iconSize: 28,
          ),
        ],
      ),
    ),
  );
}

/// Trip title with a dropdown that opens the Trip switcher sheet.
PreferredSizeWidget tripAppBar(BuildContext context, {List<Widget>? actions}) =>
    AppBar(
      actions: actions,
      title: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => showModalBottomSheet<void>(
          context: context,
          showDragHandle: true,
          builder: (context) => SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final (flag, en, ar, dates, total, active) in [
                  (
                    '🇻🇳',
                    'Vietnam',
                    'فيتنام',
                    l(context, '12 Dec – 5 Jan', '12 ديسمبر – 5 يناير'),
                    money('USD', 146),
                    true,
                  ),
                  (
                    '🇪🇬',
                    'Dahab',
                    'دهب',
                    l(context, '3 – 9 Aug', '3 – 9 أغسطس'),
                    money('EGP', 6200),
                    false,
                  ),
                  (
                    '🇹🇷',
                    'Istanbul',
                    'إسطنبول',
                    l(context, '14 – 20 Mar', '14 – 20 مارس'),
                    money('USD', 820),
                    false,
                  ),
                ])
                  ListTile(
                    leading: Text(flag, style: const TextStyle(fontSize: 28)),
                    title: Text(l(context, en, ar)),
                    subtitle: Text(dates),
                    trailing: Text(total, style: tt(context).titleSmall),
                    selected: active,
                    onTap: () => Navigator.pop(context),
                  ),
                ListTile(
                  leading: const Icon(Icons.add),
                  title: Text(l(context, 'New Trip', 'رحلة جديدة')),
                  onTap: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '🇻🇳  ${l(context, 'Vietnam', 'فيتنام')}',
              style: tt(context).titleLarge,
            ),
            const Icon(Icons.arrow_drop_down),
          ],
        ),
      ),
    );

// ---- Switcher pill -----------------------------------------------------------

class _Switcher extends StatelessWidget {
  const _Switcher();

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    // Out of the way while the keyboard is up (e.g. on Add Expense).
    if (MediaQuery.viewInsetsOf(context).bottom > 0) return const SizedBox();
    return Positioned(
      bottom: bottom + 170,
      left: 0,
      right: 0,
      child: Center(
        // Dev tooling, so it stays left-to-right in Arabic too.
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: ListenableBuilder(
            listenable: Listenable.merge([
              onTrip,
              homeVariant,
              tripVariant,
              protoThemeMode,
            ]),
            builder: (context, _) {
              final variant = onTrip.value ? tripVariant : homeVariant;
              final names = onTrip.value ? tripNames : homeNames;
              void step(int d) => variant.value = (variant.value + d) % 4;
              final ar = isAr(context);
              final dark = protoThemeMode.value == ThemeMode.dark;
              const fg = Colors.white;
              return Material(
                color: Colors.black87,
                elevation: 8,
                shape: const StadiumBorder(
                  side: BorderSide(color: Colors.amber, width: 1.5),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      color: fg,
                      icon: const Icon(Icons.chevron_left),
                      onPressed: () => step(-1),
                    ),
                    Text(
                      '${'ABCD'[variant.value]} · ${names[variant.value]}',
                      style: const TextStyle(
                        color: fg,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    IconButton(
                      color: fg,
                      icon: const Icon(Icons.chevron_right),
                      onPressed: () => step(1),
                    ),
                    TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.amber,
                        minimumSize: const Size(36, 36),
                      ),
                      onPressed: () =>
                          context.setLocale(Locale(ar ? 'en' : 'ar')),
                      child: Text(ar ? 'AR' : 'EN'),
                    ),
                    IconButton(
                      color: Colors.amber,
                      iconSize: 18,
                      icon: Icon(dark ? Icons.dark_mode : Icons.light_mode),
                      onPressed: () => protoThemeMode.value = dark
                          ? ThemeMode.light
                          : ThemeMode.dark,
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
