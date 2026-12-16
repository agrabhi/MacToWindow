# MacKeys for Windows

Use macOS keyboard shortcuts on Windows. ⌘C copies, ⌘Q quits, ⌘Space searches, ⌘← jumps to the start of the line, ⌘⌫ deletes to the Recycle Bin in File Explorer, and so on. It runs quietly in the system tray.

## Which key is ⌘?

You choose this the first time the app runs. You can switch it later from the tray icon, under **⌘ Command key**.

| Choice | ⌘ Command | ⌥ Option | Best for |
|---|---|---|---|
| **Alt key** | Alt | Win | If you prefer the key where ⌘ sits on a Mac |
| **Windows key** (recommended) | Win (the ⌘ key on Apple keyboards) | Alt | Same as using a Windows keyboard on a Mac; Apple keyboards |

⌃ Control is Control either way.

## Install

1. Install [AutoHotkey v2](https://www.autohotkey.com/) (free).
2. Download this folder and double-click `MacKeysForWindows.ahk`.
3. Right-click the tray icon and choose **Start with Windows**.

**Standalone .exe:** run `build.bat`, or right-click `MacKeysForWindows.ahk` and choose **Compile Script**. The resulting `MacKeysForWindows.exe` runs on any PC without AutoHotkey installed.

## What's covered

Open **Shortcut cheat sheet** from the tray icon to see the full list. It's searchable and shows the keys to press on your keyboard. In summary:

- **Every ⌘ + key becomes Ctrl + key:** copy, paste, cut, undo, save, find, print, new tab, reload, zoom, bold, ⌘1–9, and more. ⇧⌘Z is redo.
- **Terminals** (Windows Terminal, Git Bash, WezTerm, Alacritty…): ⌘C, ⌘V, ⌘T, ⌘W, ⌘F and ⌘N become Ctrl+Shift versions, so Ctrl+C still interrupts, just like on a Mac.
- **Text editing:** ⌘←/→ go to the start or end of the line, ⌘↑/↓ go to the start or end of the document, ⇧ selects, ⌘⌫ deletes to the start of the line. Option word jumps (⌥←/→, ⌥⌫) are optional.
- **Windows and apps:** ⌘Q quits the app (all its windows), ⌘H hides it, ⌥⌘H hides all other apps, ⌘M minimizes, ⌘\` cycles through the app's windows, ⌃⌘F toggles full screen, ⌘Tab switches apps.
- **System:** ⌘Space opens Search, ⌥⌘Esc opens Task Manager, ⌃⌘Q locks the screen, ⇧⌘Q logs out, ⌃⌘Space opens emoji, ⇧⌘3/4/5 take screenshots, pressing **Caps Lock twice** (or **Control twice**) starts dictation (Claude's own mic button on Claude.ai, Windows voice typing everywhere else), ⌥⌘+ / ⌥⌘− zoom just the document (Ctrl+Alt+= / −, e.g. Google Docs), ⌥⌘D toggles taskbar auto-hide. Optionally, ⌃↑ opens Task View and ⌃←/→ switch virtual desktops.
- **Finder → File Explorer:** ⌘⌫ moves to the Recycle Bin, ⇧⌘⌫ empties it, ⌘↑ goes to the enclosing folder, ⌘↓ opens, ⌘I opens Properties, ⌘D duplicates, ⇧⌘. shows hidden files, ⇧⌘P toggles the preview pane, ⌘1–4 change the view. "Go" shortcuts: ⇧⌘D Desktop, ⇧⌘O Documents, ⌥⌘L Downloads, ⇧⌘H Home, ⇧⌘A Apps, ⇧⌘G Go to folder. Optionally, Enter renames like in Finder.
- **Browsers:** ⌘[ / ⌘] go back and forward, ⇧⌘[ / ⇧⌘] switch tabs, ⌘Y opens history, ⌥⌘I opens DevTools, ⌥⌘J opens the console, ⌥⌘U shows the page source.
- **Mouse:** ⌘-click becomes Ctrl-click, for multi-select and opening links in a new tab.
- **Optional:** Emacs-style ⌃A / ⌃E / ⌃K and similar keys in text fields.

## Settings

Change settings from the tray menu, or choose **Edit settings file…** to open `MacKeysForWindows.ini` next to the app:

- `[Exclude] Processes=`: apps where MacKeysForWindows stays out of the way. Remote desktop and VM apps are excluded by default, and you can add games here.
- `[Exclude] Shortcuts=`: shortcuts left to Windows. The default is `cmd+shift+s`, so Win+Shift+S still opens the Windows screenshot tool. Add others, such as `cmd+e` to keep Win+E for File Explorer.
- `[Custom]`: add your own shortcuts, or override the built-in ones:
  ```ini
  cmd+shift+e=^+e        ; ⇧⌘E sends Ctrl+Shift+E
  cmd+opt+t=run:wt.exe   ; ⌥⌘T opens Windows Terminal
  ```

**Ctrl+Alt+Shift+M** pauses or resumes all remapping.

**Keys acting stuck?** MacKeys automatically releases any Win, Ctrl, Alt or Shift key that Windows thinks is still held. You can also choose **Release stuck keys** from the tray icon. If Windows beeps and everything behaves as though Shift is held, that's Windows' own Sticky Keys feature. Turn it off in Settings → Accessibility → Keyboard.

## Known limits

- **Apple keyboard mode:** ⌘L locks the PC, because Windows reserves Win+L and no app can intercept it. To use ⌘L, disable Win+L in the registry (`HKCU\Software\Microsoft\Windows\CurrentVersion\Policies\System`, DWORD `DisableLockWorkstation` = 1). After that, lock the PC with ⌃⌘Q.
- **Admin apps:** shortcuts don't reach windows running as administrator unless MacKeysForWindows also runs as administrator.
- **⌘W:** sends Ctrl+W. A few old Windows apps don't support Ctrl+W, so it does nothing there.
- **Quick Look (Space in Finder):** for an equivalent, install PowerToys and use Peek (Ctrl+Space).
- **⌥ + letter special characters** (å, ©, ™…): not included yet.

## License

MIT
