# Rules read bank SMS from the phone's own store when Qirsh opens

**Status:** accepted (2026-12-23), for v2 (#78). It builds ADR 0033 the way ADR 0052 decided: rules read the messages, with no model, and an unclear one becomes a Review Item.

**Amended 2026-12-28:** Qirsh remembers what a bank's way of writing meant, still without keeping any of its text (ADR 0066).

## Reading

- **One reader.** `MessageReader` takes a message's text, what the user has (Accounts, cards, Categories) and the sender, and gives one of three answers: not money, a draft, or unclear. `RuleMessageReader` is the only one now; a model can be put behind the same interface later. Shared, linked and pasted text that is written like a bank's message goes through it too. A typed line still goes to quick entry's parser.
- **The rules take only what is plain.** A draft needs one amount, one kind of movement and one Account, by its card's last 4 digits or, with no digits in the message, by the sender's name. Two amounts, two cards, "pending", "will be", a fee, a deposit, a question, or an unknown card make a Review Item. A Credit Card's last 4 digits now name it in quick entry too.
- **Kinds:** Expense, Income (a salary), Refund, a Transfer in or out (the other side is External), and a cash withdrawal (a Transfer to the default Cash Wallet). Paying a card off is always a Review Item, because the message can't say which Account paid.
- **A declined payment makes nothing** (approved by the user, 2026-12-23). One that says the money was taken anyway is a Review Item.
- **A reversal is not a Refund** (approved by the user, 2026-12-23). The Inbox shows it with the newest Expense or withdrawal of the same amount from the last month, on the same Account when that is known, and asks whether to cancel it. A hold that was released is asked about the same way. Cancelling deletes it, with Undo.
- **Who sent it** matters only for a message with no card and no bank wording, such as "EGP 90 spent at …": it is read from a sender with a name or a short code of 3 to 6 digits (amended 2026-12-24), and taken for a friend's text from a phone number.
- **The Title** is the shop's name when the message says one, and never holds a number of 4 digits or more, so no code or reference is kept.
- **Numbers** are read as banks print them, whatever the Number format: the last mark is the decimal unless exactly three digits follow it.
- A message over the 500-character cap, or with control characters, is not trusted: it becomes an unclassified Review Item if it seems to be about money.

## No waiting copy

ADR 0033 planned to keep a message that arrives while Qirsh is closed, encrypted, until Qirsh opens. **For SMS that isn't needed.** Android already keeps every SMS, so Qirsh reads those that came since the last time, whenever it opens or comes back to the front, and stores only the time it has read up to.

- It needs `READ_SMS` only, not `RECEIVE_SMS`: nothing runs in the background.
- Turning the switch on starts from that moment. Old messages are never read.
- When saving fails, the time isn't moved, so the message is read again next time.
- An SMS the user deletes before opening Qirsh is missed.
- An SMS that arrives while Qirsh is on screen is read the next time Qirsh comes to the front.
- The same text from the same sender within 2 minutes is one message.

A notification isn't kept by Android, so it does wait encrypted (ADR 0059).

## Review Items

**Amended 2026-12-31 by ADR 0067:** a line the user typed outside Qirsh can be one too, and its words are kept.

A table of their own (schema 36), not Entries: an Entry needs an amount and an Account, and these may have neither. Each holds the reason, and the kind, amount, Account, day and time when they were certain; never the text. They travel in a Backup, but a Merge doesn't pass them on: they came to one phone, and are dealt with there. One that is dealt with is deleted for good.

"Add Entry" opens the Add form filled in with what was read, and saving it removes the Review Item.

## Settings

The switch and the Watched Senders are Device preferences (ADR 0011), because the permission is the phone's. When the permission was taken back in Android's settings, the switch turns off, so allowing it again later doesn't read what came in between. The Watched Senders are picked from the senders of the last 30 days.

## Not tested yet

The rules were written and tested on made-up messages. ADR 0052 asks for a new test on real ones from more than one bank. Until then a wrong draft is possible, which is why every one waits for Confirm.
