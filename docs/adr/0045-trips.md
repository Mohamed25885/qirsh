# Trips: what joins one, and what it cost

Trips are records of their own: a name, a first and a last day, a Trip Budget in any currency, and the currencies used along the way. An Entry keeps the id of the one Trip it is on, and an Expense keeps whether it is a One-off there (#12).

## One at a time

Two Trips never share a day. Saving one that does is refused, for past and coming Trips alike, so each day belongs to one Trip at most and nobody has to pick between two.

A Merge can still bring in an overlap: each phone made a Trip while apart. Both are kept, and the one that starts first counts as the active one until the user changes a date. Dropping a Trip or its dates by ourselves would lose what somebody typed.

## What joins a Trip

- Everything the user adds by hand on a Trip's days joins it: every type of Entry, quick entries, copies, imports, and the foreign fee of a spend. Only a linked Refund doesn't look at its own date (below).
- What a Recurring Rule or an Installment Plan makes never does, a payment's fees included. Those are home life.
- Any Entry can be moved onto a Trip or off it. After that, only the user moves it: changing its Paid Date leaves its Trip alone.
- Making a Trip doesn't touch Entries that already exist. The form offers earlier Expenses to tick as Pre-trip Expenses, up to a year back.
- A Refund linked to an Expense joins the Expense's Trip, or none, whatever its own date, and moves when the Expense is moved. A refund of a hotel after the Trip still lowers the Trip's total, and one of an old purchase at home never does.
- Deleting a Trip keeps its Entries, on no Trip. They keep the deleted Trip's id, which counts as none, so if a Merge brings the Trip back, it comes back with its Entries. No repair is needed after a Merge.

## Which part

An Expense paid before the Trip starts is a **Pre-trip Expense**, whatever else it is marked. This is worked out from the dates, not saved, so moving the start moves it. After that, one marked **One-off** is a One-off, and the rest is day-to-day spending. A Refund linked to an Expense goes where the Expense went.

## The total

Confirmed Expenses count, minus Refunds. Transfers, Exchanges, Income and Pending Entries don't.

A Trip's total shows in the Trip Budget's currency and in the Default Currency. Each Entry is worth, in either one:

1. what was paid, if it was paid in that currency;
2. what the Account was charged, if that is in it;
3. its own Day's Rate, if that leads to it;
4. else the rate of its **Paid Date**.

So a past Trip's total doesn't move with today's rate, and we store no second rate on every Entry. When only another day's rate is to hand, we say an older rate was used. When there is none, the Entry is left out and we say how many were.
