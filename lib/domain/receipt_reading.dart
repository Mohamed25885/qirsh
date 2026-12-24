import 'dart:typed_data';

import 'calendar_day.dart';
import 'language_model.dart';
import 'local_time.dart';
import 'money.dart';
import 'quick_entry_parser.dart';

/// Where a saved read stands (ADR 0061). Being read right now is not saved: an
/// app that closes half-way leaves the job [waiting], and it starts again.
enum ReadingState {
  waiting,

  /// Something is missing that an Entry can't do without: the user fills it in.
  partial,
  nothing,

  /// Its Pending Expense is in the Inbox. The job only keeps the photo now.
  done,
}

/// What is happening to the job being read, as the user is told.
enum ReadingStep { findingText, readingTotal, askingModel }

/// What a receipt says, as far as it was read. Nothing here is made up: what
/// wasn't read is null.
final class ReceiptDraft {
  const ReceiptDraft({
    this.title,
    this.description,
    this.amount,
    this.day,
    this.time,
    this._currency,
    this.other,
  });

  final String? title;

  /// The line items (ADR 0027).
  final String? description;
  final Money? amount;
  final String? _currency;

  /// Known without an amount too, so the form can start in it.
  String? get currency => amount?.currency ?? _currency;
  final CalendarDay? day;
  final LocalTime? time;

  /// Where the on-device model read something else (ADR 0063). Only what
  /// differs, or what the rules left empty; the user picks.
  final ReceiptDraft? other;

  bool get isEmpty =>
      title == null && description == null && amount == null && day == null;

  ReceiptDraft withoutDay() => ReceiptDraft(
    title: title,
    description: description,
    amount: amount,
    currency: currency,
    other: other,
  );

  /// This, with what [model] says that isn't here already.
  ReceiptDraft beside(ReceiptDraft model) {
    String? same(String? s) => s?.trim().toLowerCase();
    final other = ReceiptDraft(
      amount: model.amount == amount ? null : model.amount,
      day: model.day == day ? null : model.day,
      title: same(model.title) == same(title) ? null : model.title,
    );
    return ReceiptDraft(
      title: title,
      description: description,
      amount: amount,
      currency: currency,
      day: day,
      time: time,
      other: other.isEmpty ? null : other,
    );
  }
}

/// Reads a photo of a receipt. The queue and the screens know only this, so
/// what is behind it (an OCR engine, rules, a model) can be swapped.
abstract interface class ReceiptReader {
  /// Null when nothing could be read. It says each step as it starts it.
  /// [model] is asked too, when there is one (ADR 0063).
  Future<ReceiptDraft?> read(
    Uint8List photo,
    QuickEntryContext known, {
    required void Function(ReadingStep step) onStep,
    LanguageModel? model,
  });
}
