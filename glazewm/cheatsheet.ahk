#Requires AutoHotkey v2.0
#SingleInstance Off
#NoTrayIcon
; Bảng tra phím GlazeWM. Mở bằng: phím chủ rồi ?
; Đóng bằng Esc, click chuột, hoặc chuyển sang cửa sổ khác.
; Script này không đăng ký hotkey toàn cục nên không tranh phím với GlazeWM.

TITLE := "glazewm-cheatsheet"
PREFIX := "Caps Lock"

if WinExist(TITLE) {          ; đang mở thì đóng lại
    WinClose(TITLE)
    ExitApp
}

left := [
    ["CỬA SỔ", ""],
    ["h j k l", "Chuyển focus"],
    ["H J K L", "Dời cửa sổ (Shift)"],
    ["%", "Chia trái/phải + terminal"],
    ['"', "Chia trên/dưới + terminal"],
    ["c", "Mở terminal mới"],
    ["Space", "Đổi hướng chia"],
    ["a", "Xếp ô / gỡ ra float"],
    ["z", "Zoom toàn màn hình"],
    ["q", "Đóng cửa sổ"],
    ["d", "Thu nhỏ"],
    ["o", "Xoay focus"]
]
right := [
    ["WORKSPACE", ""],
    ["1 - 5", "Workspace của màn hình này"],
    [". rồi 1 - 5", "Gửi cửa sổ sang workspace"],
    ["]  /  [", "Kế / trước, cùng màn hình"],
    ["Tab", "Workspace vừa dùng"],
    ["MÀN HÌNH (trái / phải)", ""],
    ["`;  /  '", "Focus màn hình"],
    ["<  /  >", "Đưa cửa sổ sang"],
    ["HỆ THỐNG", ""],
    ["R", "Đổi kích thước (h j k l)"],
    ["C", "Nạp lại config"],
    ["W", "Vẽ lại cửa sổ"],
    ["E", "Thoát GlazeWM"],
    ["Esc", "Hủy phím chủ"]
]

apps := [
    ["ỨNG DỤNG", ""],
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

activeWin := WinExist("A")     ; lấy trước khi bảng này nhận focus

g := Gui("-Caption +AlwaysOnTop +ToolWindow +Border", TITLE)
g.BackColor := "1E1E2E"
g.MarginX := 28, g.MarginY := 22
g.SetFont("s15 cFFFFFF w600", "Segoe UI")
g.Add("Text", "x28 y22 w700", "Phím chủ:  " PREFIX "   (bấm, nhả, rồi bấm phím lệnh)")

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
g.Add("Text", "x28 y500 w900", "Tạm dừng / chạy tiếp GlazeWM: Alt + Shift + P        Chữ hoa: Shift + Caps Lock        Đóng: Esc")

g.OnEvent("Escape", (*) => ExitApp())
g.OnEvent("Close", (*) => ExitApp())
OnMessage(0x0201, (*) => ExitApp())   ; click chuột trái
g.Show("AutoSize Hide")
CenterOn(g.Hwnd, activeWin)
g.Show("NA")
WinActivate(g.Hwnd)
if WinWaitActive(g.Hwnd, , 1)
    SetTimer(() => WinActive(g.Hwnd) ? 0 : ExitApp(), 200)

; Đặt bảng vào giữa màn hình đang chứa cửa sổ hiện hành (không có thì theo chuột).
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
