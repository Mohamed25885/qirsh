# Reminders are planned in pure Dart, then scheduled through one interface

A **Reminder** is a local notification, shown by the phone with no server (ADR 0002). There are four kinds, all planned by one pure function, `planReminders` (`domain/reminders.dart`), from the clock and the data:

- **Recurring Rule:** for the next 3 Occurrences of each rule that has a reminder setting, N days before, at 9 in the morning (0 is the day itself).
- **Credit Card Due Day:** for each Credit Card that **owes something** (a balance below zero, ADR 0015), 3 days before its next Due Day and on it. The Due Day is clamped to a short month (ADR 0023). A card that owes nothing has none.
- **The Inbox** (amended 2026-12-31 by ADR 0067, #184): at 9 pm and 11 am, each once, the first time that comes after something new came in: a Pending Entry, a Payback, a Review Item or a receipt. So at most two, then silence until something new comes. What was in the Inbox, and when something new last came, is kept on the phone (`inboxNews`), so starting Qirsh again doesn't begin anew. It says something is waiting, not what or how many.
- **Goals:** the start of each week or month, or one progress note a week (ADR 0054).

A moment already past is dropped, never fired late. The plan keeps 40 at most (iOS keeps only 64): the soonest, with those of Goals only in what the others leave free. Notification text carries **no amounts**, since it shows on a locked screen; only those of Goals do (ADR 0054).

## Re-planned, not cancelled by hand

`reminderSyncProvider`, watched by the app shell, plans again whenever a rule, a balance or the Inbox changes, and hands the plan to the **`ReminderScheduler`** interface, whose `replaceAll` makes that list exactly what is scheduled (cancel everything, schedule the list). Nothing ever cancels one Reminder by name. So **a Card Payment that clears what a card owes ("I paid") removes its Due Day Reminders**, a deleted rule loses its own, and a discarded Pending Entry ends the Inbox one, all by the plan no longer containing them. An unchanged plan isn't sent again, and sends never overlap. Every start, and every return to the foreground, plans afresh, which also repairs anything the phone lost.

## The plugin

`LocalNotificationScheduler` (`core/local_notifications.dart`) is the only code that touches `flutter_local_notifications` (23.x), so tests use a fake scheduler and replacing the plugin changes one file. `timezone` is a dependency of the plugin; Qirsh builds each `TZDateTime` in UTC from the exact instant, so no time zone database or device-zone lookup is needed.

- **Android: inexact.** `AndroidScheduleMode.inexactAllowWhileIdle`, so the app needs **no exact-alarm permission** (`SCHEDULE_EXACT_ALARM` and `USE_EXACT_ALARM` are not declared). A bill reminder at about 9 can be a few minutes late. The manifest adds `POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED` (so Reminders come back after a reboot), and the plugin's two receivers (not exported). The plugin needs core-library desugaring, enabled in `build.gradle.kts`.
- **Permission is asked politely, once:** when a Reminder of any kind first needs scheduling, at a moment tied to something the user just did, never at start: saving a rule that has a reminder, saving a Credit Card (it has a Due Day), or opening the Inbox while something waits in it. `ReminderPermission.askOnce` (`features/reminders/reminder_permission.dart`) records on the phone that it asked (a Device preference, ADR 0011), so a "no" is remembered and never nagged about. If they say no, what they were doing is saved all the same, a message says Reminders are off and how to turn them on, and the scheduler skips scheduling while notifications are disabled. It plans again at the next start, so allowing them later in Settings works.
- **iOS is unverified.** It is written from the plugin's documentation (alert, sound and badge permission requested the same way, no permission at initialise) and has not been built or run: there is no Mac here. Check on a device that permission shows, that Reminders fire, and that the 64 limit holds.

## Consequences

- Planning runs when data changes, at each start and each return to the foreground (app lifecycle resumed), not at midnight. A rule keeps at most 3 Occurrences planned ahead, re-planned on each start or resume, so an app left in the background for weeks may run out of them until it is opened.
- `reminderPlanProvider` needs the Credit Card's name and Due Day from the Account record; the Statement Day has no Reminder.
