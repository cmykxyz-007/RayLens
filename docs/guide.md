# Local guide

## Browser: first check on Windows 11

1. Open the built `RayLens.html` with current Edge. Disconnect from the internet for this check. If organizational policy blocks it, stop and ask your administrator.
2. In Practice, select Highlight. Confirm **Margen** is outlined. Edit the query: the old box should disappear.
3. Use Windows + Shift + S on a fictional practice example only. Paste with Ctrl + V, wait for **Image ready**, then search `Cost`. Verify the intended label. Never paste a whole desktop.
4. Open a trusted PNG, JPEG or PDF under 25 MB. For a multi-page PDF, use the arrows and search again. Clear when finished. Large pages and missing fonts may reduce accuracy.
5. Report the OS, browser version and failed step, not the document. A synthetic paste event in automated tests does not verify the system clipboard.

## Native Mac

Choose **Open PDF / image** or use the sample. On a PDF, try `page 2`, preview the target, then Stop. Confirm no change. Repeat with Apply once. For an optional manual picker test choose only a harmless practice window, then reset with Practice. This is one still, not a live feed.

From `platforms/macos` after a successful build:

```sh
RayLens.app/Contents/MacOS/RayLens --locate Preview.png Margen
```

The output is a JSON array of normalized `[x, y, width, height]` rectangles relative to the image’s top left. Several rectangles may match. These are not screen coordinates. Arguments can be visible in process lists and command history.

## What is shared?

Both viewers highlight locally and accept English and Spanish labels. They intentionally have different PDF controls and OCR engines. Neither grants an assistant access to your desktop. The optional skill is guidance, not a service or a permission grant.
