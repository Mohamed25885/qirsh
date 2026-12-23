# How Qirsh tells a Possible Duplicate

**Status:** accepted (2026-12-23), for v2 (#80). It fills in what ADR 0033 left open: how close is "close in time", and what the user's answer does.

## One message seen twice

The same sender with the same text, or one text a cut-off copy of the other (at least 20 characters, ending in "…"), within 2 minutes, is one message. The longer copy is the one that is read. Nothing is shown. A start with no "…" isn't enough: "at Noon" and "at Noon Cairo" are two purchases, so those are only flagged.

It is checked among the messages that are read together, and against the SMS of the 2 minutes before. Only a message that is itself read can stand for its copies. A read notification is deleted, so a later copy of it can't be compared with its text; the check below still flags it.

## A Possible Duplicate

A Pending Entry is flagged when another Entry moved the same money on the same Account, in the same direction, at about the same time:

- **Another Pending Entry:** within 10 minutes.
- **A Confirmed Entry:** within 2 hours, because a payment is typed soon after it is made.
- When a time isn't known or is in another time zone, on the same day.

Of Pending Entries alike, the first is never flagged (by day, then time, then id), so dropping every flagged one still leaves the payment.

It is worked out when the Inbox is shown, and not saved. It holds for every Pending Entry, so a Recurring Rule's payment that the bank also texted is flagged too. Left out:

- Paybacks: a friend can owe the same amount twice.
- An Installment's charge, because one that is discarded never comes back (ADR 0050). The bank's message about it is flagged instead.
- Two payments that Qirsh planned itself, such as two Recurring Rules of the same amount.

Not covered: Review Items, and a bill that was split into shares, whose full amount is no single Entry.

## The answer

- **Drop** discards the Pending Entry, as Discard does: Recently deleted can bring it back.
- **Keep both** takes the flag off for good, and the card gets its Confirm back. The pair is remembered, so confirming one of them doesn't flag the other. It is kept on this phone only, and forgotten at a later "Keep both" once neither is in the Inbox, so another phone may ask again.
- Qirsh never drops or merges one by itself.
