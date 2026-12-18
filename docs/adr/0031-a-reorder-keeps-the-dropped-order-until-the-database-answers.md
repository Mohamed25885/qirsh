# A reorder keeps the dropped order until the database answers

**Status:** accepted (2026-12-19). Built in #61.

On Categories and Tags a dropped row used to settle into its new slot and then jump back for a moment, because the list is drawn from the saved order and the save takes a few frames. Now:

- **The screen holds the dropped order itself** (`DroppedOrder`, in `manage_rows.dart`). It draws that order at once and lets go of it when the saved order is the same, or the list gains or loses a row. A reorder that arrives from elsewhere (a Merge) therefore wins as soon as it differs in length or content from what was dropped.
- **The drop follows the motion rules.** The lifted row scales to 1.02 over 150 ms with a primary outline and no shadow. On the drop the list's own 250 ms clock runs back: the scale returns to 1 and the outline fades with it. Under Reduce motion nothing animates.
- **A test fakes a database that never answers**, and checks the row ends in the slot it was dropped in, moves smoothly, and its outline fades.

## Alternatives not taken

- **Write the order synchronously before the drop ends.** The list's own timing still shows the stale order for a frame, and a slow disk would show it for longer.
- **Wait for the stream and hide the list meanwhile.** It would flicker.
