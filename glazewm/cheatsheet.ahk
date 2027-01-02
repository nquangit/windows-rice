#Requires AutoHotkey v2.0
#SingleInstance Off
#NoTrayIcon
; GlazeWM shortcut sheet. Open with: prefix then ?
; Close with Esc, a click, or by switching to another window.
; It registers no global hotkeys, so it never competes with GlazeWM for keys.

TITLE := "glazewm-cheatsheet"
PREFIX := "Caps Lock"

SetTitleMatchMode(3)           ; the exact title, not any window that mentions it
if WinExist(TITLE " ahk_class AutoHotkeyGUI") {          ; already open: close it
    WinClose()
    ExitApp
}

left := [
    ["WINDOWS", ""],
    ["h j k l", "Move focus"],
    ["H J K L", "Move window (Shift)"],
    ["%", "Split left/right + terminal"],
    ['"', "Split top/bottom + terminal"],
    ["c", "New terminal"],
    ["``", "Popup terminal"],
    ["/", "Find window by name"],
    ["Space", "Switch columns / rows"],
    ["Shift+Space", "Split direction, next window"],
    ["a", "Toggle tiling / floating"],
    ["z", "Zoom to fullscreen"],
    ["Shift+Q", "Close window"],
    ["d", "Minimize"],
    ["o", "Cycle focus"]
]
right := [
    ["WORKSPACE", ""],
    ["1 - 9", "Workspace on this monitor"],
    [". then 1 - 9", "Send window to workspace"],
    ["]  /  [", "Next / previous, same monitor"],
    ["Tab", "Last workspace"],
    ["MONITOR (left / right)", ""],
    ["`;  /  '", "Focus monitor"],
    ["<  /  >", "Send window there"],
    ["SYSTEM", ""],
    ["R", "Resize (h j k l)"],
    ["C", "Reload config"],
    ["W", "Redraw windows"],
    ["E", "Exit GlazeWM"],
    ["Esc", "Cancel prefix"]
]

apps := [
    ["APPS", ""],
    ["v", "VS Code"],
    ["t", "Terminal"],
    ["f", "Firefox"],
    ["m", "Teams"],
    ["w", "WhatsApp"],
    ["i", "Viber"],
    ["s", "Excel"],
    ["b", "Burp Suite"],
    ["r", "Remote Desktop"],
    ["e", "File Explorer"],
    ["p", "KeePassXC"],
    ["x", "Task Manager"]
]

activeWin := WinExist("A")     ; read before this sheet takes focus

g := Gui("-Caption +AlwaysOnTop +ToolWindow +Border", TITLE)
g.BackColor := "1E1E2E"
g.MarginX := 28, g.MarginY := 22
g.SetFont("s15 cFFFFFF w600", "Segoe UI")
g.Add("Text", "x28 y22 w700", "Prefix:  " PREFIX "   (press, release, then press a key)")

AddColumn(rows, x, keyW := 120) {
    y := 72
    for r in rows {
        if (r[2] = "") {
            g.SetFont("s10 c8DBCFF w700", "Segoe UI")
            g.Add("Text", Format("x{} y{} w340", x, y + 4), r[1])
        } else {
            g.SetFont("s11 cF9E2AF w600", "Consolas")
            g.Add("Text", Format("x{} y{} w{}", x, y, keyW - 5), r[1])
            g.SetFont("s11 cDDDDDD w400", "Segoe UI")
            g.Add("Text", Format("x{} y{} w{}", x + keyW, y - 1, keyW = 120 ? 235 : 170), r[2])
        }
        y += 28
    }
}
AddColumn(left, 28)
AddColumn(right, 400)
AddColumn(apps, 785, 45)

g.SetFont("s10 c9399B2 w400", "Segoe UI")
g.Add("Text", "x28 y500 w900", "Pause / resume GlazeWM: Alt + Shift + P        Capitals: Shift + Caps Lock        Close: Esc")

g.OnEvent("Escape", (*) => ExitApp())
g.OnEvent("Close", (*) => ExitApp())
OnMessage(0x0201, (*) => ExitApp())   ; left click
g.Show("AutoSize Hide")
CenterOn(g.Hwnd, activeWin)
g.Show("NA")
WinActivate(g.Hwnd)
if WinWaitActive(g.Hwnd, , 1)
    SetTimer(() => WinActive(g.Hwnd) ? 0 : ExitApp(), 200)

; Center the sheet on the monitor of the active window (or of the mouse if there is none).
CenterOn(hwnd, refWin) {
    try WinGetPos(&x, &y, &w, &h, refWin)
    catch {
        CoordMode("Mouse", "Screen")
        MouseGetPos(&x, &y), w := 0, h := 0
    }
    cx := x + w // 2, cy := y + h // 2
    MonitorGetWorkArea(MonitorGetPrimary(), &L, &T, &R, &B)
    loop MonitorGetCount() {
        MonitorGet(A_Index, &ml, &mt, &mr, &mb)
        if (cx >= ml && cx < mr && cy >= mt && cy < mb)
            MonitorGetWorkArea(A_Index, &L, &T, &R, &B)
    }
    DetectHiddenWindows(true)
    WinGetPos(, , &gw, &gh, hwnd)
    WinMove(L + (R - L - gw) // 2, T + (B - T - gh) // 2, , , hwnd)
    DetectHiddenWindows(false)
}
