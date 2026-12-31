# Quick entry works without opening Qirsh, and no line is lost

**Status:** accepted (2026-12-31), not built yet (#184, #186, #187). Amends ADR 0021 (where a line goes), ADR 0022 (a line that can't be read) and ADR 0024 (the Inbox Reminder).

Someone buys biscuits in the street and wants to note "20 biscuits" at once, then finish it later. Opening Qirsh, and its PIN, is too slow for that.

## Decision

- **One tap, one small text box, Done.** Qirsh itself never opens.
  - **Android:** a Quick Settings tile opens the box over the app in use.
  - **iPhone:** an "Add to Qirsh" App Intent, offered as an App Shortcut: from search, Siri, the Shortcuts app or the Action Button. iOS draws the prompt. It is apart from "Import to Qirsh", whose text is read as a bank's message.
- **The line waits on the phone, encrypted, with its time,** until Qirsh next opens, as Bank Messages do (ADRs 0033 and 0059). The database's key belongs to the Flutter side, which isn't running.
- **It becomes a Pending Expense,** dated when it was typed. On Home a line is confirmed on the spot; here nobody has confirmed it.
- **No line is lost.** One the parser can't read ("biscuits", "20") is kept in the Inbox under "To check", and opens Add Expense with what was read filled in. This differs from other imports, which save nothing: here the user typed it.
- **No PIN,** also on a locked phone where the system allows it. The box only adds a line and shows no balance and no Entry.
- **Two Inbox Reminders, at 9 pm and 11 am,** in place of the one at 9 in the morning. The second comes only if something still waits; what arrives after 9 pm is first reminded about at 11 am. Then silence until something new arrives. They count anything in the Inbox, not only Pending Entries. Each has its own time and switch, Device preferences (ADR 0011).
- **The box schedules them itself** when none is planned, as Reminders are otherwise planned only while Qirsh runs.

## Alternatives not taken

- **A home screen widget.** An iPhone widget can't hold a text field, and an Android one would only open the same box, from fewer places.
- **Saving the Entry at once.** It needs the database's key and a Flutter engine in the background.

## Not tested yet

How the iPhone's prompt behaves on a locked screen, and the tile on a locked Android phone.
