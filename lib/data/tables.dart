import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../domain/account.dart';
import '../domain/budget.dart';
import '../domain/coverage.dart';
import '../domain/entry.dart';
import '../domain/goal.dart';
import '../domain/installment.dart';
import '../domain/installment_fee.dart';
import '../domain/message_reader.dart';
import '../domain/obligation.dart';
import '../domain/receipt_reading.dart';
import '../domain/rate.dart';
import '../domain/recurrence.dart';

/// The stored text of [EntryStatus.confirmed], quoted for raw SQL: every query
/// that adds money up filters on `status = $confirmedStatusSql` (ADR 0022).
final confirmedStatusSql = "'${EntryStatus.confirmed.name}'";

/// Columns every synced record carries (ADR 0003): a UUID, the HLC stamp of
/// its last change, and a delete marker instead of removing the row.
mixin SyncRecord on Table {
  TextColumn get id => text()();
  TextColumn get hlc => text()();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

/// The same UUID on every device for a record each device creates on its own,
/// so Merge sees one record, not two (ADR 0009).
String stableId(String name) =>
    const Uuid().v5('2d7e8c34-c7f5-4e4c-af60-909a81bf70cd', name);

/// The single settings record, with id `stableId('settings')`. Only money
/// settings live here, because they sync; device preferences such as the
/// language stay on the phone (ADR 0011).
class AppSettings extends Table with SyncRecord {
  TextColumn get defaultCurrency => text()();

  /// The optional second currency shown next to totals at the latest rate.
  TextColumn get displayCurrency => text().nullable()();

  /// Whether to suggest the currency of the country the phone's network is
  /// in (ADR 0012). A Money setting, so it syncs (ADR 0011); #21 uses it.
  BoolColumn get locationBasedCurrency =>
      boolean().withDefault(const Constant(false))();
}

class Accounts extends Table with SyncRecord {
  TextColumn get type => textEnum<AccountType>()();
  TextColumn get currency => text()();

  /// What the user called it. Null for a Cash Wallet, whose name comes from
  /// the translations.
  TextColumn get name => text().nullable()();

  /// What the Account held when the user started tracking it, in the
  /// currency's smallest unit. It counts toward the balance, but is not an
  /// Entry (ADR 0015).
  IntColumn get openingBalance => integer().withDefault(const Constant(0))();

  /// Credit Card only: the limit, in the currency's smallest unit.
  IntColumn get creditLimit => integer().nullable()();

  /// Credit Card only: Statement Day and Due Day, 1 to 31.
  IntColumn get statementDay => integer().nullable()();
  IntColumn get dueDay => integer().nullable()();

  /// Credit Card only, optional: the last 4 digits of its number, shown on
  /// the card preview (ADR 0015).
  TextColumn get last4 => text().nullable()();

  /// True for the one default Cash Wallet of its currency (ADR 0036). `cash`
  /// quick entry, auto-create and the Default Currency change use it. Always
  /// false for a Bank Account or a Credit Card.
  BoolColumn get isDefault => boolean().withDefault(const Constant(false))();
}

/// The optional Monthly Budget for one calendar month (`yyyy-mm`), in the
/// Default Currency when it was set (ADR 0037).
class MonthlyBudgets extends Table with SyncRecord {
  TextColumn get month => text()();
  IntColumn get amount => integer()();
  TextColumn get currency => text()();
}

/// Trips (ADR 0045). Both days are part of the Trip, [amount] is the Trip
/// Budget, [dailyAmount] the Daily Budget the user typed, both in [currency],
/// and [currencies] are codes joined with commas. The last day and either
/// budget may be missing (ADR 0049).
@DataClassName('TripRow')
class Trips extends Table with SyncRecord {
  TextColumn get name => text()();
  TextColumn get startDate => text()();
  TextColumn get endDate => text().nullable()();
  IntColumn get amount => integer().nullable()();
  IntColumn get dailyAmount => integer().nullable()();
  TextColumn get currency => text()();
  TextColumn get currencies => text()();

  /// The day the user ended it, null until then (ADR 0047).
  TextColumn get endedOn => text().nullable()();
}

/// Goals to save toward (ADR 0026, 0051): by [targetDate], or the same amount
/// [every] week or month since [startedOn]. [closedOn] is set when it was
/// stopped or used, together with the delete of its Goal Account. The name, the
/// currency the money is kept in and whether the Goal was deleted are its Goal
/// Account's: this row only says what the plan is. [target] and [affordable] are in
/// [currency].
@DataClassName('GoalRow')
class Goals extends Table with SyncRecord {
  TextColumn get accountId => text().references(Accounts, #id)();

  /// The Account the Goal Account sits under.
  TextColumn get parentId => text().nullable().references(Accounts, #id)();
  IntColumn get target => integer()();
  IntColumn get affordable => integer().nullable()();
  TextColumn get currency => text()();
  TextColumn get targetDate => text().nullable()();
  TextColumn get every => textEnum<GoalEvery>().nullable()();
  TextColumn get startedOn => text().nullable()();
  TextColumn get closedOn => text().nullable()();

  /// Whether it was Reached when it was closed, and the Entry that took its
  /// money.
  BoolColumn get reached => boolean().withDefault(const Constant(false))();
  TextColumn get usedByEntryId => text().nullable()();

  /// For a Trip: with no [tripId] it isn't created yet. [askedTripId] is the
  /// Trip whose start has asked to use the Goal.
  BoolColumn get forTrip => boolean().withDefault(const Constant(false))();
  TextColumn get tripId => text().nullable()();
  TextColumn get askedTripId => text().nullable()();

  /// Whether the Goal may send notifications.
  BoolColumn get notes => boolean().withDefault(const Constant(true))();
}

/// An optional monthly Category Limit or Tag Limit (ADR 0037): one per
/// target, with its amount in the Default Currency when it was set.
class Limits extends Table with SyncRecord {
  TextColumn get kind => textEnum<LimitKind>()();
  TextColumn get targetId => text()();
  IntColumn get amount => integer()();
  TextColumn get currency => text()();
}

/// A Debit Card: a name and the last 4 digits of its number, attached to one
/// Bank Account. Not an Account, so it has no balance and no Legs.
class DebitCards extends Table with SyncRecord {
  TextColumn get bankAccountId => text().references(Accounts, #id)();
  TextColumn get name => text()();
  TextColumn get last4 => text()();
}

/// Built-in Categories, seeded on first launch in this order. Each key is
/// part of its Category's fixed id (`stableId('category/<key>')`), so keys
/// never change. `lodging` is the Category whose Coverage will default to
/// Nights.
const builtInCategories = [
  'food',
  'groceries',
  'transport',
  'lodging',
  'shopping',
  'bills_utilities',
  'health',
  'entertainment',
  'travel_activities',
  'fees',
  'gifts',
  'other',
];

/// The 12 soft colours a Category or Tag can have, as ARGB values, in the
/// order of the colour picker: ambers, greens, teals, blues, greys. No red or
/// pink (docs/design/theme.md).
const swatchColourValues = [
  0xFFE0A23B,
  0xFFFFB74D,
  0xFF3FA66B,
  0xFF9CCC65,
  0xFF1C9C8C,
  0xFF00897B,
  0xFF4DB6AC,
  0xFF26C6DA,
  0xFF2F80ED,
  0xFF5B8DEF,
  0xFF78909C,
  0xFF90A4AE,
];

/// The 24 icons a Category can have, by the key that is stored; the screens
/// map each to a drawing. Tags have no icon.
const categoryIconKeys = [
  'cup',
  'cart',
  'bus',
  'bed',
  'bag',
  'receipt',
  'heart',
  'film',
  'percent',
  'flag',
  'gift',
  'book',
  'phone',
  'fuel',
  'dumbbell',
  'school',
  'music',
  'wifi',
  'home',
  'plane',
  'card',
  'cash',
  'tag',
  'dots',
];

/// The English names the v11 migration gives to Entries that had none: a
/// built-in Category's name (as in en.json) or, failing that, the type's.
const legacyCategoryTitles = {
  'food': 'Food',
  'groceries': 'Groceries',
  'transport': 'Transport',
  'lodging': 'Lodging',
  'shopping': 'Shopping',
  'bills_utilities': 'Bills & utilities',
  'health': 'Health',
  'entertainment': 'Entertainment',
  'travel_activities': 'Travel activities',
  'fees': 'Fees',
  'gifts': 'Gifts',
  'other': 'Other',
};
const legacyTypeTitles = {
  EntryType.expense: 'Expense',
  EntryType.income: 'Income',
  EntryType.refund: 'Refund',
  EntryType.transfer: 'Transfer',
  EntryType.cardPayment: 'Card Payment',
  EntryType.exchange: 'Exchange',
  EntryType.installment: 'Installment',
};

class Categories extends Table with SyncRecord {
  /// The key of a built-in Category, from [builtInCategories]; its name comes
  /// from the translations.
  TextColumn get builtIn => text().nullable()();

  /// What the user called it (ADR 0018): the name of a Category they added,
  /// or the new name of a built-in one. Null for a built-in one that still
  /// shows its translated name.
  TextColumn get name => text().nullable()();

  /// One of `swatchColourValues` as an ARGB value; null shows the default look
  /// of a built-in Category, or the one colour of a Category the user added.
  /// Synced with the record's stamp.
  IntColumn get colour => integer().nullable()();

  /// A key of `categoryIcons`; null shows the default icon. Synced.
  TextColumn get icon => text().nullable()();

  /// The place in the user's order (the Add Expense grid). Synced.
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
}

/// What the user taught quick entry: a keyword and the Category they chose
/// for it. Its id comes from the keyword, so the same word taught on two
/// phones is one record (ADR 0021).
class CategoryRules extends Table with SyncRecord {
  /// The normalised keyword the parser reports.
  TextColumn get keyword => text()();
  TextColumn get categoryId => text().references(Categories, #id)();
}

/// How a shop prints its receipt lines, as the user showed it (ADR 0066). Its
/// id comes from the shop's name and [shape], so two phones share one record.
class ReceiptLayouts extends Table with SyncRecord {
  TextColumn get shop => text()();

  /// Where a line's numbers stand around the name: `ReceiptLine.shape`.
  TextColumn get shape => text()();

  /// Which of the numbers is the total, and which the quantity.
  IntColumn get total => integer()();
  IntColumn get quantity => integer().nullable()();

  /// How many answers in a row were the same.
  IntColumn get matches => integer()();
}

/// What a bank's way of writing means, as the user showed it (ADR 0066). Its
/// id is made from the sender and the wording: neither can be read back from
/// it, and nothing else of a message is here.
class BankWordings extends Table with SyncRecord {
  /// Null for no transaction at all.
  TextColumn get kind => textEnum<MessageKind>().nullable()();

  /// An Account it was about, to name it by in the list.
  TextColumn get accountId => text().nullable()();
  IntColumn get matches => integer()();
}

/// The Pending Entries that a learned wording made, until the user has dealt
/// with them. Not a record: it only tells whether the wording was right.
class WordingEntries extends Table {
  TextColumn get entryId => text()();
  TextColumn get wordingId => text()();

  /// What it was made as: its type, and the Accounts it moved money of.
  TextColumn get madeAs => text()();

  @override
  Set<Column> get primaryKey => {entryId};
}

/// Someone the user splits bills with (ADR 0034): only a name, never a contact.
/// Splitting a bill with them stamps the row again, so the newest stamp is who
/// was split with last.
@DataClassName('PersonRow')
class People extends Table with SyncRecord {
  TextColumn get name => text()();
}

/// The Bill Split the user hasn't finished, as `BillSplit` writes it in JSON
/// (ADR 0055). One at most. Not a record: a Merge never passes it on.
class BillDrafts extends Table {
  IntColumn get id => integer().withDefault(const Constant(0))();
  TextColumn get draft => text()();

  @override
  Set<Column> get primaryKey => {id};
}

/// A Bank Message that may be about money but needs the user (ADR 0052): only
/// what was read for certain, never any of its text. Or a line the user typed
/// outside Qirsh that needs finishing, with its words as the
/// [suggestedTitle] (ADR 0067). Not a record: a Merge never passes it on
/// (ADR 0058).
class ReviewItems extends Table {
  TextColumn get id => text()();
  TextColumn get reason => textEnum<ReviewReason>()();
  TextColumn get kind => textEnum<MessageKind>().nullable()();

  /// What it says was paid, in the currency's smallest unit. Both or neither.
  IntColumn get amount => integer().nullable()();
  TextColumn get currency => text().nullable()();
  TextColumn get accountId => text().nullable()();

  /// The day it is about, and when the message came if that is the same day.
  TextColumn get day => text()();
  TextColumn get localTime => text().nullable()();
  TextColumn get timeZone => text().nullable()();

  /// Its text, only while it waits for the on-device model (ADR 0063). Never in
  /// a Backup.
  TextColumn get message => text().nullable()();

  /// How often the model was asked: one that keeps closing the app is given up.
  IntColumn get tries => integer().withDefault(const Constant(0))();

  /// What the model made of it, for the user to judge.
  TextColumn get suggestedKind => textEnum<MessageKind>().nullable()();
  IntColumn get suggestedAmount => integer().nullable()();
  TextColumn get suggestedCurrency => text().nullable()();
  TextColumn get suggestedTitle => text().nullable()();

  /// The id of its [BankWordings], which holds nothing of its text (ADR 0066).
  TextColumn get wording => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// A receipt handed over to be read (ADR 0061). Its [id] is the id its Entry
/// will have. Not a record: a Backup and a Merge leave it out.
@DataClassName('ReadingJobRow')
class ReadingJobs extends Table {
  TextColumn get id => text()();

  /// When it was handed over, in milliseconds since the epoch.
  IntColumn get createdAt => integer()();
  TextColumn get state => textEnum<ReadingState>()();

  /// How often reading it was started: one that keeps closing the app is
  /// given up.
  IntColumn get tries => integer().withDefault(const Constant(0))();
  BlobColumn get photo => blob()();

  /// What was read, while the user still has to fill in the rest.
  TextColumn get title => text().nullable()();
  TextColumn get description => text().nullable()();
  IntColumn get amount => integer().nullable()();
  TextColumn get currency => text().nullable()();
  TextColumn get day => text().nullable()();
  TextColumn get localTime => text().nullable()();
  TextColumn get timeZone => text().nullable()();

  /// Where the on-device model read something else (ADR 0063).
  TextColumn get otherTitle => text().nullable()();
  IntColumn get otherAmount => integer().nullable()();
  TextColumn get otherCurrency => text().nullable()();
  TextColumn get otherDay => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// A free label an Entry can carry, such as `work`. A new Tag has a random
/// UUID; older ones keep their `tag/<name>` ids (ADR 0018). A Tag has no icon.
class Tags extends Table with SyncRecord {
  TextColumn get name => text()();

  /// One of `swatchColourValues` as an ARGB value; null shows the default blue.
  /// Synced.
  IntColumn get colour => integer().nullable()();

  /// The place in the user's order. Synced.
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
}

/// Which Tags an Entry has. Part of the Entry's record, like its Legs: no
/// stamp or delete marker of its own (ADR 0018).
class EntryTags extends Table {
  TextColumn get entryId => text().references(Entries, #id)();
  TextColumn get tagId => text().references(Tags, #id)();

  @override
  Set<Column> get primaryKey => {entryId, tagId};
}

class Entries extends Table with SyncRecord {
  TextColumn get type => textEnum<EntryType>()();

  /// What the Entry is called: required, never empty once saved (ADR 0027).
  /// The default is only for the migration, which fills it in.
  TextColumn get title => text().withDefault(const Constant(''))();

  /// A longer, optional note; null for none (ADR 0027).
  TextColumn get description => text().nullable()();

  /// Confirmed Entries count; Pending ones wait in the Inbox (ADR 0022).
  TextColumn get status => textEnum<EntryStatus>().withDefault(
    Constant(EntryStatus.confirmed.name),
  )();
  TextColumn get categoryId => text().nullable().references(Categories, #id)();

  /// A Refund's linked Expense, if it has one (ADR 0016).
  TextColumn get refundOfEntryId =>
      text().nullable().references(Entries, #id)();

  /// A [CalendarDay] as `yyyy-mm-dd`: the day money left or entered the
  /// Account.
  TextColumn get paidDate => text()();

  /// An Expense's Coverage (ADR 0020): its first and last date as
  /// `yyyy-mm-dd`, and how they are counted. All three are null, or all set.
  TextColumn get coverageStart => text().nullable()();
  TextColumn get coverageEnd => text().nullable()();
  TextColumn get coverageUnit => textEnum<CoverageUnit>().nullable()();

  /// The Day's Rate (ADR 0004, ADR 0017): an exact decimal that converts this
  /// Entry's currency into [dayRateTo], the Default Currency when it was
  /// saved. Null for an Entry in the Default Currency. Never recomputed, so a
  /// converted value doesn't change later.
  TextColumn get dayRate => text().nullable()();
  TextColumn get dayRateTo => text().nullable()();
  TextColumn get dayRateKind => textEnum<RateKind>().nullable()();

  /// What was really paid, when that is in another currency than the Account
  /// (ADR 0025): the amount in its smallest unit, above zero, its currency,
  /// and the exact rate that turned it into the Leg. All four are null, or
  /// all set.
  IntColumn get originalAmount => integer().nullable()();
  TextColumn get originalCurrency => text().nullable()();
  TextColumn get originalRate => text().nullable()();
  TextColumn get originalRateKind => textEnum<RateKind>().nullable()();

  /// The time of day it happened as `hh:mm`, and the IANA time zone it
  /// happened in (ADR 0012). Both or neither; [paidDate] is the day there.
  TextColumn get localTime => text().nullable()();
  TextColumn get timeZone => text().nullable()();

  /// The Trip it is on, and whether it is a One-off there (ADR 0045).
  TextColumn get tripId => text().nullable()();
  BoolColumn get oneOff => boolean().withDefault(const Constant(false))();

  /// The Recurring Rule that made this Entry, if one did (ADR 0023). Never a
  /// foreign key: the Entry outlives its rule.
  TextColumn get recurringRuleId => text().nullable()();

  /// A Pending Entry whose amount is a guess: Confirm asks for the real one
  /// (ADR 0023).
  BoolColumn get estimated => boolean().withDefault(const Constant(false))();

  /// The Debit Card an Expense was paid with, if the user said (GLOSSARY).
  /// A detail only: the money still leaves the Bank Account. Never a foreign
  /// key: a deleted card leaves the Entry readable.
  TextColumn get debitCardId => text().nullable()();

  /// The Installment Plan and Installment (0-based) a Pending payment is for
  /// (ADR 0038). Never a foreign key: the Entry outlives its plan. Null on
  /// every other Entry.
  TextColumn get installmentPlanId => text().nullable()();
  IntColumn get installmentIndex => integer().nullable()();

  /// The Person a Transfer with External is for: their share of a bill the
  /// user paid, or their Payback (ADR 0034). Never a foreign key.
  TextColumn get personId => text().nullable()();

  /// What the Entries of one Bill Split have in common.
  TextColumn get billId => text().nullable()();
}

/// An Installment Plan: a purchase repaid in scheduled Installments, with a
/// principal, a quoted rate, a financing method, a rate basis and a period
/// (ADR 0038). Its schedule is worked out from these terms, never stored.
@DataClassName('InstallmentPlanRow')
class InstallmentPlans extends Table with SyncRecord {
  TextColumn get name => text()();

  /// In the currency's smallest unit.
  IntColumn get principal => integer()();
  TextColumn get currency => text()();

  /// The quoted rate in basis points (hundredths of a percent): 18% is 1800,
  /// 8.45% is 845. 0 to 40000.
  IntColumn get rateBp => integer()();

  /// How the cost is charged. The column keeps the old name so a plan saved
  /// as a flat or reducing rate type stays readable (ADR 0038).
  TextColumn get rateType => textEnum<FinancingMethod>()();

  /// What the quoted rate is quoted against: annual for every plan saved
  /// before rate bases existed (ADR 0038).
  TextColumn get rateBasis =>
      textEnum<RateBasis>().withDefault(Constant(RateBasis.annual.name))();

  /// How many monthly Installments the plan has.
  IntColumn get months => integer()();

  /// The first due date, as `yyyy-mm-dd`. Later ones are months from it.
  TextColumn get firstDue => text()();

  /// The Account the plan is charged to: its currency is the plan's.
  TextColumn get accountId => text().references(Accounts, #id)();

  /// The original purchase amount in [purchaseCurrency]'s smallest unit, and
  /// its currency, when the purchase was made in another currency than the
  /// plan is repaid in (ADR 0039). Both null for a same-currency plan.
  IntColumn get purchaseAmount => integer().nullable()();
  TextColumn get purchaseCurrency => text().nullable()();

  /// The day the purchase was made. Null for a same-currency plan.
  TextColumn get purchaseDate => text().nullable()();

  /// The exchange rate the purchase was converted at, kept as an exact
  /// decimal (ADR 0017) and never re-derived (ADR 0039). Null for a
  /// same-currency plan. All four rate columns are set together, or none.
  TextColumn get exchangeRate => text().nullable()();
  TextColumn get exchangeRateKind => textEnum<RateKind>().nullable()();
  TextColumn get exchangeRateEffectiveDate => text().nullable()();
  TextColumn get exchangeRateRecordedDate => text().nullable()();

  /// The plan's schedule policy (ADR 0040): how it posts and when it falls
  /// due. `simple` for a plan saved before policies existed. The request date
  /// drives the NBE preset; the grace days shift the due date, independent
  /// for the principal and for the commission.
  TextColumn get policyKind => textEnum<SchedulePolicyKind>().withDefault(
    Constant(SchedulePolicyKind.simple.name),
  )();
  TextColumn get requestDate => text().nullable()();
  IntColumn get graceDaysPrincipal =>
      integer().withDefault(const Constant(0))();
  IntColumn get graceDaysCommission =>
      integer().withDefault(const Constant(0))();
}

/// One payment toward an Installment (ADR 0038). A payment from an Account
/// also has a linked Confirmed Transfer Entry that moved the money out of it
/// ([entryId]); a payment from External has none.
@DataClassName('InstallmentPaymentRow')
class InstallmentPayments extends Table with SyncRecord {
  TextColumn get planId => text().references(InstallmentPlans, #id)();

  /// Which Installment of the plan, 0-based.
  IntColumn get installmentIndex => integer()();

  /// In the plan's currency's smallest unit, above zero.
  IntColumn get amount => integer()();
  TextColumn get currency => text()();

  /// The Account the money came from; null for External.
  TextColumn get accountId => text().nullable()();
  TextColumn get paidDate => text()();

  /// The Transfer Entry that moved the money, if it came from an Account.
  TextColumn get entryId => text().nullable()();
}

/// A fee a plan charges beside its principal Installments (ADR 0041): a kind,
/// an amount, a payment timing and — for a recurring fee — its recurrence.
@DataClassName('InstallmentFeeRow')
class InstallmentFees extends Table with SyncRecord {
  TextColumn get planId => text().references(InstallmentPlans, #id)();
  TextColumn get kind => textEnum<FeeKind>()();

  /// The name shown in the Entry Title (`"<plan> · <label>"`).
  TextColumn get label => text()();
  IntColumn get amount => integer()();
  TextColumn get currency => text()();
  TextColumn get timing => textEnum<PaymentTiming>()();

  /// A recurring fee's recurrence; null otherwise. Never a second system:
  /// the same [Recurrence] a Recurring Rule uses (ADR 0023).
  TextColumn get unit => textEnum<RecurrenceUnit>().nullable()();
  IntColumn get every => integer().nullable()();
}

/// One payment toward a fee occurrence (ADR 0041), or toward the plan's own
/// commission ([feeId] null). A payment from an Account also has a linked
/// Confirmed `expense` Entry in the Fees Category ([entryId]); a payment from
/// External has none.
@DataClassName('InstallmentFeePaymentRow')
class InstallmentFeePayments extends Table with SyncRecord {
  TextColumn get planId => text().references(InstallmentPlans, #id)();

  /// The fee this pays; null for the plan's own commission.
  TextColumn get feeId => text().nullable().references(InstallmentFees, #id)();

  /// Which occurrence of the fee, 0-based.
  IntColumn get occurrenceIndex => integer()();

  /// In the plan's currency's smallest unit, above zero.
  IntColumn get amount => integer()();
  TextColumn get currency => text()();

  /// The Account the money came from; null for External.
  TextColumn get accountId => text().nullable()();
  TextColumn get paidDate => text()();

  /// The Confirmed expense Entry that moved the money, if it came from an
  /// Account.
  TextColumn get entryId => text().nullable()();
}

/// A schedule that makes a Pending Expense or Income on each occurrence
/// (ADR 0023). Salary is one with `kind` income. Rules have no end date and
/// are removed by deleting them.
@DataClassName('RuleRow')
class RecurringRules extends Table with SyncRecord {
  /// [EntryType.expense] or [EntryType.income].
  TextColumn get kind => textEnum<EntryType>()();
  TextColumn get name => text()();
  TextColumn get accountId => text().references(Accounts, #id)();

  /// Always above zero, in the currency's smallest unit; an estimate when
  /// [estimated].
  IntColumn get amount => integer()();
  TextColumn get currency => text()();

  /// An Expense's Category; null for Income.
  TextColumn get categoryId => text().nullable().references(Categories, #id)();
  TextColumn get unit => textEnum<RecurrenceUnit>()();
  IntColumn get every => integer().withDefault(const Constant(1))();

  /// The first occurrence, as `yyyy-mm-dd`. Every date is worked out from it.
  TextColumn get startDate => text()();
  BoolColumn get estimated => boolean().withDefault(const Constant(false))();

  /// How many days before an occurrence the reminder fires; null for none.
  IntColumn get remindDaysBefore => integer().nullable()();

  /// The day the rule was last edited, as `yyyy-mm-dd`; null if never. No
  /// occurrence is made for a period before that day's (ADR 0023).
  TextColumn get editedOn => text().nullable()();
}

/// What is left of an Entry after it is purged (ADR 0019): its id, its last
/// HLC stamp and `deleted`, nothing else. Merge can still pass the delete on,
/// so an old copy of the Entry on another phone can't bring it back.
class DeleteMarkers extends Table with SyncRecord {}

/// The newest stamp of each phone ([node]) whose changes this data has, from
/// Merges and restores (ADR 0044). This phone's own is only written into a
/// Backup, since it always has its own changes. Not a record.
@DataClassName('SeenRow')
class MergeSeen extends Table {
  TextColumn get node => text()();
  TextColumn get hlc => text()();

  @override
  Set<Column> get primaryKey => {node};
}

/// The other phone's version of a record in a Conflict, until the user picks
/// (ADR 0007, 0044). This phone's version is the record itself. Not a record:
/// a Merge never passes it on.
@DataClassName('ConflictRow')
class MergeConflicts extends Table {
  /// The id of the record.
  TextColumn get id => text()();

  /// The other version's stamp.
  TextColumn get hlc => text()();

  /// The other version, as `MergeRecord` writes it in JSON.
  TextColumn get version => text()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Rates fetched from a rate source, kept on this phone only (ADR 0017). Not a
/// synced record: it is a cache, and each Entry keeps the rate it used.
class CachedRates extends Table {
  TextColumn get base => text()();
  TextColumn get quote => text()();

  /// The calendar day the rate is for, as `yyyy-mm-dd`. The latest rate is
  /// kept under the day it was fetched.
  TextColumn get day => text()();

  /// An exact decimal.
  TextColumn get rate => text()();

  @override
  Set<Column> get primaryKey => {base, quote, day};
}

/// One Account, a signed amount and its currency (ADR 0005). Legs are part of
/// their Entry's record: they share its HLC stamp and delete marker
/// (ADR 0009).
class Legs extends Table {
  TextColumn get id => text()();
  TextColumn get entryId => text().references(Entries, #id)();
  TextColumn get accountId => text().references(Accounts, #id)();

  /// In the currency's smallest unit.
  IntColumn get amount => integer()();
  TextColumn get currency => text()();

  @override
  Set<Column> get primaryKey => {id};
}
