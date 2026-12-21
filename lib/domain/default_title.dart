import 'entry.dart';

/// Looks up a translation key. The app passes `context.tr`.
typedef Translate = String Function(String key);

const _english = {
  'kind.expense': 'Expense',
  'kind.income': 'Income',
  'kind.refund': 'Refund',
  'kind.transfer': 'Transfer',
  'kind.exchange': 'Exchange',
  'kind.cardPayment': 'Card Payment',
  'kind.fee': 'Fee',
  'kind.installment': 'Installment',
};

/// The Title an Entry gets when none was typed (ADR 0027): its Category's
/// label, else its kind's name. An Exchange, a Card Payment and a [fee] are
/// always named by their kind. [tr] is the language to name them in; without
/// it they are English, as in the database layer.
String defaultTitle({
  required EntryType type,
  String? categoryLabel,
  bool fee = false,
  Translate? tr,
}) {
  final byKind =
      fee || type == EntryType.exchange || type == EntryType.cardPayment;
  final label = categoryLabel?.trim() ?? '';
  if (!byKind && label.isNotEmpty) return label;
  final key = fee ? 'kind.fee' : 'kind.${type.name}';
  return tr == null ? _english[key]! : tr(key);
}
