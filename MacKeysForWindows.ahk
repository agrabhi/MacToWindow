#Requires AutoHotkey v2.0
;@Ahk2Exe-SetName MacKeys for Windows
;@Ahk2Exe-SetDescription MacKeys for Windows - Mac keyboard shortcuts on Windows
;@Ahk2Exe-SetVersion 1.4.2
;@Ahk2Exe-SetCopyright Copyright (c) 2026 Abhishek Agrawal
#SingleInstance Force
#UseHook True

; =============================================================================
;  MacKeysForWindows for Windows: use macOS keyboard shortcuts on Windows
; -----------------------------------------------------------------------------
;  PC keyboard mode (default):    Alt  = ⌘ Command     Win = ⌥ Option
;  Apple keyboard mode:           ⌘ (Win) = ⌘ Command  ⌥ (Alt) = ⌥ Option
;  Control is Control in both modes.
;
;  Tray icon -> cheat sheet, keyboard layout, options, start with Windows.
;  Ctrl+Alt+Shift+M pauses/resumes all remapping.
;  Settings live in MacKeysForWindows.ini next to this file ([Custom] adds your own).
; =============================================================================

APP_NAME    := "MacKeys for Windows"
APP_VERSION := "1.4.2"
INI         := A_ScriptDir "\MacKeysForWindows.ini"
STARTUP_LNK := A_Startup "\" APP_NAME ".lnk"
ENABLED_ITEM := "Enabled`tCtrl+Alt+Shift+M"

SendMode "Input"
SetTitleMatchMode 2
A_MenuMaskKey := "vkE8"     ; stops a lone Alt/Win tap from opening menus / Start after a remap
InstallKeybdHook
InstallMouseHook

FIRST_RUN := EnsureIni()

KEYBOARD     := (IniRead(INI, "General", "Keyboard", "Apple") = "PC") ? "PC" : "Apple"
OPT_TEXT     := IniRead(INI, "General", "OptionTextNav", KEYBOARD = "Apple" ? 1 : 0) = 1
EMACS        := IniRead(INI, "General", "EmacsKeys", 0) = 1
CMD_CLICK    := IniRead(INI, "General", "CmdClick", 1) = 1
ENTER_RENAME := IniRead(INI, "General", "EnterRenames", 0) = 1
VOICE        := IniRead(INI, "General", "DoubleCtrlDictation", 1) = 1
EXCLUDED     := ParseList(IniRead(INI, "Exclude", "Processes", ""))
KEEP_NATIVE  := ParseList(StrLower(IniRead(INI, "Exclude", "Shortcuts", "cmd+shift+s")))   ; combos left to Windows

; Modifier symbols used to build AutoHotkey hotkey names
CMD := (KEYBOARD = "Apple") ? "#" : "<!"     ; left Alt only, so AltGr keeps working
OPT := (KEYBOARD = "Apple") ? "!" : "#"

PHYS := Map("cmd",   KEYBOARD = "Apple" ? "Win" : "Alt",
            "opt",   KEYBOARD = "Apple" ? "Alt" : "Win",
            "ctrl",  "Ctrl",
            "shift", "Shift")

TERMINALS  := ["WindowsTerminal.exe", "mintty.exe", "wezterm-gui.exe", "alacritty.exe",
               "ConEmu.exe", "ConEmu64.exe", "Hyper.exe", "Tabby.exe", "kitty.exe", "putty.exe"]
BROWSERS   := ["chrome.exe", "msedge.exe", "firefox.exe", "brave.exe", "opera.exe",
               "vivaldi.exe", "arc.exe", "zen.exe", "librewolf.exe", "waterfox.exe", "floorp.exe"]
REDO_SHIFT := ["Photoshop.exe", "Illustrator.exe", "InDesign.exe", "AfterFX.exe",
               "blender.exe", "krita.exe"]
TERMINAL_KEYS := "ctvwfn"   ; Cmd+these become Ctrl+Shift+these inside terminals

KEYMAP := Map("left", "Left", "right", "Right", "up", "Up", "down", "Down",
              "backspace", "Backspace", "delete", "Delete", "esc", "Escape",
              "space", "Space", "tab", "Tab", "enter", "Enter", "f3", "F3",
              "lbutton", "LButton", "backtick", "SC029", "equals", "=", "minus", "-",
              "numpadadd", "NumpadAdd", "numpadsub", "NumpadSub")

ENTRIES := []
FAILED  := []

BuildTable()
RegisterAll()
BuildTrayMenu()
SetTimer(FixStuckKeys, 250)   ; safety net: release modifiers Windows thinks are still held

if FAILED.Length
    MsgBox("These shortcuts could not be registered and were skipped:`n`n" Join(FAILED, "`n"), APP_NAME, "Icon!")

TrayTip("⌘ Command is your " (KEYBOARD = "Apple" ? "Windows key" : "Alt key")
      . ". Right-click the tray icon for the cheat sheet and options.", APP_NAME " is running", "Iconi Mute")
if FIRST_RUN
    ShowCheatSheet()

; =============================================================================
;  Shortcut table
;  Add(macCombo, action, description, group)
;    action = Send string | function | {context: action, ..., default: action}
;    contexts: terminal, explorer, desktop, browser, redoShift
;    (a context object without "default" falls back to the plain Ctrl version)
; =============================================================================
BuildTable() {
    ; ---- ⌘ + any key -> Ctrl + same key (copy, paste, save, find, tabs, zoom…) ----
    keys := StrSplit("abcdefghijklmnopqrstuvwxyz0123456789")
    for k in ["-", "=", "[", "]", "\", ";", "'", ",", ".", "/", "backtick", "enter"]
        keys.Push(k)
    for k in keys {
        base := SendKey(KeyName(k))
        if (StrLen(k) = 1 && InStr(TERMINAL_KEYS, k))
            Add("cmd+" k, {terminal: "^+" base, default: "^" base}, "", "Passthrough")
        else
            Add("cmd+" k, "^" base, "", "Passthrough")
        Add("cmd+shift+" k, "^+" base, "", "Passthrough")
    }
    Info("⌘ + any key", PHYS["cmd"] " + key", "Becomes Ctrl + the same key: ⌘C copy, ⌘V paste, ⌘X cut, ⌘A select all, ⌘S save, ⌘F find, ⌘T new tab, ⌘N new window, ⌘P print, ⌘O open, ⌘L address bar, ⌘R reload, ⌘B/I/U bold/italic/underline, ⌘+/⌘-/⌘0 zoom, ⌘1-9 tabs", "Common")
    Info("⌘C ⌘V ⌘T ⌘W ⌘F ⌘N in a terminal", PHYS["cmd"] " + key", "Becomes Ctrl+Shift + key, so Ctrl+C still interrupts like on a Mac", "Common")

    ; ---- Common / editing ----
    Add("cmd+shift+z", {redoShift: "^+z", default: "^y"}, "Redo", "Common")
    Add("cmd+g", "{F3}", "Find next", "Common")
    Add("cmd+shift+g", {explorer: "^l", default: "+{F3}"}, "Find previous (File Explorer: Go to folder)", "Common")
    Add("cmd+opt+v", "^+v", "Paste without formatting", "Common")
    Add("cmd+opt+shift+v", "^+v", "Paste and match style", "Common")
    Add("cmd+shift+/", "{F1}", "Help", "Common")
    Add("cmd+[", {explorer: "!{Left}", browser: "!{Left}"}, "Back (browsers, File Explorer)", "Common")
    Add("cmd+]", {explorer: "!{Right}", browser: "!{Right}"}, "Forward (browsers, File Explorer)", "Common")
    Add("cmd+shift+[", "^+{Tab}", "Previous tab", "Common")
    Add("cmd+shift+]", "^{Tab}", "Next tab", "Common")
    Add("cmd+opt+left", "^+{Tab}", "Previous tab", "Common")
    Add("cmd+opt+right", "^{Tab}", "Next tab", "Common")

    ; ---- Zoom (explicit, so Windows Magnifier's Win+Plus/Minus never wins) ----
    Add("cmd+=", "^{=}", "Zoom in", "Common")
    Add("cmd+shift+=", "^{=}", "Zoom in (⌘+)", "Common")
    Add("cmd+-", "^{-}", "Zoom out", "Common")
    Add("cmd+shift+-", "^{-}", "Zoom out", "Common")
    Add("cmd+0", "^0", "Actual size (reset zoom)", "Common")
    Add("cmd+numpadadd", "^{NumpadAdd}", "Zoom in (numpad +)", "Common")
    Add("cmd+numpadsub", "^{NumpadSub}", "Zoom out (numpad −)", "Common")

    ; ---- Document zoom (⌥⌘+ / ⌥⌘−: zooms just the document, e.g. Google Docs) ----
    Add("cmd+opt+=", "^!{=}", "Zoom the document only (not the whole page)", "Common")
    Add("cmd+opt+shift+=", "^!{=}", "Zoom the document only (not the whole page)", "Common")
    Add("cmd+opt+-", "^!{-}", "Zoom the document out (not the whole page)", "Common")
    Add("cmd+opt+numpadadd", "^!{=}", "Zoom the document only (numpad +)", "Common")
    Add("cmd+opt+numpadsub", "^!{-}", "Zoom the document out (numpad −)", "Common")

    ; ---- Text navigation ----
    Add("cmd+left", "{Home}", "Start of line", "Text")
    Add("cmd+right", "{End}", "End of line", "Text")
    Add("cmd+up", {explorer: "!{Up}", default: "^{Home}"}, "Start of document (File Explorer: enclosing folder)", "Text")
    Add("cmd+down", {explorer: "{Enter}", default: "^{End}"}, "End of document (File Explorer: open item)", "Text")
    Add("cmd+shift+left", "+{Home}", "Select to start of line", "Text")
    Add("cmd+shift+right", "+{End}", "Select to end of line", "Text")
    Add("cmd+shift+up", "^+{Home}", "Select to start of document", "Text")
    Add("cmd+shift+down", "^+{End}", "Select to end of document", "Text")
    Add("cmd+backspace", {explorer: "{Delete}", desktop: "{Delete}", default: "+{Home}{Backspace}"}, "Delete to start of line (File Explorer: move to Recycle Bin)", "Text")
    Add("cmd+delete", "+{End}{Delete}", "Delete to end of line", "Text")

    ; ---- ⌥ Option text navigation (optional) ----
    Add("opt+left", "^{Left}", "Previous word", "Option text")
    Add("opt+right", "^{Right}", "Next word", "Option text")
    Add("opt+shift+left", "^+{Left}", "Select previous word", "Option text")
    Add("opt+shift+right", "^+{Right}", "Select next word", "Option text")
    Add("opt+up", "^{Up}", "Start of paragraph", "Option text")
    Add("opt+down", "^{Down}", "End of paragraph", "Option text")
    Add("opt+shift+up", "^+{Up}", "Select to start of paragraph", "Option text")
    Add("opt+shift+down", "^+{Down}", "Select to end of paragraph", "Option text")
    Add("opt+backspace", "^{Backspace}", "Delete previous word", "Option text")
    Add("opt+delete", "^{Delete}", "Delete next word", "Option text")

    ; ---- Windows & apps ----
    Info("⌘Tab", PHYS["cmd"] " + Tab", "Switch apps (⇧ to go backwards)", "Window")
    Add("cmd+q", QuitApp, "Quit app (closes all of its windows)", "Window")
    Add("cmd+h", HideApp, "Hide app (minimizes all of its windows)", "Window")
    Add("cmd+opt+h", HideOthers, "Hide all other apps", "Window")
    Add("cmd+m", (*) => WinMinimize("A"), "Minimize window", "Window")
    Add("cmd+opt+m", HideApp, "Minimize all windows of the app", "Window")
    Add("cmd+opt+w", CloseAppWindows, "Close all windows of the app", "Window")
    Add("cmd+backtick", (*) => CycleWindows(false), "Next window of the same app", "Window")
    Add("cmd+shift+backtick", (*) => CycleWindows(true), "Previous window of the same app", "Window")
    Add("ctrl+cmd+f", "{F11}", "Toggle full screen", "Window")

    ; ---- System ----
    Add("cmd+space", "#s", "Spotlight → Windows Search", "System")
    Add("cmd+opt+esc", "^+{Esc}", "Force Quit → Task Manager", "System")
    Add("ctrl+cmd+q", LockPC, "Lock screen", "System")
    Add("cmd+shift+q", (*) => LogOut(true), "Log out (asks first)", "System")
    Add("cmd+opt+shift+q", (*) => LogOut(false), "Log out immediately", "System")
    Add("ctrl+cmd+space", "#.", "Emoji & symbols", "System")
    Add("cmd+shift+3", "#{PrintScreen}", "Screenshot of whole screen (saved to Pictures\Screenshots)", "System")
    Add("cmd+shift+4", "#+s", "Screenshot of a selection", "System")
    Add("cmd+shift+5", (*) => TryRun("ms-screensketch:"), "Screenshot & recording tool (Snipping Tool)", "System")
    Info("⇪ ⇪ or ⌃ ⌃  (press Caps Lock or Control twice)", "Caps, Caps  or  Ctrl, Ctrl", "Dictation: Claude's own mic on Claude.ai / Claude app, Windows voice typing (Win+H) everywhere else", "Dictation")
    Add("cmd+f3", "#d", "Show desktop", "System")
    Add("cmd+opt+d", ToggleTaskbar, "Show/hide Dock → auto-hide taskbar", "System")

    ; ---- Mission Control & Spaces (on when ⌥ text navigation is on, since they use Ctrl+arrows) ----
    Add("ctrl+up", "#{Tab}", "Mission Control → Task View", "Spaces")
    Add("ctrl+left", "^#{Left}", "Previous Space → previous virtual desktop", "Spaces")
    Add("ctrl+right", "^#{Right}", "Next Space → next virtual desktop", "Spaces")

    ; ---- Finder → File Explorer ----
    Add("cmd+o", {explorer: "{Enter}"}, "Open selected item", "Finder")
    Add("cmd+i", {explorer: "!{Enter}", desktop: "!{Enter}"}, "Get Info → Properties", "Finder")
    Add("cmd+d", {explorer: Duplicate}, "Duplicate selected files", "Finder")
    Add("cmd+shift+backspace", {explorer: (*) => EmptyBin(true), desktop: (*) => EmptyBin(true), browser: "^+{Delete}"}, "Empty Recycle Bin (browsers: clear browsing data)", "Finder")
    Add("cmd+opt+shift+backspace", {explorer: (*) => EmptyBin(false), desktop: (*) => EmptyBin(false)}, "Empty Recycle Bin without asking", "Finder")
    Add("cmd+shift+.", {explorer: ToggleHidden, desktop: ToggleHidden}, "Show/hide hidden files", "Finder")
    Add("cmd+shift+p", {explorer: "!p"}, "Show/hide preview pane", "Finder")
    Add("cmd+1", {explorer: "^+2"}, "Icon view", "Finder")
    Add("cmd+2", {explorer: "^+6"}, "List (details) view", "Finder")
    Add("cmd+3", {explorer: "^+5"}, "Column-ish (list) view", "Finder")
    Add("cmd+4", {explorer: "^+1"}, "Gallery-ish (extra large icons) view", "Finder")
    Add("cmd+shift+d", Go(A_Desktop), "Go to Desktop", "Finder")
    Add("cmd+shift+o", Go(A_MyDocuments), "Go to Documents", "Finder")
    Add("cmd+opt+l", Go("shell:Downloads"), "Go to Downloads", "Finder")
    Add("cmd+shift+h", Go(EnvGet("USERPROFILE")), "Go to Home folder", "Finder")
    Add("cmd+shift+a", Go("shell:AppsFolder"), "Go to Applications", "Finder")
    Add("cmd+shift+u", Go("shell:Common Administrative Tools"), "Go to Utilities → Windows Tools", "Finder")
    Add("cmd+shift+c", Go("shell:MyComputerFolder"), "Go to Computer → This PC", "Finder")
    Add("cmd+shift+k", Go("shell:NetworkPlacesFolder"), "Go to Network", "Finder")
    Add("cmd+shift+f", Go("shell:Recent"), "Go to Recents", "Finder")
    Add("cmd+shift+i", Go("onedrive"), "Go to iCloud Drive → OneDrive", "Finder")
    Add("enter", {explorer: FinderEnter}, "Rename selected file (Finder style)", "Finder Enter")

    ; ---- Browsers ----
    Add("cmd+y", {browser: "^h"}, "History", "Browser")
    Add("cmd+opt+i", {browser: "^+i"}, "Developer tools", "Browser")
    Add("cmd+opt+j", {browser: "^+j"}, "JavaScript console", "Browser")
    Add("cmd+opt+c", {browser: "^+c"}, "Inspect element", "Browser")
    Add("cmd+opt+u", {browser: "^u"}, "View source", "Browser")
    Add("cmd+opt+b", {browser: "^+o"}, "Bookmarks manager", "Browser")

    ; ---- ⌃ Control Emacs-style text keys (optional, off in terminals) ----
    Add("ctrl+a", "{Home}", "Start of line", "Emacs")
    Add("ctrl+e", "{End}", "End of line", "Emacs")
    Add("ctrl+f", "{Right}", "Forward one character", "Emacs")
    Add("ctrl+b", "{Left}", "Back one character", "Emacs")
    Add("ctrl+n", "{Down}", "Down one line", "Emacs")
    Add("ctrl+p", "{Up}", "Up one line", "Emacs")
    Add("ctrl+d", "{Delete}", "Delete character to the right", "Emacs")
    Add("ctrl+h", "{Backspace}", "Delete character to the left", "Emacs")
    Add("ctrl+k", "+{End}{Delete}", "Delete to end of line", "Emacs")

    ; ---- Mouse ----
    Add("cmd+lbutton", CmdClick, "⌘-click → Ctrl-click (multi-select, open link in new tab)", "Mouse")

    ; ---- Your own shortcuts from MacKeysForWindows.ini [Custom] ----
    try section := IniRead(INI, "Custom")
    catch
        section := ""
    for line in StrSplit(section, "`n", "`r") {
        line := Trim(line)
        if (line = "" || SubStr(line, 1, 1) = ";")
            continue
        pos := InStr(line, "=")
        if !pos
            continue
        combo  := Trim(SubStr(line, 1, pos - 1))
        action := Trim(SubStr(line, pos + 1))
        spec := (SubStr(action, 1, 4) = "run:") ? RunAction(Trim(SubStr(action, 5))) : action
        Add(combo, spec, "Custom: " action, "Custom")
    }
}

Add(combo, spec, desc, group) {
    ENTRIES.Push({combo: combo, spec: spec, desc: desc, group: group})
}

; A cheat-sheet-only row (nothing is registered for it)
Info(macLabel, physLabel, desc, group) {
    ENTRIES.Push({combo: "", spec: "", desc: desc, group: group, macL: macLabel, physL: physLabel})
}

GroupEnabled(g) {
    switch g {
        case "Option text", "Spaces": return OPT_TEXT
        case "Emacs":        return EMACS
        case "Mouse":        return CMD_CLICK
        case "Finder Enter": return ENTER_RENAME
        case "Dictation":    return VOICE
    }
    return true
}

; =============================================================================
;  Registration
; =============================================================================
RegisterAll() {
    HotIf(ShouldRemap)
    for e in ENTRIES {
        if (e.combo = "" || e.group = "Emacs" || !GroupEnabled(e.group) || InList(StrLower(e.combo), KEEP_NATIVE))
            continue
        Reg(e)
    }
    if VOICE {
        ; Press Control twice = dictation, like macOS
        try Hotkey("~LControl up", DoubleTap)
        try Hotkey("~RControl up", DoubleTap)
        try Hotkey("~CapsLock up", DoubleTap)    ; two taps leave Caps Lock as it was
    }
    if (KEYBOARD = "Apple") {
        ; ⌘Tab = Alt+Tab when ⌘ is the Windows key (in PC mode Alt+Tab already is ⌘Tab)
        try Hotkey("LWin & Tab", "AltTab")
        try Hotkey("RWin & Tab", "AltTab")
    }
    if EMACS {
        HotIf(ShouldRemapEmacs)
        for e in ENTRIES
            if (e.group = "Emacs")
                Reg(e)
    }
    HotIf()
}

Reg(e) {
    info := ParseCombo(e.combo)
    spec := e.spec
    if (IsObject(spec) && !(spec is Func) && !spec.HasOwnProp("default"))
        spec.default := NativeSend(info)
    try Hotkey(info.hk, MakeHandler(spec), "On")
    catch
        FAILED.Push(e.combo)
}

MakeHandler(spec) {
    return (*) => RunSpec(spec)
}

RunSpec(spec) {
    if (spec is String) {
        Send(spec)
        return
    }
    if (spec is Func) {
        spec.Call()
        return
    }
    for ctx in ["terminal", "explorer", "desktop", "browser", "redoShift"] {
        if (spec.HasOwnProp(ctx) && InContext(ctx)) {
            RunSpec(spec.%ctx%)
            return
        }
    }
    RunSpec(spec.default)
}

ParseCombo(combo) {
    parts := StrSplit(StrLower(combo), "+")
    key := parts.Pop()
    m := Map()
    for p in parts
        m[Trim(p)] := true
    mods := (m.Has("ctrl") ? "^" : "") . (m.Has("opt") ? OPT : "") . (m.Has("cmd") ? CMD : "") . (m.Has("shift") ? "+" : "")
    k := KeyName(key)
    return {hk: "$" . mods . k, m: m, key: k}
}

; What the combo would send if we just turned ⌘ into Ctrl
NativeSend(info) {
    m := info.m
    s := (m.Has("cmd") || m.Has("ctrl")) ? "^" : ""
    s .= m.Has("opt") ? "!" : ""
    s .= m.Has("shift") ? "+" : ""
    return s . SendKey(info.key)
}

KeyName(k) => KEYMAP.Has(k) ? KEYMAP[k] : k
SendKey(name) => (StrLen(name) > 1) ? "{" name "}" : name

; =============================================================================
;  Context checks
; =============================================================================
ShouldRemap(*) {
    exe := ActiveExe()
    for x in EXCLUDED
        if (x = exe)
            return false
    return true
}

ShouldRemapEmacs(*) => ShouldRemap() && !IsTerminal()

InContext(ctx) {
    switch ctx {
        case "terminal":  return IsTerminal()
        case "explorer":  return IsExplorer()
        case "desktop":   return IsDesktop()
        case "browser":   return InList(ActiveExe(), BROWSERS)
        case "redoShift": return InList(ActiveExe(), REDO_SHIFT)
    }
    return false
}

ActiveExe() {
    try return WinGetProcessName("A")
    return ""
}

IsTerminal() {
    cls := ""
    try cls := WinGetClass("A")
    return (cls = "ConsoleWindowClass" || cls = "CASCADIA_HOSTING_WINDOW_CLASS" || InList(ActiveExe(), TERMINALS))
}

IsExplorer() => WinActive("ahk_class CabinetWClass") || WinActive("ahk_class ExploreWClass")
IsDesktop()  => WinActive("ahk_class Progman") || WinActive("ahk_class WorkerW")

IsShellWindow(h) {
    try cls := WinGetClass(h)
    catch
        return true
    return (cls = "Progman" || cls = "WorkerW" || cls = "Shell_TrayWnd" || cls = "Shell_SecondaryTrayWnd")
}

IsNormalWindow(h) {
    try {
        if (WinGetTitle(h) = "")
            return false
        if (WinGetExStyle(h) & 0x80)            ; WS_EX_TOOLWINDOW
            return false
        if !(WinGetStyle(h) & 0x10000000)       ; WS_VISIBLE
            return false
        if IsShellWindow(h)
            return false
        cloaked := Buffer(4, 0)                 ; skip hidden UWP / other-desktop windows
        DllCall("dwmapi\DwmGetWindowAttribute", "Ptr", h, "UInt", 14, "Ptr", cloaked, "UInt", 4)
        return NumGet(cloaked, "UInt") = 0
    }
    return false
}

; Visible windows belonging to the same app as hwnd, in z-order (front first)
AppWindows(hwnd) {
    out := []
    if !hwnd
        return out
    try
        exe := WinGetProcessName(hwnd)
    catch
        return out
    if (exe = "ApplicationFrameHost.exe")   ; all Store apps share this process
        return [hwnd]
    for h in WinGetList("ahk_exe " exe)
        if IsNormalWindow(h)
            out.Push(h)
    return out
}

; =============================================================================
;  Actions
; =============================================================================
QuitApp(*) {
    hwnd := WinExist("A")
    if (!hwnd || IsShellWindow(hwnd))
        return                      ; never pop the shutdown dialog from the desktop
    exe := ""
    try exe := WinGetProcessName(hwnd)
    if (exe = "explorer.exe") {     ; Finder can't quit; close just this window
        WinClose(hwnd)
        return
    }
    for h in AppWindows(hwnd)
        try WinClose(h)
}

CloseAppWindows(*) {
    hwnd := WinExist("A")
    if (!hwnd || IsShellWindow(hwnd))
        return
    for h in AppWindows(hwnd)
        try WinClose(h)
}

HideApp(*) {
    hwnd := WinExist("A")
    if (!hwnd || IsShellWindow(hwnd))
        return
    for h in AppWindows(hwnd)
        try WinMinimize(h)
}

HideOthers(*) {
    exe := ActiveExe()
    for h in WinGetList() {
        if !IsNormalWindow(h)
            continue
        try {
            if (WinGetProcessName(h) != exe && WinGetMinMax(h) != -1)
                WinMinimize(h)
        }
    }
}

CycleWindows(reverse) {
    list := []
    for h in AppWindows(WinExist("A"))
        if (WinGetMinMax(h) != -1)
            list.Push(h)
    if (list.Length < 2) {
        Flash("Only one open window of this app")
        return
    }
    if reverse {
        WinMoveBottom(list[1])
        target := list[2]
    } else {
        target := list[list.Length]
    }
    ForceActivate(target)
}

; WinActivate, with a fallback for when Windows refuses to change the foreground window
ForceActivate(hwnd) {
    try WinActivate(hwnd)
    if !WinWaitActive(hwnd, , 0.3) {
        DllCall("SwitchToThisWindow", "Ptr", hwnd, "Int", 1)
        try WinActivate(hwnd)
    }
}

LockPC(*) => DllCall("LockWorkStation")

; Claude.ai in a browser tab (title ends in "Claude"), or the Claude desktop app
IsClaudeWindow() {
    exe := ActiveExe()
    if (exe = "claude.exe")
        return true
    title := ""
    try title := WinGetTitle("A")
    return InList(exe, BROWSERS) && RegExMatch(title, "i)\bClaude\b")
}

; Presses Claude's own microphone (dictation) button using Windows UI Automation.
; Falls back to Windows voice typing if the button can't be found.
ClaudeDictate() {
    hwnd := WinExist("A")
    Loop 2 {                                ; the browser may need a moment to expose the page
        if ClickClaudeMic(hwnd)
            return
        Sleep(300)
    }
    Flash("Couldn't find Claude's mic button, using Windows voice typing")
    Send("#h")
}

ClickClaudeMic(hwnd) {
    static uia := 0
    root := cond := arr := best := 0
    found := false
    try {
        if !uia
            uia := ComObject("{ff48dba4-60ef-4201-aa87-54103eef594e}", "{30cbe57d-d9d0-452a-ab13-7ac5ac4825ee}")
        ComCall(6, uia, "Ptr", hwnd, "Ptr*", &root)                     ; ElementFromHandle
        v := Buffer(24, 0)
        NumPut("UShort", 3, v, 0), NumPut("Int", 50000, v, 8)              ; VT_I4, UIA_ButtonControlTypeId
        ComCall(23, uia, "Int", 30003, "Ptr", v, "Ptr*", &cond)          ; CreatePropertyCondition(ControlType)
        ComCall(6, root, "Int", 4, "Ptr", cond, "Ptr*", &arr)            ; FindAll(TreeScope_Descendants)
        ComCall(3, arr, "Int*", &n := 0)                                 ; Length
        bestScore := 0
        Loop n {
            el := 0
            ComCall(4, arr, "Int", A_Index - 1, "Ptr*", &el)             ; GetElement
            bstr := 0
            ComCall(23, el, "Ptr*", &bstr)                               ; get_CurrentName
            name := bstr ? StrGet(bstr) : ""
            if bstr
                DllCall("OleAut32\SysFreeString", "Ptr", bstr)
            score := MicScore(name)
            if (score > bestScore) {
                if best
                    ObjRelease(best)
                best := el, bestScore := score
            } else {
                ObjRelease(el)
            }
        }
        if best {
            pat := 0
            ComCall(16, best, "Int", 10000, "Ptr*", &pat)                ; GetCurrentPattern(Invoke)
            if pat {
                ComCall(3, pat)                                          ; Invoke = click
                ObjRelease(pat)
                found := true
            }
        }
    }
    for p in [best, arr, cond, root]
        if p
            ObjRelease(p)
    return found
}

; How likely a button's accessible name is Claude's dictation (not voice mode) button
MicScore(name) {
    if (name = "" || InStr(name, "voice mode") || InStr(name, "settings"))
        return 0
    if (name = "Dictate")                  ; Claude.ai's label for its mic button
        return 4
    if InStr(name, "dictat")               ; e.g. "Stop dictating" while it's listening
        return 3
    if (InStr(name, "microphone") || InStr(name, "speech to text"))
        return 2
    if (InStr(name, "record") || InStr(name, "voice"))
        return 1
    return 0
}


; Two quick taps of Caps Lock or Control (no other key in between) start dictation:
; Claude's own mic on Claude.ai / the Claude app, Windows voice typing everywhere else.
DoubleTap(hk) {
    static last := Map()
    key := InStr(hk, "CapsLock") ? "CapsLock" : InStr(hk, "LControl") ? "LControl" : "RControl"
    if (A_PriorKey != key) {        ; key was used in a shortcut like Ctrl+C: not a tap
        last[key] := 0
        return
    }
    prev := last.Has(key) ? last[key] : 0
    if (prev && A_TickCount - prev < 400) {
        last[key] := 0
        if IsClaudeWindow()
            ClaudeDictate()
        else
            Send("#h")
    } else {
        last[key] := A_TickCount
    }
}

LogOut(confirm) {
    if (confirm && MsgBox("Are you sure you want to log out now?", "Log Out", "OKCancel Icon?") != "OK")
        return
    Shutdown(0)
}

EmptyBin(confirm) {
    ; SHERB_NOCONFIRMATION | SHERB_NOPROGRESSUI | SHERB_NOSOUND = 7
    DllCall("shell32\SHEmptyRecycleBinW", "Ptr", 0, "Ptr", 0, "UInt", confirm ? 0 : 7)
}

ToggleHidden(*) {
    key := "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced"
    try cur := RegRead(key, "Hidden")
    catch
        cur := 2
    RegWrite(cur = 1 ? 2 : 1, "REG_DWORD", key, "Hidden")
    DllCall("shell32\SHChangeNotify", "Int", 0x08000000, "UInt", 0, "Ptr", 0, "Ptr", 0)
    Send("{F5}")
    Flash(cur = 1 ? "Hidden files: hidden" : "Hidden files: shown")
}

ToggleTaskbar(*) {
    ; APPBARDATA: cbSize, hWnd, uCallbackMessage, uEdge, rc, lParam
    size := A_PtrSize = 8 ? 48 : 36
    lParamOffset := A_PtrSize = 8 ? 40 : 32
    abd := Buffer(size, 0)
    NumPut("UInt", size, abd, 0)
    NumPut("Ptr", WinExist("ahk_class Shell_TrayWnd"), abd, A_PtrSize = 8 ? 8 : 4)
    state := DllCall("shell32\SHAppBarMessage", "UInt", 4, "Ptr", abd, "UPtr")     ; ABM_GETSTATE
    newState := (state & 1) ? (state & ~1) : (state | 1)                            ; ABS_AUTOHIDE
    NumPut("Ptr", newState, abd, lParamOffset)
    DllCall("shell32\SHAppBarMessage", "UInt", 10, "Ptr", abd, "UPtr")              ; ABM_SETSTATE
    Flash((newState & 1) ? "Taskbar: auto-hide on" : "Taskbar: always shown")
}

Duplicate(*) {
    Send("^c")
    Sleep(150)
    Send("^v")
}

FinderEnter(*) {
    cls := ""
    try cls := ControlGetClassNN(ControlGetFocus("A"))
    Send(InStr(cls, "DirectUIHWND") ? "{F2}" : "{Enter}")   ; only in the file list, never the address bar
}

CmdClick(*) {
    try {
        Send("{Ctrl down}{LButton down}")
        KeyWait("LButton", "T10")
    } finally {
        Send("{LButton up}{Ctrl up}")
    }
}

; Finder "Go" shortcuts: navigate the current Explorer window, or open one from the desktop
Go(path) {
    return {explorer: (*) => NavigateTo(path), desktop: (*) => NavigateTo(path)}
}

NavigateTo(path) {
    if (path = "onedrive")
        path := EnvGet("OneDrive") != "" ? EnvGet("OneDrive") : EnvGet("USERPROFILE")
    if IsExplorer() {
        Send("^l")
        Sleep(60)
        SendText(path)
        Send("{Enter}")
    } else {
        TryRun('explorer.exe "' path '"')
    }
}

RunAction(target) {
    return (*) => TryRun(target)
}

TryRun(target) {
    try Run(target)
    catch as err
        Flash("Couldn't run: " target)
}

; A modifier is "stuck" when Windows thinks it is down but you are not holding it.
; Only acts when no modifier or mouse button is physically held, so it never
; interferes with a shortcut, the Alt+Tab switcher, or a ⌘-click drag.
FixStuckKeys(*) {
    static mods := ["LWin", "RWin", "LCtrl", "RCtrl", "LAlt", "RAlt", "LShift", "RShift"]
    for k in mods
        if GetKeyState(k, "P")
            return
    if GetKeyState("LButton", "P")
        return
    for k in mods
        if GetKeyState(k)
            Send("{Blind}{vkE8}{" k " up}")   ; vkE8 stops a lone Win/Alt release opening Start or menus
}

ReleaseAllKeys(*) {
    Send("{vkE8}{LWin up}{RWin up}{LCtrl up}{RCtrl up}{LAlt up}{RAlt up}{LShift up}{RShift up}{LButton up}")
    Flash("All keys released")
}

Flash(text) {
    ToolTip(text)
    SetTimer(() => ToolTip(), -1500)
}

; =============================================================================
;  Tray menu & settings
; =============================================================================
BuildTrayMenu() {
    tm := A_TrayMenu
    tm.Delete()
    title := APP_NAME " " APP_VERSION
    tm.Add(title, (*) => 0)
    tm.Disable(title)
    tm.Add()
    tm.Add(ENABLED_ITEM, ToggleEnabled)
    tm.Check(ENABLED_ITEM)

    kb := Menu()
    pcItem    := "Alt key   (Win acts as ⌥ Option)"
    appleItem := "Windows key / Apple ⌘ key   (Alt acts as ⌥ Option)"
    kb.Add(pcItem, (*) => SetKeyboard("PC"))
    kb.Add(appleItem, (*) => SetKeyboard("Apple"))
    kb.Check(KEYBOARD = "Apple" ? appleItem : pcItem)
    tm.Add("⌘ Command key", kb)

    op := Menu()
    AddToggle(op, "⌥ Option + arrows/Backspace move by word (+ Ctrl+arrows = Spaces)", "OptionTextNav", OPT_TEXT)
    AddToggle(op, "⌃ Control + A/E/F/B/N/P/D/H/K Emacs text keys", "EmacsKeys", EMACS)
    AddToggle(op, "⌘-click = Ctrl-click", "CmdClick", CMD_CLICK)
    AddToggle(op, "Enter renames files in File Explorer (like Finder)", "EnterRenames", ENTER_RENAME)
    AddToggle(op, "Press Caps Lock or Control twice for dictation", "DoubleCtrlDictation", VOICE)
    tm.Add("Options", op)

    tm.Add()
    tm.Add("Shortcut cheat sheet", ShowCheatSheet)
    tm.Add("Release stuck keys", ReleaseAllKeys)
    tm.Add("Start with Windows", ToggleStartup)
    if FileExist(STARTUP_LNK)
        tm.Check("Start with Windows")
    tm.Add("Edit settings file…", (*) => TryRun('notepad.exe "' INI '"'))
    tm.Add("Reload", (*) => Reload())
    tm.Add()
    tm.Add("Exit", (*) => ExitApp())
    tm.Default := "Shortcut cheat sheet"
    A_IconTip := APP_NAME " — ⌘ Command = " (KEYBOARD = "Apple" ? "Windows key" : "Alt")
}

AddToggle(m, label, iniKey, state) {
    m.Add(label, (*) => (IniWrite(state ? 0 : 1, INI, "General", iniKey), Reload()))
    if state
        m.Check(label)
}

SetKeyboard(kb) {
    IniWrite(kb, INI, "General", "Keyboard")
    IniWrite(kb = "Apple" ? 1 : 0, INI, "General", "OptionTextNav")
    Reload()
}

ToggleEnabled(*) {
    Suspend(-1)
    if A_IsSuspended {
        A_TrayMenu.Uncheck(ENABLED_ITEM)
        Flash(APP_NAME " paused")
    } else {
        A_TrayMenu.Check(ENABLED_ITEM)
        Flash(APP_NAME " on")
    }
}

ToggleStartup(*) {
    if FileExist(STARTUP_LNK) {
        FileDelete(STARTUP_LNK)
        A_TrayMenu.Uncheck("Start with Windows")
        return
    }
    if A_IsCompiled
        FileCreateShortcut(A_ScriptFullPath, STARTUP_LNK, A_ScriptDir)
    else
        FileCreateShortcut(A_AhkPath, STARTUP_LNK, A_ScriptDir, '"' A_ScriptFullPath '"')
    A_TrayMenu.Check("Start with Windows")
}

EnsureIni() {
    if FileExist(INI)
        return false
    apple := AskKeyboard()
    text := "
(
; MacKeysForWindows settings. Use the tray menu, or edit this file and choose Reload.

[General]
; PC = Alt is Command and Win is Option.  Apple = Win (⌘) is Command and Alt (⌥) is Option.
Keyboard=__KB__
; 1 = Option+arrows/Backspace move by word, Ctrl+Up = Task View, Ctrl+Left/Right = switch desktops
OptionTextNav=__OPT__
; 1 = Ctrl+A/E/F/B/N/P/D/H/K behave like macOS text fields (not in terminals)
EmacsKeys=0
; 1 = Command-click acts as Ctrl-click
CmdClick=1
; 1 = Enter renames the selected file in File Explorer, like Finder (open with Command+Down)
EnterRenames=0
; 1 = press Caps Lock or Control twice for dictation (Claude's mic on Claude.ai, Windows voice typing elsewhere)
DoubleCtrlDictation=1

[Exclude]
; Apps where MacKeysForWindows stays out of the way (exe names, comma separated).
Processes=mstsc.exe,vmconnect.exe,vncviewer.exe,parsecd.exe,Moonlight.exe,VirtualBoxVM.exe,vmware.exe
; Shortcuts MacKeys leaves alone so Windows handles them (comma separated, same names as [Custom]).
; cmd+shift+s keeps Win+Shift+S as the Windows screenshot tool when the Windows key is Command.
Shortcuts=cmd+shift+s

[Custom]
; Your own shortcuts. Left side: cmd / opt / ctrl / shift joined with + and a key.
; Right side: AutoHotkey Send keys (^ = Ctrl, ! = Alt, + = Shift, # = Win) or run:<program>.
; Use equals and minus for the = and - keys. Custom lines override the built-in ones.
; cmd+shift+e=^+e
; cmd+opt+t=run:wt.exe
)"
    text := StrReplace(text, "__KB__", apple ? "Apple" : "PC")
    text := StrReplace(text, "__OPT__", apple ? "1" : "0")
    FileAppend(text, INI, "UTF-16")
    return true
}

; First-run question with plain-language buttons. Returns true for an Apple keyboard.
AskKeyboard() {
    state := {kb: "Apple"}
    g := Gui("+AlwaysOnTop -MinimizeBox", "Welcome to " APP_NAME)
    g.SetFont("s12 bold", "Segoe UI")
    g.AddText("w440", "Which key do you want to use as the Mac ⌘ Command key?")
    g.SetFont("s10 norm")
    pc := g.AddButton("w440 h64", "Alt key`nAlt sits where ⌘ is on a Mac, next to the space bar. Windows key then acts as ⌥ Option")
    mac := g.AddButton("w440 h80 Default", "Windows key  (recommended)`nSame as using a Windows keyboard on a Mac.`nOn an Apple keyboard this is the ⌘ key. Alt acts as ⌥ Option")
    g.SetFont("s9 cGray")
    g.AddText("w440", "Not sure? Choose Windows key. You can switch any time: tray icon → ⌘ Command key.")
    pc.OnEvent("Click", (*) => (state.kb := "PC", g.Destroy()))
    mac.OnEvent("Click", (*) => (state.kb := "Apple", g.Destroy()))
    g.OnEvent("Close", (*) => g.Destroy())
    hwnd := g.Hwnd
    g.Show()
    WinWaitClose("ahk_id " hwnd)
    return state.kb = "Apple"
}

; =============================================================================
;  Cheat sheet window
; =============================================================================
ShowCheatSheet(*) {
    static win := 0
    if win {
        win.Show()
        return
    }
    win := Gui("+Resize +MinSize600x300", APP_NAME " — Mac shortcuts on this PC")
    win.SetFont("s10", "Segoe UI")
    win.AddText("xm", "Search:")
    search := win.AddEdit("x+8 yp-3 w320")
    mode := (KEYBOARD = "Apple") ? "⌘ Command = Windows key,  ⌥ Option = Alt" : "⌘ Command = Alt,  ⌥ Option = Windows key"
    win.AddText("x+16 yp+3 cGray", mode)
    lv := win.AddListView("xm w900 h560 Grid", ["Mac", "Press on this PC", "What it does", "Group"])
    FillCheatSheet(lv, "")
    search.OnEvent("Change", (ctl, *) => FillCheatSheet(lv, ctl.Value))
    win.OnEvent("Size", (g, minMax, w, h) => (minMax = -1) ? 0 : lv.Move(, , w - 20, h - 50))
    win.OnEvent("Close", (g) => g.Hide())
    win.OnEvent("Escape", (g) => g.Hide())
    win.Show()
}

FillCheatSheet(lv, filter) {
    lv.Opt("-Redraw")
    lv.Delete()
    for e in ENTRIES {
        if (e.desc = "" || !GroupEnabled(e.group))
            continue
        mac  := e.HasOwnProp("macL")  ? e.macL  : MacLabel(e.combo)
        phys := e.HasOwnProp("physL") ? e.physL : PhysLabel(e.combo)
        if (filter != "" && !InStr(mac " " phys " " e.desc " " e.group, filter))
            continue
        lv.Add(, mac, phys, e.desc, e.group)
    }
    lv.ModifyCol(1, 150)
    lv.ModifyCol(2, 190)
    lv.ModifyCol(3, 460)
    lv.ModifyCol(4, 90)
    lv.Opt("+Redraw")
}

MacLabel(combo) {
    parts := StrSplit(StrLower(combo), "+")
    key := parts.Pop()
    has := Map()
    for p in parts
        has[p] := true
    s := ""
    for pair in [["ctrl", "⌃"], ["opt", "⌥"], ["shift", "⇧"], ["cmd", "⌘"]]
        if has.Has(pair[1])
            s .= pair[2]
    return s . KeyLabel(key)
}

PhysLabel(combo) {
    parts := StrSplit(StrLower(combo), "+")
    key := parts.Pop()
    has := Map()
    for p in parts
        has[p] := true
    out := []
    for mod in ["ctrl", "opt", "cmd", "shift"]
        if has.Has(mod)
            out.Push(PHYS[mod])
    out.Push(KeyLabel(key))
    return Join(out, " + ")
}

KeyLabel(k) {
    static labels := Map("left", "←", "right", "→", "up", "↑", "down", "↓",
        "backspace", "Backspace", "delete", "Delete", "esc", "Esc", "space", "Space",
        "tab", "Tab", "enter", "Enter", "f3", "F3", "lbutton", "Click", "backtick", "``",
        "numpadadd", "Numpad +", "numpadsub", "Numpad −")
    return labels.Has(k) ? labels[k] : StrUpper(k)
}

; =============================================================================
;  Helpers
; =============================================================================
ParseList(s) {
    out := []
    for item in StrSplit(s, ",")
        if (Trim(item) != "")
            out.Push(Trim(item))
    return out
}

InList(v, arr) {
    for x in arr
        if (x = v)
            return true
    return false
}

Join(arr, sep) {
    s := ""
    for i, v in arr
        s .= (i > 1 ? sep : "") . v
    return s
}

; Pause / resume everything (works even while paused)
#SuspendExempt
^!+m::ToggleEnabled()
#SuspendExempt False
