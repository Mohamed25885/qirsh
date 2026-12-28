# Qirsh asks which number on a receipt is which

**Status:** accepted (2026-12-28), for v2. The user approved the design. Builds on ADRs 0034 (Bill Split) and 0062 (reading receipts with rules).

A receipt prints a quantity, the price of one and a total around a dish's name, in an order that differs by shop and turns round in Arabic. Usually quantity × price of one = total tells them apart. When it doesn't, the rules took the last number as the price, which was a guess the user couldn't see.

## Decision

- **A line is settled or unclear.** It is unclear when it has three or more numbers and no two of the others make the last one, or two numbers of which the last is the smaller one and can't be the price. A size ("330 ml") or a long item code isn't counted as a number.
- **A receipt that adds up is settled.** When its dishes come to exactly the printed total, alone or with the usual tax and service, the way its lines were read is right, and nothing is asked.
- **Qirsh asks once, about one line.** Which number is the total, then which is the quantity; what is left is the price of one. With two numbers, only whether the other one is the quantity or the price of one. It is asked at the dishes of a Bill Split that started from a receipt, and nowhere else.
- **The answer holds for the lines printed the same way**: as many numbers, in the same places before and after the name. Settled lines never change. Lines printed another way are asked about next.
- **A line the answer doesn't fit is marked, never guessed.** The quantity must be whole, from 1 to 99, the price of one can't be more than the total (with four or more numbers, at least one of the others must fit as that price), and the total can't be more than the receipt's.
- **The user sees what it makes of the lines before it is used,** and can change it. Skipping, or going on to the next step, marks the unclear dishes in amber, and each can be edited.
- **The split still comes to the printed total.** What sits on top (tax and service, Rounding, a discount, "Everything else") is worked out again after an answer. Only the "Everything else" that Qirsh made is replaced, never a dish the user typed. This is safe because it is only asked before the Extras.
- It needs no model.

## Consequences

- The unfinished split keeps the text of each unclear line, on this phone and in a Backup, until it is answered or skipped. The Description already holds the same text.
- An answer is used for this receipt only. Remembering it for the shop is #161.

## Alternatives not taken

- **Ask about every unclear line.** A long receipt would be a long questionnaire, and its lines are printed the same way.
- **Let the on-device model decide.** It is a slow beta that most phones won't have, and it can make things up (ADR 0063).
