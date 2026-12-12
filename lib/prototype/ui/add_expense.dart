// PROTOTYPE, throwaway: round 2's Add Expense screen. Nothing is saved.
import 'package:material_ui/material_ui.dart';

import 'prototype.dart';

class AddExpense extends StatefulWidget {
  const AddExpense({super.key, required this.currency});

  /// VND on the Trip, EGP at home.
  final String currency;

  @override
  State<AddExpense> createState() => _AddExpenseState();
}

class _AddExpenseState extends State<AddExpense> {
  var _kind = 0;
  var _category = 0;
  late var _account = widget.currency == 'VND' ? 0 : 3;
  late var _trip = widget.currency == 'VND';
  var _oneOff = false;

  bool get _onTrip => widget.currency == 'VND';

  // Small UPPERCASE caption above each field.
  Widget _caption(String en, String ar) => Padding(
    padding: const EdgeInsetsDirectional.fromSTEB(20, 24, 20, 8),
    child: Text(
      l(context, en, ar),
      style: tt(context).labelSmall!
          .copyWith(color: cs(context).onSurfaceVariant, letterSpacing: 1.2),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final muted = TextStyle(color: cs(context).onSurfaceVariant);
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(l(context, 'Add Expense', 'إضافة مصروف')),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          // Amount first, with the number keyboard up straight away.
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: Row(
              textDirection: TextDirection.ltr,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ActionChip(
                  label: Text(widget.currency),
                  avatar: const Icon(Icons.expand_more, size: 18),
                  shape: const StadiumBorder(),
                  onPressed: () {},
                ),
                const SizedBox(width: 12),
                IntrinsicWidth(
                  child: TextField(
                    autofocus: true,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    textDirection: TextDirection.ltr,
                    textAlign: TextAlign.center,
                    style: tt(context).displayLarge!
                        .copyWith(fontWeight: FontWeight.w300),
                    decoration: InputDecoration(
                      hintText: '0',
                      border: InputBorder.none,
                      hintStyle: TextStyle(color: cs(context).onSurfaceVariant),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: SegmentedButton<int>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                  value: 0,
                  label: Text(l(context, 'Expense', 'مصروف')),
                ),
                ButtonSegment(
                  value: 1,
                  label: Text(l(context, 'Income', 'دخل')),
                ),
                ButtonSegment(
                  value: 2,
                  label: Text(l(context, 'Transfer', 'تحويل')),
                ),
              ],
              selected: {_kind},
              onSelectionChanged: (s) => setState(() => _kind = s.first),
            ),
          ),
          _caption('CATEGORY', 'الفئة'),
          GridView.count(
            crossAxisCount: 4,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            childAspectRatio: 0.78,
            children: [
              for (final (i, (icon, en, ar, color, spent, _))
                  in categories.indexed)
                InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => setState(() => _category = i),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // This month's spend helps pick the right one.
                      Text(
                        spent == 0 ? '' : money('EGP', spent),
                        style: tt(context).labelSmall!.merge(muted),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            width: 2,
                            color: _category == i
                                ? cs(context).primary
                                : Colors.transparent,
                          ),
                        ),
                        child: CircleAvatar(
                          radius: 22,
                          backgroundColor: color.withValues(alpha: 0.18),
                          foregroundColor: color,
                          child: Icon(icon),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l(context, en, ar),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: tt(context).labelSmall,
                      ),
                    ],
                  ),
                ),
            ],
          ),
          _caption('ACCOUNT', 'الحساب'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (i, (icon, en, ar)) in const [
                  (Icons.payments_outlined, 'Cash VND', 'نقدي VND'),
                  (Icons.payments_outlined, 'Cash USD', 'نقدي USD'),
                  (Icons.credit_card, 'Visa ••4521', 'Visa ••4521'),
                  (Icons.account_balance_outlined, 'CIB', 'CIB'),
                ].indexed)
                  ChoiceChip(
                    avatar: Icon(icon, size: 18),
                    label: Text(l(context, en, ar)),
                    selected: _account == i,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _account = i),
                  ),
              ],
            ),
          ),
          _caption('DETAILS', 'التفاصيل'),
          // Inset grouped rows: label leading, value trailing.
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Card.outlined(
              margin: EdgeInsets.zero,
              color: cs(context).surfaceContainerLow,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: cs(context).outlineVariant),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  ListTile(
                    title: Text(l(context, 'Paid Date', 'تاريخ الدفع')),
                    trailing: Text(
                      _onTrip
                          ? l(
                              context,
                              'Today 2:33 AM · Asia/Ho_Chi_Minh',
                              'اليوم 2:33 ص · Asia/Ho_Chi_Minh',
                            )
                          : l(
                              context,
                              'Today 7:44 PM · Africa/Cairo',
                              'اليوم 7:44 م · Africa/Cairo',
                            ),
                      style: muted,
                    ),
                  ),
                  const Divider(height: 1),
                  ExpansionTile(
                    shape: const Border(),
                    title: Text(l(context, 'Coverage', 'التغطية')),
                    trailing: Text(
                      l(context, 'Today only', 'اليوم فقط'),
                      style: muted,
                    ),
                    childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    children: [
                      SegmentedButton<int>(
                        showSelectedIcon: false,
                        segments: [
                          ButtonSegment(
                            value: 0,
                            label: Text(l(context, 'Nights', 'ليالٍ')),
                          ),
                          ButtonSegment(
                            value: 1,
                            label: Text(l(context, 'Days', 'أيام')),
                          ),
                        ],
                        selected: const {0},
                        onSelectionChanged: (_) {},
                      ),
                    ],
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    title: Text(l(context, 'Trip', 'الرحلة')),
                    subtitle: Text(l(context, 'Vietnam', 'فيتنام')),
                    value: _trip,
                    onChanged: (v) => setState(() => _trip = v),
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    title: Text(l(context, 'One-off', 'لمرة واحدة')),
                    value: _oneOff,
                    onChanged: (v) => setState(() => _oneOff = v),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    title: Text(l(context, 'Tags', 'الوسوم')),
                    trailing: Text(l(context, 'None', 'لا شيء'), style: muted),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    title: Text(l(context, 'Note', 'ملاحظة')),
                    trailing: Text(l(context, 'Add', 'أضف'), style: muted),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
              backgroundColor: Theme.of(context).brightness == Brightness.dark
                  ? navy[4]
                  : navy[5],
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(context),
            child: Text(l(context, 'Save', 'حفظ')),
          ),
        ),
      ),
    );
  }
}
