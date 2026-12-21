import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../core/format_day.dart';
import '../../core/format_money.dart';
import '../../core/motion/page_route.dart';
import '../../core/number_marks.dart';
import '../../core/save_or_show_error.dart';
import '../../core/widgets/amount_restyler.dart';
import '../../core/widgets/captioned_field.dart';
import '../../core/widgets/hero_amount_field.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/segmented_control.dart';
import '../../core/widgets/widgets.dart';
import '../../data/accounts_repository.dart';
import '../../data/database.dart';
import '../../data/providers.dart';
import '../../domain/account.dart';
import '../../domain/calendar_day.dart';
import '../../domain/installment.dart';
import '../accounts/account_display.dart';
import 'installment_plan_screen.dart';
import 'installment_widgets.dart';

/// The New Installment Plan form (canvas InstallmentNew, InstallmentZero,
/// InstallmentBad; ADR 0038): name, principal, the rate as quoted and its
/// type, period, first due date and the Account charged, with a live preview
/// of each Installment and the True Cost.
class NewInstallmentScreen extends ConsumerStatefulWidget {
  const NewInstallmentScreen({super.key});

  @override
  ConsumerState<NewInstallmentScreen> createState() =>
      _NewInstallmentScreenState();
}

class _NewInstallmentScreenState extends ConsumerState<NewInstallmentScreen> {
  final _name = TextEditingController();
  final _principal = TextEditingController();
  final _rate = TextEditingController();
  FinancingMethod _method = FinancingMethod.flat;
  int _months = 12;
  String? _accountId;
  late DateTime _firstDue;
  bool _initialised = false;
  bool _saving = false;

  static const _periods = [6, 12, 18, 24];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialised) return;
    _initialised = true;
    final now = ref.read(clockProvider)();
    // The first due date defaults to the same day next month, as the canvas
    // shows (25 Oct for a plan made in late September).
    _firstDue = DateTime(now.year, now.month + 1, now.day);
  }

  @override
  void dispose() {
    _name.dispose();
    _principal.dispose();
    _rate.dispose();
    super.dispose();
  }

  /// The Account the plan is charged to: the picked one while it exists,
  /// else the Default Currency's default Cash Wallet, else the first.
  Account? _chargedAccount(List<AccountBalance> accounts, String? home) {
    final picked = accounts
        .where((b) => b.account.id == _accountId)
        .firstOrNull;
    if (picked != null) return picked.account;
    return accounts
            .where(
              (b) =>
                  b.account.type == AccountType.cashWallet &&
                  b.account.currency == home &&
                  b.account.isDefault,
            )
            .firstOrNull
            ?.account ??
        accounts.firstOrNull?.account;
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _firstDue,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _firstDue = picked);
  }

  Future<void> _save(String currency, int rateBp) async {
    if (_saving) return;
    final name = _name.text.trim();
    final principal = ref.parseMoney(_principal.text, currency);
    final accountId = _accountId;
    if (name.isEmpty || principal == null || accountId == null) return;
    setState(() => _saving = true);
    String? id;
    final saved = await saveOrShowError(
      context,
      () async {
        id = await ref
            .read(installmentsRepositoryProvider)
            .addPlan(
              name: name,
              principal: principal,
              rateBp: rateBp,
              method: _method,
              months: _months,
              firstDue: CalendarDay.of(_firstDue),
              accountId: accountId,
            );
      },
    );
    if (!mounted) return;
    if (!saved) {
      setState(() => _saving = false);
      return;
    }
    Navigator.of(context).pushReplacement(
      MotionPageRoute<void>(
        builder: (_) => InstallmentPlanScreen(planId: id!),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final accounts = ref.watch(balancesProvider).value ?? const [];
    final home = ref.watch(settingsProvider).value?.defaultCurrency;
    final account = _chargedAccount(accounts, home);
    _accountId ??= account?.id;
    final currency = account?.currency ?? home ?? 'EGP';
    final locale = Localizations.localeOf(context).toLanguageTag();
    final rateText = _rate.text.trim();
    final rateBp = parseRateBp(rateText);
    final rateInvalid = rateText.isNotEmpty && rateBp == null;
    final principal = ref.parseMoney(_principal.text, currency);
    final valid =
        _name.text.trim().isNotEmpty &&
        principal != null &&
        rateBp != null &&
        account != null;
    final chargedAccounts = [
      for (final b in accounts)
        if (b.account.currency == currency) b,
    ];
    final rateField = TextFormField(
        key: const Key('installmentRate'),
        controller: _rate,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        textDirection: TextDirection.ltr,
        textAlign: numberAlign(context),
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          suffixText: '%',
          hintText: ref.digits('0'),
          errorText: null,
        ),
      );
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          key: const Key('closeInstallment'),
          tooltip: context.tr('close'),
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(context.tr('newInstallmentPlan')),
      ),
      body: Column(
        children: [
          Expanded(
            child: BottomFade(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    CaptionedField(
                      caption: context.tr('name'),
                      child: TextFormField(
                        key: const Key('installmentName'),
                        controller: _name,
                        textInputAction: TextInputAction.next,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          hintText: context.tr('newInstallmentNameHint'),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    CaptionedField(
                      caption: context.tr('principal'),
                      child: AmountRestyler(
                        controller: _principal,
                        currency: currency,
                        onRestyled: () => setState(() {}),
                        child: TextFormField(
                          key: const Key('installmentPrincipal'),
                          controller: _principal,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          inputFormatters: [ref.moneyFormatter(currency)],
                          textDirection: TextDirection.ltr,
                          textAlign: numberAlign(context),
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            prefixText: '$currency  ',
                            hintText: ref.digits('0'),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    CaptionedField(
                      caption: context.tr('rateAsQuoted'),
                      errorText: rateInvalid
                          ? context.tr('rateInvalid400')
                          : null,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          SizedBox(width: 110, child: rateField),
                          const SizedBox(width: 10),
                          Expanded(
                            child: SegmentedControl<FinancingMethod>(
                              key: const Key('rateType'),
                              options: [
                                SegmentedOption(
                                  FinancingMethod.flat,
                                  context.tr('rateFlat'),
                                ),
                                SegmentedOption(
                                  FinancingMethod.reducing,
                                  context.tr('rateReducing'),
                                ),
                              ],
                              selected: _method,
                              onChanged: (t) =>
                                  setState(() => _method = t),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    SectionCaption(context.tr('period')),
                    ChipRow(
                      inset: 20,
                      children: [
                        for (final m in _periods)
                          ChoiceChip(
                            key: Key('period.$m'),
                            label: Text(
                              context.plural('monthsCount', m),
                            ),
                            selected: _months == m,
                            showCheckmark: false,
                            onSelected: (_) => setState(() => _months = m),
                          ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    CaptionedField(
                      caption: context.tr('firstDue'),
                      child: Semantics(
                        button: true,
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            key: const Key('installmentFirstDue'),
                            borderRadius: BorderRadius.circular(12),
                            onTap: _pickDate,
                            child: Container(
                              constraints: const BoxConstraints(minHeight: 52),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              alignment: AlignmentDirectional.centerStart,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: scheme.outline),
                              ),
                              child: Text(
                                formatDay(
                                  _firstDue,
                                  locale,
                                  arabicIndicDigits: ref.arabicIndic,
                                ),
                                style: theme.textTheme.bodyLarge,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    SectionCaption(context.tr('chargedTo')),
                    ChipRow(
                      inset: 20,
                      children: [
                        for (final b in chargedAccounts)
                          ChoiceChip(
                            key: Key('chargedTo.${b.account.id}'),
                            avatar: Icon(
                              accountIcon(b.account.type),
                              size: 16,
                            ),
                            label: Text(_chargedLabel(context, b.account)),
                            selected: b.account.id == _accountId,
                            showCheckmark: false,
                            onSelected: (_) => setState(() {
                              _accountId = b.account.id;
                            }),
                          ),
                      ],
                    ),
                    if (chargedAccounts.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          context.tr('installmentNoAccounts'),
                          style: theme.textTheme.bodySmall!.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    const SizedBox(height: 18),
                    if (valid)
                      InstallmentPreviewCard(
                        principal: principal,
                        rateBp: rateBp,
                        method: _method,
                        months: _months,
                        firstDue: CalendarDay.of(_firstDue),
                      )
                    else
                      const InstallmentPreviewPlaceholder(),
                    const SizedBox(height: kBottomFade + 16),
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: PillButton(
                key: const Key('saveInstallmentPlan'),
                label: context.tr('addInstallmentPlan'),
                onPressed: valid && !_saving
                    ? () => _save(currency, rateBp)
                    : null,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// "Visa ••4521" for a Credit Card with a last 4, else its name.
  String _chargedLabel(BuildContext context, Account account) {
    final name = accountPickerName(context, account);
    final last4 = account.last4;
    if (account.type != AccountType.creditCard || last4 == null) return name;
    return '$name $ltrIsolateStart••${ref.digits(last4)}$ltrIsolateEnd';
  }
}
