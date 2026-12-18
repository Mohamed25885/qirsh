import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/motion/page_route.dart';
import '../../core/save_or_show_error.dart';
import '../../core/widgets/currency_sheet.dart';
import '../../core/widgets/info_banner.dart';
import '../../data/providers.dart';
import '../../domain/account.dart';
import 'account_display.dart';
import 'account_form_screen.dart';

/// "What are you adding?": three large cards. Bank Account and Credit Card
/// replace this screen with their form (so back returns to the Accounts tab);
/// Cash Wallet asks for a currency and creates that currency's wallet, which
/// has no form of its own.
class AccountTypeScreen extends ConsumerWidget {
  const AccountTypeScreen({super.key});

  Future<void> _wallet(BuildContext context, WidgetRef ref) async {
    final currency = await showCurrencySheet(context);
    if (currency == null || !context.mounted) return;
    final created = await saveOrShowError(
      context,
      () => ref.read(accountsRepositoryProvider).ensureCashWallet(currency),
    );
    if (created && context.mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    void form(AccountType type) => Navigator.of(context).pushReplacement(
      MotionPageRoute<void>(builder: (_) => AccountFormScreen(type: type)),
    );
    return Scaffold(
      appBar: AppBar(leading: const CloseButton()),
      // Three cards and a note: a plain scroll view builds them all.
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              context.tr('accountTypeTitle'),
              style: theme.textTheme.headlineMedium!.copyWith(
                fontWeight: FontWeight.w300,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              context.tr('accountTypeSub'),
              style: theme.textTheme.bodyMedium!.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            _TypeCard(
              type: AccountType.bankAccount,
              title: context.tr('bankAccount'),
              blurb: context.tr('bankBlurb'),
              onTap: () => form(AccountType.bankAccount),
            ),
            const SizedBox(height: 12),
            _TypeCard(
              type: AccountType.creditCard,
              title: context.tr('creditCard'),
              blurb: context.tr('creditBlurb'),
              onTap: () => form(AccountType.creditCard),
            ),
            const SizedBox(height: 12),
            _TypeCard(
              type: AccountType.cashWallet,
              title: context.tr('cashWallet'),
              blurb: context.tr('cashBlurb'),
              onTap: () => _wallet(context, ref),
            ),
            const SizedBox(height: 20),
            InfoBanner(
              icon: Icons.shield_outlined,
              text: context.tr('privacyNote'),
            ),
          ],
        ),
      ),
    );
  }
}

class _TypeCard extends StatelessWidget {
  const _TypeCard({
    required this.type,
    required this.title,
    required this.blurb,
    required this.onTap,
  });

  final AccountType type;
  final String title;
  final String blurb;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tint = switch (type) {
      AccountType.bankAccount => const Color(0xFF2F80ED),
      AccountType.creditCard => const Color(0xFF5B8DEF),
      AccountType.cashWallet => const Color(0xFF3FA66B),
    };
    return Material(
      color: theme.colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: tint.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(accountIcon(type), size: 28, color: tint),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleMedium!.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      blurb,
                      style: theme.textTheme.bodyMedium!.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.chevron_right,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
