; Popup terminal, like tmux popup (loaded by bar.ahk).
; Prefix then ` : show a terminal in the middle of the current monitor, again to hide.
; Hiding keeps its commands running. Type exit or press prefix + q to close it.

POPUP_TITLE := "glazewm-popup"               ; config.yaml recognizes the window by this title
POPUP_WIDTH := 0.6, POPUP_HEIGHT := 0.6      ; share of the monitor size

popupHwnd := 0

PopupToggle() {
    global popupHwnd
    static busy := false
    if busy
        return
    busy := true
    try {
        if !(popupHwnd && WinExist(popupHwnd))
            popupHwnd := PopupFind()
        if !popupHwnd {
            Run("wt.exe -w " POPUP_TITLE " nt --title " POPUP_TITLE " --suppressApplicationTitle")
            loop 100 {
                Sleep(50)
                if (popupHwnd := PopupFind())
                    break
            }
        } else if (popupHwnd = DllCall("GetForegroundWindow", "ptr")) {
            WinHide(popupHwnd)               ; GlazeWM returns focus to the previous window
            return
        }
        if !popupHwnd
            return
        ; On a workspace that is not showing, GlazeWM ignores hide/show, so move it.
        DllCall("dwmapi\DwmGetWindowAttribute", "ptr", popupHwnd, "uint", 14, "uint*", &cloaked := 0, "uint", 4)
        if (cloaked && (id := ContainerId(monitors, popupHwnd))) {
            SendText("command --id " id " move --workspace " FocusedWorkspace())
            Sleep(120)
            WinActivate(popupHwnd)
            return
        }
        ; Hide and show again so GlazeWM moves it to the current workspace.
        WinHide(popupHwnd)
        m := FocusedMonitor(), w := Round(m["width"] * POPUP_WIDTH), h := Round(m["height"] * POPUP_HEIGHT)
        WinMove(m["x"] + (m["width"] - w) // 2, m["y"] + (m["height"] - h) // 2, w, h, popupHwnd)
        Sleep(50)
        WinShow(popupHwnd)
        WinActivate(popupHwnd)
    } catch as e {
        ToolTip("Could not open Terminal: " e.Message), SetTimer(ToolTip, -3000)
    } finally
        busy := false
}

PopupFind() => WinExist(POPUP_TITLE " ahk_class CASCADIA_HOSTING_WINDOW_CLASS")

FocusedMonitor() {
    for m in monitors
        for w in m["children"]
            if w["hasFocus"]
                return m
    return monitors[1]
}

FocusedWorkspace() {
    for w in FocusedMonitor()["children"]
        if w["hasFocus"]
            return w["name"]
}

; GlazeWM's id for a window, searched through the whole tree.
ContainerId(nodes, hwnd) {
    for c in nodes {
        if (c["type"] = "window") {
            if (c["handle"] = hwnd)
                return c["id"]
        } else if (id := ContainerId(c["children"], hwnd))
            return id
    }
    return ""
}
