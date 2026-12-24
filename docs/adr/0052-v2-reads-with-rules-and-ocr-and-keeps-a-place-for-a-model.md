# v2 reads with rules and OCR, and keeps a place for a model

**Status:** accepted by the user (2026-12-22), for v2. Results: docs/research/0003. Choosing rules for v2 does not mean models will never be used.

| Input | v2 | Model |
|---|---|---|
| Typed notes | Rules | Not used; possible later |
| Bank Messages | Rules | Not used; possible later |
| Receipt photos | OCR, then rules that parse and check | Open |
| The Expense form | As today | Not needed |

## Decision

1. **Typed notes.** Rules on the phone read the note, take out the values and build a draft. No language model is needed. A note that is unclear or not supported is put to the user: never dropped silently, never guessed with confidence. **How it was paid is not what kind of Entry it is.** "دفعت 200 جنيه بالكريديت" is an Expense on the Credit Card. "سددت 200 جنيه للكريديت" pays the card off, so it is a Card Payment. "سددت 200 جنيه من فلوس الكريديت" could be either, so Qirsh asks: "تقصد دفعت 200 جنيه باستخدام الكارت، ولا سددت 200 جنيه من مديونية الكارت؟" (user, 2026-12-22).
2. **Bank Messages.** Rules read the message and build a draft. They must handle direction and type: declined payments, refunds, transfers, withdrawals and the other supported events. Uncertain or exceptional messages are kept and shown for review. **Reading bank messages is not solved:** only one bank's formats have been tested well, so exceptions need handling and the rules need a new test.
3. **Receipt photos.** OCR on the phone reads the text and where it stands. Rules find the possible totals, dates, currencies, shops and items, then check the draft. The first version keeps PP-OCRv5. **The OCR engine is not frozen.** The order of work is: turn sideways photos upright, choose the right values better, then compare PP-OCRv6.
4. **A place for a model.** One reader interface sits between the input and the draft, so a model can be added later without changing the rest. It could help with the type, with Arabic, and with receipts. v2 works fully offline without one. A model gets in only after its own tests of accuracy, confident mistakes, speed, memory and privacy. It may only propose fields. It never saves an Entry and never decides a balance.
5. **For every input.** All of them end in the same draft: the confirm screen for typed notes, a Pending Entry for the rest. Amounts, currencies, types and Accounts are checked by our code and confirmed by the user. Nothing is dropped silently, and missing money details are never made up.

## What happens to a Bank Message

Decided by the user on 2026-12-22.

| The message is | Qirsh |
|---|---|
| A one-time code or an advert | Drops it silently |
| Clearly not about money moving | Drops it silently |
| Clearly a transaction | Makes a Pending Entry |
| Maybe about money, but unclear | Puts a **Review Item** in the Inbox |
| A rejected payment that says money was taken | Puts a **Review Item** in the Inbox and asks |

**Amended 2026-12-24 (approved by the user): a message with an amount is dropped only for a reason the rules can name.** The reasons are a one-time code, an advert, a statement or reminder, a declined payment that took nothing, only a balance or a limit, and a friend's text. Anything else becomes a Review Item, also when its wording is unknown or its amount can't be read. Before this, a message the rules didn't recognise was dropped without a word. A message that looks like an advert or a statement but also shows a payment is asked about, and never becomes a Pending Entry by itself. Measured in the app, on the 236 messages of docs/research/0007 (section 9.5) that were unseen until then: 102 real transactions lost before, 8 after. The price is more Review Items.

**The message's text is never kept, not even a part of it**, also when Qirsh is unsure. A Review Item holds only what was read: the possible type, amount and currency, date and time, the Account if it is certain, and why it needs a look. If nothing could be read, it says "Unclassified possible financial notification" with the time. So nothing important is lost without a word, and Qirsh never becomes an archive of private bank messages.

## Why

On 25 lines from the user, used once, the improved rules got 20 fully right at once, and Qwen3.5-0.8B got 13 at about 12 seconds each. LFM2.5-350M did worse than the v1 rules on an earlier set. On receipts, OCR and rules take 5 to 9 seconds on the test phone; the model takes about 41 to 56.

## What this leaves open

- **ADR 0031 is unchanged for now, at the user's request.** It still says that a model replaces the rules, and that nothing is read without one. Where the two differ, this ADR is the newer decision. The user will decide whether 0031 is amended or superseded. Its reading queue still fits.
- **The short wait.** ADR 0033 lets a message that arrives while Qirsh is closed wait, encrypted, until Qirsh opens. Rules are quick, so reading it on arrival might remove that wait. To check when the ticket is built.
- **Android 11.** ADR 0032 raised the minimum because of the model runtime. Without it, that should be checked again.
