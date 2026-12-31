# Quick entry works without opening Qirsh, and no line is lost

**Status:** accepted (2026-12-31). Built: the Inbox Reminders (#184), Android (#186) and the iPhone (#187). Amends ADR 0021 (where a line goes), ADR 0022 (a line that can't be read) and ADR 0024 (the Inbox Reminder).

Someone buys biscuits in the street and wants to note "20 biscuits" at once, then finish it later. Opening Qirsh, and its PIN, is too slow for that.

## Decision

- **One tap, one small text box, Done.** Qirsh itself doesn't open, but for the iPhone's icon menu.
  - **Android:** a Quick Settings tile opens the box over the app in use. So does "Add to Qirsh" in the menu of Qirsh's icon, held down; dragged out of it, it is an icon of its own on the home screen. "Add to Qirsh" where text is selected in any app opens the box with that text.
  - **iPhone:** an "Add to Qirsh" App Intent, offered as an App Shortcut: from search, Siri, the Shortcuts app or the Action Button. iOS draws the prompt. It is apart from "Import to Qirsh", whose text is read as a bank's message. "Add to Qirsh" is also in the menu of Qirsh's icon, held down. There iOS always opens Qirsh, so the box comes over it, also over App Lock, which stays locked; Qirsh reads the line at once. iOS lets no app add to the menu of selected text: there it is Share, then Qirsh.
- **The line waits on the phone, encrypted, with its time,** until Qirsh next opens, as Bank Messages do (ADRs 0033 and 0059). The database's key belongs to the Flutter side, which isn't running.
- **It becomes a Pending Expense,** dated when it was typed. On Home a line is confirmed on the spot; here nobody has confirmed it.
- **No line is lost.** One the parser can't read ("biscuits", "20") is kept in the Inbox under "To check", and opens Add Expense with what was read filled in. This differs from other imports, which save nothing: here the user typed it.
- **No PIN,** also on a locked phone where the system allows it. The box only adds a line and shows no balance and no Entry.
- **Two Inbox Reminders, at 9 pm and 11 am,** in place of the one at 9 in the morning. The second comes only if something still waits; what arrives after 9 pm is first reminded about at 11 am. Then silence until something new arrives. They count anything in the Inbox, not only Pending Entries. Each has its own time and switch, Device preferences (ADR 0011).
- **The box schedules them itself** when none is planned, as Reminders are otherwise planned only while Qirsh runs.

## How it was built

- **What a line becomes.** The parser is Home's. A line with an amount and words is a Pending Expense, paid with the Account it names or the default Cash Wallet, and like a receipt it takes the Trip of its day and the currency of where the phone is when Qirsh reads it. Any other line, one over the 500-character cap, or one that couldn't be saved (no rate, say), is a Review Item.
- **The words are kept, unlike a bank's message.** They are the Review Item's suggested Title, in the encrypted database. No column was added, so phones can still Sync with an older build; only a Backup holding such a Review Item needs this build.
- **Never added twice.** The Entry or Review Item gets its id from the line, and the line is deleted from the phone only once it is saved.
- **Android's box is written in Kotlin,** without a Flutter engine, so it opens at once. It has its own task and its own strings and colours, and takes the language and theme from Qirsh's preferences. Its lines use the Keystore key the notifications already had.
- **The keyboard opens by itself** in the box, the one exception to "No auto-focus" (theme.md): it exists only to type one line.
- **The box's own reminders** are Android alarms that show a notification in the words Qirsh last gave it. They go once Qirsh has read the last line and planned its own, and stay while a line still waits. It knows no times until this build has been opened once.

- **On the iPhone** the lines wait in a folder of their own, in files as Bank Messages do, and the reminders are iOS's own scheduled notifications, with the words and times Qirsh last gave it. Siri's phrases are in `AppShortcuts.strings`, in both languages. When iOS hands over an empty line, the action asks for it, as "Import to Qirsh" does.

- **Known limits.** Android's box takes 500 characters, so a longer selected text is cut there. Opened from the icon's menu, it starts empty, also when a half-typed box was left behind: Android clears it. A line keeps the moment it was typed, not the time zone: read after flying, it gets the day and time that moment has where the phone is now. And changing a reminder's time starts that reminder afresh, so it can come once more for something already reminded about.

## Alternatives not taken

- **A home screen widget.** An iPhone widget can't hold a text field, and an Android one would only open the same box, from fewer places.
- **Saving the Entry at once.** It needs the database's key and a Flutter engine in the background.

## Tested

On an Android 15 emulator (2026-12-31): the tile, the box in English and Arabic, light and dark, a line kept while locked with a PIN, its way to the Inbox, and a reminder the box scheduled. On a real iPhone the owner ran "Add to Qirsh" from Shortcuts; the menus of the held icon came after.
