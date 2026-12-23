# Header and Footer plugin for Xournal++

Adds customisable headers and footers to every page of a notebook, set up through a settings window.
Written for **Xournal++ 1.3.8 on Windows**.

## Features

- Left, centre and right text for both header and footer
- Placeholders for page number, total pages, date, time and file name
- Font, size, bold, italic, colour and margins, with a live A4 preview
- Option to leave the first (cover) page blank
- "Save with header and footer" refreshes them and saves, with no popup

**Default:** a page number in the centre of the footer.

## Install

1. On this GitHub page, click **Code > Download ZIP**, then extract it.
2. Press **Windows + R**, type `%LOCALAPPDATA%\xournalpp\plugins` and press Enter.
   If the folder does not exist, create `plugins` inside `%LOCALAPPDATA%\xournalpp`.
3. Copy the `HeaderFooter` folder into it, so you have `plugins\HeaderFooter\main.lua`.
4. Restart Xournal++. If the commands are missing from the **Plugin** menu, tick HeaderFooter in
   **Plugin > Plugin Manager** and restart again.

To update, close Xournal++ and replace the whole `HeaderFooter` folder.

## Use

1. Choose **Plugin > Header and Footer...**
2. Fill in the boxes. Click a box, then an insert button to add a placeholder.
3. Check the preview and click **Apply to notebook**.

| Placeholder  | Shows            |
|--------------|------------------|
| `{page}`     | page number      |
| `{pages}`    | total pages      |
| `{date}`     | 23/12/2026       |
| `{longdate}` | 23 December 2026 |
| `{time}`     | 11:45            |
| `{filename}` | notebook name    |

A black command window may appear behind the settings window. Leave it open.

## Save with header and footer

- Press **Ctrl+Alt+S**, or choose **Plugin > Save with header and footer**.
- For a toolbar button: **View > Toolbars > Customize**, then drag the plugin's save button onto a toolbar.

## Apply on Ctrl+S and on close (optional)

Xournal++ cannot tell a plugin that a notebook is being saved or closed, so this small script does it.
It only affects Xournal++.

| Action | What happens |
|--------|--------------|
| Ctrl+S | headers and footers are applied, then the notebook is saved |
| Close button, Alt+F4, Ctrl+Q | the same, then Xournal++ closes |

**Closing this way always saves**, including changes you might have wanted to discard. A notebook that has
never been saved closes as usual, without headers being applied.

1. Check that **Ctrl+Alt+S** works in Xournal++ first.
2. Install **AutoHotkey v2** from https://www.autohotkey.com.
3. Double-click `CtrlS-HeaderFooter.ahk`.
4. To start it with Windows, press **Windows + R**, type `shell:startup` and copy the file into that folder.

To stop it, right-click the AutoHotkey icon near the clock and choose **Exit**.

## Limitations

- The normal Save button, **File > Save** and autosave do not update headers, because Xournal++ 1.3.8
  gives plugins no way to detect a save or close. The script above covers Ctrl+S and closing only.
- Closing from the taskbar or **File > Quit** does not apply them.
- Settings are shared by all notebooks, not stored per notebook.
- On a new notebook, `{filename}` shows "Untitled" on the first save. Save again after naming it.
- Headers and footers are on their own layer, "Header and Footer". Do not put other content on it,
  as it is replaced each time. Use **Remove all** in the settings window instead of Ctrl+Z.

## Settings file

Saved in `%LOCALAPPDATA%\xournalpp\plugin-settings\HeaderFooter\settings.txt`. Delete it to return to the default.

## Status

The page layout logic has been checked with a simulated Xournal++. The settings window has had a syntax
check only and has not yet been confirmed on Windows.

## Files

| File | Purpose |
|------|---------|
| `HeaderFooter/plugin.ini` | plugin details |
| `HeaderFooter/main.lua` | menu commands and page layout |
| `HeaderFooter/dialog.ps1` | Windows settings window |
| `CtrlS-HeaderFooter.ahk` | optional: apply on Ctrl+S and on close |
