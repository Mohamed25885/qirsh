# A plan has a start date, and a charge says the day it was paid

Agreed with the owner on 2026-12-22 (#132). A new plan always started today, and a payment was always made today or, in the Inbox, on its due date. Neither fits a plan that began last month, or an Installment paid early or late.

## Start date

- The form asks for it: today at first, an earlier day if the user picks one, never a later one.
- It is what `request_date` already meant (ADR 0040), and the purchase date of a cross-currency plan (ADR 0039). There is no new column. A plan of the simple policy now keeps it too, so the bank's fee on a foreign purchase is charged on it. Its True Cost doesn't use it: that still counts the Installments one month apart (ADR 0038), whatever first due date was picked.
- It moves the commission's date, the suggested first due date (a month later, until the user picks one) and the day of the exchange rate. The rate's **recorded** date stays today.
- A plan saved without one has no start, and its payments can be of any past day.
- Installments already due when an older plan is added wait in the Inbox, as for any plan. There is no "already paid" switch on the form.

## Paid on

- Paying a commission starts at the plan's start date, because that is when it is charged. Paying an Installment or another fee starts at today.
- Confirming one in the Inbox starts at the day it was due. On a Credit Card that is the day it was charged to the card, not the later day the card itself is due: that is when the money left the Account. That suits automatic payments, and an older plan's Installments confirmed one after the other.
- It is never a day to come, nor one before the plan's start. The date pickers hold both, on the edit screen too; storage refuses the second.
- The Entry's Paid Date, the payment and the Day's Rate are all that day's. A waiting charge that already had its due date's rate takes a new one when it is confirmed for another day.

## Rejected

- **Changing the due date instead.** An Installment paid late was still due on its day, and the schedule has to keep saying so.
