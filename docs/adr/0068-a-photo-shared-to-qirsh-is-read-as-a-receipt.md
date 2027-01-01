# A photo shared to Qirsh is read as a receipt

**Status:** accepted (2027-01-01), for #190. It adds a way in to ADR 0022 and 0062.

Any app can share one photo or screenshot to Qirsh. It joins the reading queue (ADR 0061) like one scanned in Qirsh, and the same words say so. A photo that can't be taken is told too.

- **The photo is untrusted**, as shared text is. It may be 40 MB at most on Android. At worst it makes one Pending Expense, which the user discards.
- **A caption sent with the photo is left out.** Read as well, it would be a second Expense for the same receipt. Text that is shared with a preview picture stays text: what a share is about comes first in it. If Android can't read the photo, only the caption arrives, and Qirsh can't tell it from shared text.
- **One receipt per share.** Several photos at once, and PDFs, wait until someone needs them.
- **Some apps call a photo a plain file.** Any shared file that isn't text is taken as a photo, and one that isn't a picture ends as "Sorry, unable to read it".
- **No plain copy stays.** The photo goes into the encrypted database, and the sharing plugin's copy is deleted at once.

## iPhone: the photo travels in a link

The share extension is a program of its own, and its usual way to pass a file to the app is an App Group, which not every Apple ID can sign (ADR 0022). So it opens `qirsh://receipt?photo=...`, with the photo in base64url. There is still one way in, and no file to clean up.

- The extension first makes the photo as small as the receipt reader does (1,600 pixels on the long side), as a JPEG without its metadata. Nothing is lost for reading.
- A link is accepted only as scheme `qirsh`, host `receipt`, no path, and exactly one parameter, `photo`, of at most 8 MB. `qirsh://receipt` alone says that the photo couldn't be taken, which the extension uses when it can't read it.
- Android claims only `qirsh://import`, as before.

## Alternatives not taken

- **An App Group.** See above.
- **The pasteboard.** It would overwrite what the user copied, and other apps could read the photo there.
- **Opening images as documents.** Qirsh would then be offered as an app to open every picture with, and it isn't sure that Photos offers it at all.
