; Keeps GlazeWM in step with the mouse when there are several monitors (loaded by bar.ahk).
; GlazeWM misses two things:
;   - A click on the empty desktop of another monitor, or in a dialog there, does not
;     move its focus, so the next command still acts on the old monitor.
;   - A window that is dragged to another monitor and maximized there stays on the old
;     monitor's workspace, and the next redraw pulls it back.
; So after each left click that ends on another monitor, compare and correct.

mouseDrag := 0         ; last window drag: {hwnd, move}
clickTime := 0         ; when the left button was last seen down, also for find.ahk
moveProc := CallbackCreate(OnMoveStart, , 7)

MouseStart() {
    DllCall("SetWinEventHook", "uint", 0x0A, "uint", 0x0A, "ptr", 0, "ptr", moveProc, "uint", 0, "uint", 0, "uint", 2, "ptr")
    SetTimer(MouseWatch, 100)                ; much lighter than a mouse hook, which runs on every move
}

; A drag starts. The title bar moves the window; the edges resize it.
OnMoveStart(hook, event, hwnd, idObject, idChild, thread, time) {
    global mouseDrag
    CursorPos(&x, &y)
    DllCall("SendMessageTimeout", "ptr", hwnd, "uint", 0x84, "ptr", 0, "ptr", (y & 0xFFFF) << 16 | (x & 0xFFFF)
        , "uint", 2, "uint", 100, "ptr*", &hit := 0)
    mouseDrag := {hwnd: hwnd, move: hit = 2}
}

MouseWatch() {
    static down := false
    global clickTime
    state := LeftButton()
    if (state & 0x8001)
        clickTime := A_TickCount
    if (state & 0x8000)
        down := true
    else if (down || state & 1)              ; released, or clicked between two checks
        down := false, SetTimer(MouseSettled, -150)      ; let the window and GlazeWM finish
}

MouseSettled() {
    CursorPos(&x, &y)
    m := MonitorAt(x, y)
    if (sock = -1 || !m || m = FocusedMonitor())
        return
    Refresh()                                ; decide on fresh data, see OnMode
    jobs.Push({name: "mouse", need: querySeq + dirty})
}

MouseSync() {
    global mouseDrag
    drag := mouseDrag, mouseDrag := 0
    CursorPos(&x, &y)
    here := MonitorAt(x, y), hwnd := ActiveWindow()
    if (!here || !hwnd || LeftButton() & 0x8000)         ; pressed again: the next release decides
        return
    if (w := ManagedWindow(hwnd)) {
        if (!w.shown || w.state = "minimized")
            return
        ; A tiled window belongs where it was dropped, any other window where it is.
        if (w.state = "tiling")
            goal := drag && drag.move && drag.hwnd = hwnd ? here : w.monitor
        else
            goal := MonitorAt(WindowMonitor(hwnd)*)
        if (goal && goal["id"] != w.monitor["id"] && name := ShownWorkspace(goal))
            SendText("command --id " w.id " move --workspace " name)
        else if (w.monitor["id"] != here["id"] || w.monitor["id"] = FocusedMonitor()["id"])
            return
        SendText("command focus --container-id " w.id)
    } else if (here["id"] = FocusedMonitor()["id"])
        return
    else if IsDesktop(hwnd) {
        if (name := ShownWorkspace(here))
            SendText("command focus --workspace " name)
    } else if (owner := DllCall("GetAncestor", "ptr", hwnd, "uint", 3, "ptr")) && owner != hwnd
        && (w := ManagedWindow(owner)) && w.shown && w.monitor["id"] = here["id"] {
        ; A dialog: GlazeWM only knows its main window. Focus that, then return to the dialog.
        SendText("command focus --container-id " w.id)
        SetTimer(() => WinExist(hwnd) && WinActivate(hwnd), -150)
    }
}

MonitorAt(x, y) {
    for m in monitors
        if (x >= m["x"] && x < m["x"] + m["width"] && y >= m["y"] && y < m["y"] + m["height"])
            return m
    return 0
}

ShownWorkspace(m) {
    for w in m["children"]
        if w["isDisplayed"]
            return w["name"]
    return ""
}

; What GlazeWM knows about a window, or 0.
ManagedWindow(hwnd) {
    for m in monitors
        for w in m["children"]
            if (c := FindWindowIn(w["children"], hwnd))
                return {id: c["id"], state: c["state"]["type"], monitor: m, shown: w["isDisplayed"]}
    return 0
}

; Top left corner of the monitor that holds most of the window.
WindowMonitor(hwnd) {
    info := Buffer(40), NumPut("uint", 40, info)
    DllCall("GetMonitorInfo", "ptr", DllCall("MonitorFromWindow", "ptr", hwnd, "uint", 2, "ptr"), "ptr", info)
    return [NumGet(info, 4, "int"), NumGet(info, 8, "int")]
}

IsDesktop(hwnd) {
    try return WinGetClass(hwnd) ~= "^(Progman|WorkerW)$"
    return false
}

CursorPos(&x, &y) {
    p := Buffer(8, 0), DllCall("GetCursorPos", "ptr", p), x := NumGet(p, 0, "int"), y := NumGet(p, 4, "int")
}

ActiveWindow() => DllCall("GetForegroundWindow", "ptr")

; Bit 15: down now. Bit 0: pressed since the last call. Follows swapped mouse buttons.
LeftButton() => DllCall("GetAsyncKeyState", "int", DllCall("GetSystemMetrics", "int", 23) ? 2 : 1, "short") & 0xFFFF
