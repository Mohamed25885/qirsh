# Reports: what each one counts, and by which date

The Reports tab has four reports (#16). ADR 0001 says every report must say which date it groups by. Two of them can be switched between Paid Date and Coverage; the other two can't.

## By Paid Date or by Coverage

One switch at the top, for the month by Category and for money in and out. It starts on Paid Date, which is what Home, budgets and bank statements go by.

- **By Paid Date**: an Expense counts in full in the month it was paid.
- **By Coverage**: an Expense is spread over the days it is for (ADR 0020), and each month gets its own days' share. An Expense without a Coverage counts on its Paid Date. The user can go to months ahead that are already paid for.
- **A Refund** counts in the month the money came back, by Paid Date. By Coverage, a linked one is taken from the days its Expense was for. Either way it lowers its Expense's Category.
- Money in counts on its Paid Date in both.

The captions name the grouping: "December by Category · Paid Date".

## The month by Category

Confirmed Expenses and Installments, less Refunds: the same total as Home's "Spent this month". Pending Entries count toward nothing (ADR 0022).

- An Installment has no Category (ADR 0038), so all Installments together are a row of their own. Without it the rows wouldn't add up to the total.
- A Category with more refunded than spent is a row that says so, and has no slice in the ring.
- Limits are shown for the current month by Paid Date only. A Limit has no history and is compared by Paid Date (ADR 0037), so next to any other figure it would mislead. Elsewhere the bars compare with the largest Category.

**Budgets counted no Installments**, though ADR 0038 says they are spending in budgets too. That is fixed here: the Monthly Budget and Home now agree with Reports.

## Money in and out

Six months up to the one shown. Money in is Income only. Money from External is written under the bars, with its months, and is never in them.

## Balance over time

One Account at a time, in its own currency: the balance at the end of each of the same six months, from today's balance less what changed since. The current month and later ones show the balance the Accounts tab shows. An Account has no opening date, so its Opening Balance counts from the start. Always by Paid Date: money leaves an Account when it is paid.

## Owed on Credit Cards

What each card owes today, with its next Due Day, and each Installment Plan charged to a card, which is owed on top of the card's balance (ADR 0038). It isn't about a period, so it has no grouping and doesn't follow the month.

## Currency

The first two are in the Default Currency, converted as Home does (ADR 0017): the Entry's own Day's Rate, then today's if that led to another currency, which is said. An Entry with no usable rate is left out, and how many is said.

## Charts

`fl_chart` draws them. It knows nothing of right-to-left, so in Arabic the screen hands it the months, bars and slices in reverse. Each chart has a text of its figures for screen readers.
