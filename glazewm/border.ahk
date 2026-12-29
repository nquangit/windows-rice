; Colored border around the active window, for Windows 10 (loaded by bar.ahk).
; GlazeWM has its own border, but only on Windows 11; there this file does nothing.
;   Blue: normal        Yellow: prefix pressed, waiting for a key
; The border is 4 thin strips just outside the window, and clicks pass through. It
; hides while the window moves. Maximized and fullscreen windows have no border.

BORDER := 2                                  ; thickness (pixels), 0 = off
BORDER_DELAY := 120                          ; how long (ms) the window must rest before it shows again
BORDER_COLOR := "8DBCFF", BORDER_WAIT := "F9E2AF"

edges := [], target := 0, targetHooks := [], borderKey := "", moving := false
borderProc := CallbackCreate(OnWinEvent, , 7)

BorderStart() {
    if (BORDER <= 0 || VerCompare(A_OSVersion, "10.0.22000") >= 0)
        return
    loop 4 {
        g := Gui("-Caption +ToolWindow -DPIScale +E0x80000 +E0x20 +E0x08000000", TITLE)
        g.BackColor := BORDER_COLOR
        g.Show("Hide w10 h10")
        DllCall("SetLayeredWindowAttributes", "ptr", g.Hwnd, "uint", 0, "uchar", 255, "uint", 2)
        edges.Push(g)
    }
    Hook(3, 3)                               ; active window changed
    BorderTrack()
}

Hook(first, last, pid := 0, tid := 0) => DllCall("SetWinEventHook", "uint", first, "uint", last
    , "ptr", 0, "ptr", borderProc, "uint", pid, "uint", tid, "uint", 2, "ptr")

OnWinEvent(hook, event, hwnd, idObject, idChild, thread, time) {
    if (event = 3)
        BorderTrack(), SetTimer(BorderTrack, -80)      ; second pass: once the window order has settled
    else if (hwnd = target && idObject = 0)
        event = 0x800B ? BorderMoved() : BorderPlace()
}

; Find the active window and watch only that one, not the whole system.
BorderTrack() {
    Critical                                 ; two threads placing the border at once would leave it misplaced
    global target, targetHooks, borderKey
    if !edges.Length
        return
    hwnd := DllCall("GetForegroundWindow", "ptr")
    if !HasFrame(hwnd)
        hwnd := 0
    if (hwnd != target) {
        for h in targetHooks
            DllCall("UnhookWinEvent", "ptr", h)
        targetHooks := [], target := hwnd
        if target {
            tid := DllCall("GetWindowThreadProcessId", "ptr", target, "uint*", &pid := 0, "uint")
            ; Closed/shown/hidden, moved/resized, hidden by GlazeWM on a workspace change.
            for r in [[0x8001, 0x8003], [0x800B, 0x800B], [0x8017, 0x8018]]
                targetHooks.Push(Hook(r[1], r[2], pid, tid))
        }
    }
    borderKey := ""
    BorderPlace()
}

BorderCheck() => DllCall("GetForegroundWindow", "ptr") = target ? BorderMoved() : BorderTrack()

; The window moved: hide the border now, and restart the show timer on every move.
BorderMoved() {
    Critical
    global moving, borderKey
    static rc := Buffer(16)
    if !moving {
        if (borderKey = "hidden")
            return BorderPlace()
        DllCall("dwmapi\DwmGetWindowAttribute", "ptr", target, "uint", 9, "ptr", rc, "uint", 16)
        if (borderKey = RectKey(rc))
            return
        moving := true, borderKey := "hidden"
        for g in edges
            DllCall("ShowWindow", "ptr", g.Hwnd, "int", 0)
    }
    SetTimer(BorderPlace, -BORDER_DELAY)
}

RectKey(rc) => NumGet(rc, 0, "int") "," NumGet(rc, 4, "int") "," NumGet(rc, 8, "int") "," NumGet(rc, 12, "int")

; Real windows only (with a frame): no desktop, taskbar, menus or popups.
HasFrame(hwnd) {
    if !hwnd
        return false
    style := DllCall("GetWindowLongPtr", "ptr", hwnd, "int", -16, "ptr")
    exStyle := DllCall("GetWindowLongPtr", "ptr", hwnd, "int", -20, "ptr")
    return ((style & 0xC00000) = 0xC00000 || style & 0x40000) && !(exStyle & 0x80)
}

BorderPlace() {
    Critical
    global borderKey, moving := false
    static rc := Buffer(16), info := Buffer(40)
    show := target && DllCall("IsWindowVisible", "ptr", target) && !DllCall("IsIconic", "ptr", target)
        && !DllCall("IsZoomed", "ptr", target)
    if show {
        DllCall("dwmapi\DwmGetWindowAttribute", "ptr", target, "uint", 14, "uint*", &cloaked := 0, "uint", 4)
        show := !cloaked && !DllCall("dwmapi\DwmGetWindowAttribute", "ptr", target, "uint", 9, "ptr", rc, "uint", 16)
    }
    if !show {
        if (borderKey != "hidden")
            for g in edges
                DllCall("ShowWindow", "ptr", g.Hwnd, "int", 0)
        borderKey := "hidden"
        return
    }
    l := NumGet(rc, 0, "int"), t := NumGet(rc, 4, "int"), r := NumGet(rc, 8, "int"), b := NumGet(rc, 12, "int")
    key := RectKey(rc)
    if (key = borderKey)
        return
    borderKey := key
    ; Skip sides that touch the monitor edge, so they do not spill onto the next monitor.
    NumPut("uint", 40, info)
    DllCall("GetMonitorInfo", "ptr", DllCall("MonitorFromWindow", "ptr", target, "uint", 2, "ptr"), "ptr", info)
    dl := Abs(l - NumGet(info, 4, "int")) < BORDER ? 0 : BORDER
    dt := Abs(t - NumGet(info, 8, "int")) < BORDER ? 0 : BORDER
    dr := Abs(r - NumGet(info, 12, "int")) < BORDER ? 0 : BORDER
    db := Abs(b - NumGet(info, 16, "int")) < BORDER ? 0 : BORDER
    for i, e in [[l - dl, t - dt, r - l + dl + dr, dt], [l - dl, b, r - l + dl + dr, db], [l - dl, t, dl, b - t], [r, t, dr, b - t]] {
        if (e[3] > 0 && e[4] > 0)            ; just below the window, so the app's menus are not covered
            DllCall("SetWindowPos", "ptr", edges[i].Hwnd, "ptr", target
                , "int", e[1], "int", e[2], "int", e[3], "int", e[4], "uint", 0x250)
        else
            DllCall("ShowWindow", "ptr", edges[i].Hwnd, "int", 0)
    }
}

BorderColor(waiting) {
    for g in edges
        g.BackColor := waiting ? BORDER_WAIT : BORDER_COLOR
}
