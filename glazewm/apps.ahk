#Requires AutoHotkey v2.0
#SingleInstance Off
#NoTrayIcon
; Mở / chuyển ứng dụng cho GlazeWM. Cách gọi: apps.ahk <tên>
;   - Chưa mở            -> mở ứng dụng
;   - Đang mở            -> chuyển tới cửa sổ dùng gần nhất, kể cả ở workspace khác
;   - Đang ở ứng dụng đó -> chuyển sang cửa sổ kế tiếp của nó
; Script chạy xong là thoát và không đăng ký hotkey, nên không tranh phím.
;
; Thêm ứng dụng: thêm một dòng ở đây, rồi gán phím trong config.yaml.
;   "tên", [lệnh mở, tên tiến trình, tên tiến trình khác...]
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
    MsgBox('Không có ứng dụng "' name '" trong apps.ahk.', "GlazeWM apps", "Icon!")
    ExitApp
}
app := APPS[name]

wins := AppWindows(app)
if (wins.Length = 0) {
    try Run(app[1])
    catch
        MsgBox("Không mở được: " app[1], "GlazeWM apps", "Icon!")
    ExitApp
}

active := WinExist("A")
isActive := false
for hwnd in wins
    if (hwnd = active)
        isActive := true

; Chưa ở ứng dụng đó: lấy cửa sổ trên cùng, tức là dùng gần nhất.
; Đang ở ứng dụng đó: đi vòng theo hwnd, vì thứ tự này không đổi khi focus đổi.
target := isActive ? NextWindow(wins, active) : wins[1]
if (target != active)
    WinActivate(target)
ExitApp

; Các cửa sổ chính của ứng dụng, từ trên xuống dưới.
AppWindows(app) {
    ; GlazeWM ẩn cửa sổ ở workspace khác bằng cloak, AHK coi đó là cửa sổ ẩn.
    DetectHiddenWindows(true)
    found := []
    for hwnd in WinGetList() {
        try {
            if !(WinGetStyle(hwnd) & 0x10000000)        ; WS_VISIBLE
                continue
            if (WinGetExStyle(hwnd) & 0x80)             ; WS_EX_TOOLWINDOW
                continue
            if DllCall("GetWindow", "ptr", hwnd, "uint", 4, "ptr")  ; có cửa sổ cha
                continue
            if (WinGetTitle(hwnd) = "")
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
