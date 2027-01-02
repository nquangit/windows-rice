; Popup terminal, like tmux popup (loaded by bar.ahk).
; Prefix then ` : show a terminal in the middle of the current monitor, again to hide.
; Hiding keeps its commands running. Type exit or press prefix + Shift+Q to close it.

POPUP_TITLE := "glazewm-popup"               ; config.yaml recognizes the window by this title
POPUP_WIDTH := 0.6, POPUP_HEIGHT := 0.6      ; share of the monitor size

popupHwnd := 0

PopupToggle() {
    global popupHwnd
    static busy := false
    if (busy || !(m := FocusedMonitor()))
        return
    busy := true
    try {
        if !(popupHwnd && WinExist("ahk_id " popupHwnd " ahk_class CASCADIA_HOSTING_WINDOW_CLASS"))
            popupHwnd := PopupFind()
        if !popupHwnd {
            Run("wt.exe -w " POPUP_TITLE " nt --title " POPUP_TITLE " --suppressApplicationTitle")
            loop 100 {
                Sleep(50)
                if (popupHwnd := PopupFind())
                    break
            }
            if !popupHwnd
                return
            WinHide(popupHwnd), Sleep(50)    ; show it again below, now with its final title
        } else if (popupHwnd = DllCall("GetForegroundWindow", "ptr")) {
            WinHide(popupHwnd)               ; GlazeWM returns focus to the previous window
            return
        } else if (DllCall("IsWindowVisible", "ptr", popupHwnd) && (id := ContainerId(monitors, popupHwnd))) {
            ; Left open somewhere else. GlazeWM ignores hide/show on a workspace that is not
            ; showing, so tell it to move the window. It runs both commands in order.
            if (name := FocusedWorkspace())
                SendText("command --id " id " move --workspace " name)
            SendText("command focus --container-id " id)
            return
        }
        w := Round(m["width"] * POPUP_WIDTH), h := Round(m["height"] * POPUP_HEIGHT)
        WinMove(m["x"] + (m["width"] - w) // 2, m["y"] + (m["height"] - h) // 2, w, h, popupHwnd)
        WinSetTitle(POPUP_TITLE, popupHwnd)  ; another tab changes the title, and config.yaml needs it
        WinShow(popupHwnd)
        WinActivate(popupHwnd)
    } catch as e {
        ToolTip("Could not open Terminal: " e.Message), SetTimer(ToolTip, -3000)
    } finally
        busy := false
}

PopupFind() {
    SetTitleMatchMode(3)                     ; the exact title, not any window that mentions it
    return WinExist(POPUP_TITLE " ahk_class CASCADIA_HOSTING_WINDOW_CLASS")
}

; 0 while GlazeWM reports no monitor, such as during sleep.
FocusedMonitor() {
    for m in monitors
        for w in m["children"]
            if w["hasFocus"]
                return m
    return monitors.Length ? monitors[1] : 0
}

FocusedWorkspace() {
    for w in FocusedMonitor()["children"]
        if w["hasFocus"]
            return w["name"]
    return ""
}

; GlazeWM's id for a window, searched through the whole tree.
ContainerId(nodes, hwnd) => (c := FindWindowIn(nodes, hwnd)) ? c["id"] : ""

FindWindowIn(nodes, hwnd) {
    for c in nodes {
        if (c["type"] = "window") {
            if (c["handle"] = hwnd)
                return c
        } else if (found := FindWindowIn(c["children"], hwnd))
            return found
    }
    return 0
}
