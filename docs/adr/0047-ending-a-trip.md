# Ending a Trip, and its leftover cash

A Trip is over when its last day has passed, or when the user ends it. Ending it is where the cash left over is dealt with, so the Trip total can say what the journey really cost (#14).

## What is saved

A Trip keeps the day the user ended it, `ended_on`, next to its first and last day. The last day stays as planned, so the Daily Budget, which is the Daily Pool over the planned days, doesn't move when a Trip ends early.

- **From the day it is ended on, nothing new joins it.** Trip Mode closes at once. What was already logged that day stays on the Trip, and the day still counts as travelled.
- Ended early, the days left are free for another Trip.
- Ended by mistake, "Go on with this Trip" on its summary takes it back until its last day, unless another Trip has taken those days. What was done with the cash stays: it is Entries, which the user can delete.
- Moved to start after the day it was ended on, it is a Trip to come again.

## Which cash is asked about

The Cash Wallets with money in them, in the Trip's currencies or in one spent in during it. Never one in the Default Currency: that is home's money, not a leftover. Cards and bank Accounts aren't asked about either. Nor is a wallet that a later Trip has started to use: what is in it is that Trip's cash now.

For each one:

- **Write-off** (picked beforehand): a One-off Expense of everything in the wallet, titled "Write-off", with no Local Time (it is often done back home), in the Other Category (the last one if Other was deleted), at the Day's Rate. It counts in the Trip total and in no day's spending. Like any One-off it comes out of the Daily Pool, so the line the days are compared with is a little lower than it was on the way. With no rate to hand the user types one.
- **Convert**: an Exchange of everything in the wallet into a Cash Wallet or Bank Account in another currency. The user types what they got, so the rate is the real one. It isn't spending. A wallet that is itself being emptied can't be converted into.
- **Keep**: nothing is recorded.

All of it is saved together with the end of the Trip, or none of it. The Entries are dated the day the user does this, not the Trip's last day: that is when the money moved.

## When nobody ends it

A Trip whose last day passes is a Past Trip by itself. If cash is left, Home shows "Vietnam is over · Cash is left" for 30 days, and the Trip's own screen for as long as it takes. Nothing is ever written off without being asked.

## The summary

A Past Trip shows its total, the daily average over the days travelled, what was set aside, a bar a day against the Daily Budget, and the total by Category and by country. Refunds are taken from the Category, day and country of their Expense.

**By country** uses the time zone kept on each Entry (ADR 0012). A day belongs to the country last paid in that day, by Local Time, Refunds aside; a day with nothing known is where the day before was. An Entry without a time zone counts in its day's country. Pre-trip Expenses are left out, so the countries can add up to less than the total. When no Entry says where it was, the section isn't shown.
