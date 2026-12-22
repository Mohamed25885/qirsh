# Goal notifications are planned Reminders

ADR 0026 asks for a reminder at the start of each week or month, and for a calm note about a Goal by a date at most once a week. This one records how they are planned (#75), on 2026-12-22.

## When they come

- They are a fourth kind of Reminder in `planReminders` (ADR 0024), so nothing cancels one by name: a Goal that is used, stopped, deleted or switched off is no longer in the plan, and its notifications go with it.
- **Weekly and Monthly Goals:** at 9 in the morning on the first day of each week or month, 3 or 4 ahead: "Put EGP 500 toward Rainy day". None comes for one whose amount is in already.
- **Goals by a date:** at 11 in the morning, on one weekday that is worked out from the Goal's id. That is what keeps it to one a week: however often the plan is made again, the moments stay the same, always 7 days apart, and different Goals usually fall on different days. The next 3 are planned, none after the date.
- When there are more than 40 Reminders, those of Goals are left out first: a bill matters more.
- An app that isn't opened for 3 weeks goes quiet, as the other Reminders do. A line planned ahead can't know of later money, but every change of the data plans again.

- **Limit:** a notification is set for a moment, not for a local hour, and Qirsh doesn't record which ones were shown. Someone who flies across time zones without opening Qirsh can get one early or late in the day, and a second one that week once they open it.

## What they say

- The notification's title is the Goal's name. The line under it is one of five for a Goal by a date, taken in turn from those that are true: how much is saved, the percentage, what is left, more than halfway, and what went in this month. "This month" is only said within that month.
- There is none while the Goal is empty, once it is Reached, or without a rate to convert with. None mentions being behind, and none is about spending.
- A converted amount is marked with ≈.
- **They name amounts**, unlike every other Reminder (ADR 0024): the amount is the point of them. On Android they are therefore marked private, so a locked screen set to hide sensitive content shows only that there is a notification. On iOS the phone's own setting for previews decides.

## The switch

- Each Goal has its own, on by default, on its screen and in New and Edit Goal. It is part of the Goal (`goals.notes`, schema 33), so it is in a Backup and a Merge. The phone's own Reminders setting still turns off everything.
- Permission is asked, once as always, when a Goal is saved with its switch on or when the switch is turned on.
- Tapping a notification opens its Goal. The App Lock lies over it as over any screen.
