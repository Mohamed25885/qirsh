# What a finished Bill Split saves

ADR 0034 decides that only the user's share is spending, and that the others' money comes back as Paybacks. This records how it is stored (#84), on 2026-12-22.

## The Entries

Everything is saved together or not at all, all with the bill's place as Title ("Shared bill" when it has none) and one shared `bill_id`:

- the user's share: an **Expense** from the Account they paid with, in the Food Category (Other when Food was deleted), which they can change afterwards as on any Entry. One started from Add Expense keeps that form's Category, Description, Tags and Trip; Coverage, One-off, Local Time, Debit Card and the foreign transaction fee are not carried over, and can be added to the Entry;
- when the user paid, for each other Person one Confirmed **Transfer to External** from that Account, and one **Payback**: a Pending Transfer from External into the Account picked for them. Both carry the Person (`person_id`).

So there is one Entry for each Person, not one Transfer with parts: an Entry has one Person, and each can be edited alone. Both columns are plain ids, not foreign keys (schema 35), and travel in a Backup and a Merge with their Entry. A Person who was deleted still gives their name to their Entries.

## A deposit

It was logged when it was paid, so it is not logged again:

- **The user paid it:** it is taken off their share. When it was more than their share, the difference is a **Refund** into the Account, which undoes the part of the deposit that wasn't their spending. If the deposit was never logged as an Expense, that Refund makes spending too low by as much; the screen says a Refund will be saved.
- **Someone else paid it:** it is taken off their Payback. When it was more than their share, the user gives them the difference, and it leaves the same Account, so the Account is charged what was left to pay the restaurant plus that. The screen says so.

## Paybacks

- **Confirming** one gives it the day it is confirmed as Paid Date: that is when the money came. It keeps the rate of its bill.
- Its day can't be edited before that.
- Its Account can still be changed, before and after, to another in the same currency: friends don't always pay the way they said.
- **"Not yet"** changes nothing. One that will never come is deleted from its own screen. The share the user paid for them then stays a Transfer to External: Qirsh doesn't turn it into the user's spending.
- They count in the Inbox's number and its Reminder like any Pending Entry.
- A Payback can't go into a Credit Card.

## Another currency

The Expense and the Transfers are converted into the paying Account's currency, and each Payback into its own Account's, as a foreign Expense is (ADR 0025). Each part is converted and rounded by itself, so together they can be a few cents off the whole bill converted at once. A bank's foreign transaction fee isn't asked for here; it can be added as an Expense in Fees.

## People view

It adds up the Pending Paybacks by Person, each in the Default Currency when a rate is known, else in its own currency on a line of its own. Nothing is netted. A Person with no Pending Payback is "Settled". Someone the user never paid for isn't listed.
