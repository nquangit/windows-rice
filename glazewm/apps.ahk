#Requires AutoHotkey v2.0
#SingleInstance Off
#NoTrayIcon
; Open or switch to an app for GlazeWM. Usage: apps.ahk <name>
;   - Not running     -> start it
;   - Running         -> go to its most recent window, even on another workspace
;   - Already in it   -> go to its next window
; The script exits when done and registers no hotkeys, so it never competes for keys.
;
; To add an app: add a line here, then bind a key in config.yaml.
;   "name", [command, process name, other process names...]
local_ := EnvGet("LOCALAPPDATA")
APPS := Map(
    "burp",     [local_ "\Programs\BurpSuite\BurpSuite.exe", "BurpSuite.exe"],
    "code",     ["Code.exe", "Code.exe"],
    "terminal", ["wt.exe", "WindowsTerminal.exe"],
    "whatsapp", ["whatsapp:", "WhatsApp.Root.exe", "WhatsApp.exe"],
    "taskmgr",  ["taskmgr.exe", "Taskmgr.exe"],
    "rdp",      ["mstsc.exe", "mstsc.exe"],
    "firefox",  ["firefox.exe", "firefox.exe"],
    "teams",    ["msteams:", "ms-teams.exe"],
    "viber",    [local_ "\Viber\Viber.exe", "Viber.exe"],
    "keepass",  ["KeePassXC.exe", "KeePassXC.exe"],
    "excel",    ["excel.exe", "EXCEL.EXE"],
)

name := A_Args.Length ? A_Args[1] : ""
if !APPS.Has(name) {
    MsgBox('There is no app "' name '" in apps.ahk.', "GlazeWM apps", "Icon!")
    ExitApp
}
app := APPS[name]

wins := AppWindows(app)
if (wins.Length = 0) {
    try Run(app[1])
    catch
        MsgBox("Could not open: " app[1], "GlazeWM apps", "Icon!")
    ExitApp
}

active := WinExist("A")
isActive := false
for hwnd in wins
    if (hwnd = active)
        isActive := true

; Not in the app: take the topmost window, which is the most recent one.
; Already in it: cycle by hwnd, because that order does not change with focus.
target := isActive ? NextWindow(wins, active) : wins[1]
if (target != active)
    WinActivate(target)
ExitApp

; The app's main windows, from top to bottom.
AppWindows(app) {
    ; GlazeWM cloaks windows on other workspaces, and AHK treats those as hidden.
    DetectHiddenWindows(true)
    found := []
    for hwnd in WinGetList() {
        try {
            if !(WinGetStyle(hwnd) & 0x10000000)        ; WS_VISIBLE
                continue
            if (WinGetExStyle(hwnd) & 0x80)             ; WS_EX_TOOLWINDOW
                continue
            if DllCall("GetWindow", "ptr", hwnd, "uint", 4, "ptr")  ; has an owner window
                continue
            title := WinGetTitle(hwnd)
            if (title = "" || title = "glazewm-popup")    ; the popup terminal has its own key
                continue
            exe := WinGetProcessName(hwnd)
            loop app.Length - 1
                if (exe = app[A_Index + 1]) {
                    found.Push(hwnd)
                    break
                }
        }
    }
    return found
}

NextWindow(wins, active) {
    next := 0, first := 0
    for hwnd in wins {
        if (!first || hwnd < first)
            first := hwnd
        if (hwnd > active && (!next || hwnd < next))
            next := hwnd
    }
    return next ? next : first
}
