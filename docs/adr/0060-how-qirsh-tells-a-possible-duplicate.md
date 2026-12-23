# How Qirsh tells a Possible Duplicate

**Status:** accepted (2026-12-23), for v2 (#80). It fills in what ADR 0033 left open: how close is "close in time", and what the user's answer does.

## One message seen twice

The same sender with the same text, or one text a cut-off copy of the other (at least 20 characters, ending in "…"), within 2 minutes, is one message. The longer copy is the one that is read. Nothing is shown. A start with no "…" isn't enough: "at Noon" and "at Noon Cairo" are two purchases, so those are only flagged.

It is checked among the messages that are read together, and against the SMS of the 2 minutes before. A read notification is deleted, so a later copy of it can't be compared with its text; the check below still flags it.

## A Possible Duplicate

A Pending Entry is flagged when another Entry moved the same money on the same Account, in the same direction, at about the same time:

- **Another Pending Entry:** within 10 minutes. The later one is flagged, never both, so that "Drop" can't lose the payment.
- **A Confirmed Entry:** on the same day, whatever the hour, because a typed Entry has the time it was typed. Around midnight, within 2 hours.
- When a time isn't known or is in another time zone, on the same day.

It is worked out when the Inbox is shown, and not saved. It holds for every Pending Entry, so a Recurring Rule's payment that the bank also texted is flagged too. Paybacks are left out: a friend can owe the same amount twice.

## The answer

- **Drop** discards the Pending Entry, as Discard does: Recently deleted can bring it back.
- **Keep both** takes the flag off for good, and the card gets its Confirm back. The Entry's id is kept on the phone while it is Pending. It isn't synced, so another phone may ask again.
- Qirsh never drops or merges one by itself.
