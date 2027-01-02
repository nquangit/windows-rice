; Find a window by name (loaded by bar.ahk).
; Prefix then / : type a few letters, Enter to jump there, even on another workspace.
; Up/Down or Ctrl+K/J to select, Esc to close. Before you type, the first row is the
; previously used window. Accents are optional, and letters can be skipped ("frfx").

FIND_ROWS := 9, FIND_WIDTH := 640, FIND_ROW := 32
FIND_NAMES := Map("Code", "VS Code", "WindowsTerminal", "Terminal", "ms-teams", "Teams", "firefox", "Firefox"
    , "WINWORD", "Word", "EXCEL", "Excel", "POWERPNT", "PowerPoint", "mstsc", "Remote Desktop", "BurpSuite", "Burp Suite"
    , "claude", "Claude", "WhatsApp.Root", "WhatsApp", "explorer", "File Explorer", "notepad", "Notepad", "chrome", "Chrome", "msedge", "Edge")

findGui := 0, findEdit := 0, findCells := [], findAll := [], findHits := [], findSel := 1
findLost := 0, findLeft := false, findTries := 0      ; see FindFocus
OnMessage(0x100, FindKey)                    ; WM_KEYDOWN
OnMessage(0x201, FindClick)                  ; WM_LBUTTONDOWN
OnMessage(0x104, FindAlt)                    ; WM_SYSKEYDOWN
OnMessage(0x6, FindFocus)                    ; WM_ACTIVATE

FindOpen() {
    global findGui, findEdit, findCells, findAll, findLeft := false, findTries := 0
    if findGui
        return FindClose()
    if !(m := FocusedMonitor())
        return
    findAll := FindWindows()
    findGui := Gui("-Caption +AlwaysOnTop +ToolWindow -DPIScale", "glazewm-find")
    findGui.BackColor := "1E1E2E", findGui.MarginX := 0, findGui.MarginY := 0
    height := 62 + FIND_ROWS * FIND_ROW + 10
    for r in [[0, 0, FIND_WIDTH, 2], [0, height - 2, FIND_WIDTH, 2], [0, 0, 2, height], [FIND_WIDTH - 2, 0, 2, height], [14, 51, FIND_WIDTH - 28, 1]]
        findGui.Add("Text", Format("x{} y{} w{} h{} Background{}", r[1], r[2], r[3], r[4], A_Index = 5 ? "585B70" : "8DBCFF"))
    findGui.SetFont("s14 cF5F5F5 w400", "Segoe UI")
    findEdit := findGui.Add("Edit", "x18 y14 w" (FIND_WIDTH - 36) " h30 -E0x200 -Multi Background1E1E2E")
    SendMessage(0x1501, 1, StrPtr("Find a window..."), findEdit)     ; EM_SETCUEBANNER
    findEdit.OnEvent("Change", (*) => FindFilter())
    findCells := []
    loop FIND_ROWS {
        y := 58 + (A_Index - 1) * FIND_ROW, o := " h" FIND_ROW " 0x4280 Background1E1E2E"      ; vertically centered, cut with "..."
        findGui.SetFont("s10 cF9E2AF w600")
        a := findGui.Add("Text", "x10 y" y " w84" o)
        findGui.SetFont("s11 cF5F5F5 w600")
        b := findGui.Add("Text", "x94 y" y " w140" o)
        findGui.SetFont("s10 cA6ADC8 w400")
        findCells.Push([a, b, findGui.Add("Text", "x234 y" y " w" (FIND_WIDTH - 244) o)])
    }
    FindFilter()
    findGui.Show(Format("x{} y{} w{} h{}", m["x"] + (m["width"] - FIND_WIDTH) // 2, m["y"] + m["height"] // 5, FIND_WIDTH, height))
    FindActivate()
}

FindClose() {
    global findGui
    if !findGui
        return
    g := findGui, findGui := 0
    g.Destroy()
}

; Every window GlazeWM manages, most recently used first, the current one last.
FindWindows() {
    order := Map(), found := [], active := DllCall("GetForegroundWindow", "ptr")
    for hwnd in WinGetList()
        order[hwnd] := A_Index
    order[active] := 1 << 20
    for m in monitors {
        place := ""
        if (monitors.Length > 1) {
            place := "left "
            for other in monitors
                if (other["x"] < m["x"])
                    place := "right "
        }
        for w in m["children"]
            FindWalk(w, place Label(w), order, found)
    }
    loop found.Length - 1 {                  ; insertion sort, the list is short
        i := A_Index + 1, item := found[i]
        while (i > 1 && found[i - 1].order > item.order)
            found[i] := found[i - 1], i--
        found[i] := item
    }
    return found
}

FindWalk(node, place, order, found) {
    for c in node["children"] {
        if (c["type"] != "window") {
            FindWalk(c, place, order, found)
            continue
        }
        hwnd := c["handle"], title := c["title"]
        try title := WinGetTitle(hwnd)
        catch
            continue
        app := FIND_NAMES.Get(c["processName"], c["processName"])
        found.Push({hwnd: hwnd, place: place, app: app, title: title, order: order.Get(hwnd, 1 << 19)
            , text: Plain(app " " c["processName"] " " title)})
    }
}

; Lowercase, without Vietnamese accents.
Plain(s) {
    buf := Buffer(StrLen(s) * 8 + 16, 0)
    n := DllCall("NormalizeString", "int", 2, "wstr", s, "int", StrLen(s), "ptr", buf, "int", buf.Size // 2)
    if (n > 0)
        s := StrGet(buf, n, "UTF-16")
    return StrReplace(StrLower(RegExReplace(s, "[\x{0300}-\x{036F}]")), "đ", "d")
}

FindFilter() {
    global findHits, findSel := 1
    words := StrSplit(Trim(Plain(findEdit.Value)), " "), findHits := [], loose := []
    for item in findAll {
        exact := true, near := true
        for word in words {
            if (word = "" || InStr(item.text, word))
                continue
            exact := false
            if !HasLetters(item.text, word)
                near := false
        }
        if exact
            findHits.Push(item)
        else if near
            loose.Push(item)
    }
    findHits.Push(loose*)
    FindDraw()
}

; Whether the letters of word appear in text in the same order.
HasLetters(text, word) {
    pos := 1
    loop parse word {
        if !(pos := InStr(text, A_LoopField, , pos))
            return false
        pos++
    }
    return true
}

FindDraw() {
    first := Max(0, findSel - FIND_ROWS)
    for i, cells in findCells {
        n := first + i, has := n <= findHits.Length
        values := has ? ["   " findHits[n].place, findHits[n].app, findHits[n].title]
            : (i = 1 && !findHits.Length) ? ["", "No match", ""] : ["", "", ""]
        for k, cell in cells {
            cell.Opt("Background" (has && n = findSel ? "3B4261" : "1E1E2E"))
            cell.Value := values[k]
            cell.Redraw()
        }
    }
}

FindGo(n) {
    if (n < 1 || n > findHits.Length)
        return
    hwnd := findHits[n].hwnd
    try WinActivate(hwnd)                    ; GlazeWM switches to its workspace
    FindClose()
}

FindKey(key, lParam, msg, hwnd) {
    global findSel, findLeft
    if !(findGui && hwnd = findEdit.Hwnd)
        return
    if (key = 0x5B || key = 0x5C)            ; Windows key
        findLeft := true
    ctrl := GetKeyState("Ctrl"), step := 0
    if (key = 0x1B)
        FindClose()
    else if (key = 0x0D)
        FindGo(findSel)
    else if (key = 0x28 || key = 0x09 && !GetKeyState("Shift") || ctrl && key = 0x4A)
        step := 1
    else if (key = 0x26 || key = 0x09 || ctrl && key = 0x4B)
        step := -1
    else
        return
    if (step && findHits.Length)
        findSel := Mod(findSel - 1 + step + findHits.Length, findHits.Length) + 1, FindDraw()
    return 0
}

FindClick(wParam, lParam, msg, hwnd) {
    if !findGui
        return
    CoordMode("Mouse", "Screen"), MouseGetPos(, &my), WinGetPos(, &wy, , , findGui.Hwnd)
    row := (my - wy - 58) // FIND_ROW + 1
    if (my - wy >= 58 && row <= FIND_ROWS)
        FindGo(Max(0, findSel - FIND_ROWS) + row)
}

; The finder closes when you leave it: a click elsewhere, Alt+Tab, the Windows key or the
; prefix key. But focus also gets lost without you: when any window opens, closes or is
; minimized, GlazeWM gives focus back to its own window, and some apps grab it too. Then
; take it back, at most 3 times so that it never fights with another program.
FindFocus(wParam, lParam, msg, hwnd) {
    global findLost, findLeft
    if !(findGui && hwnd = findGui.Hwnd) || wParam & 0xFFFF
        return
    findLost := A_TickCount
    for key in [DllCall("GetSystemMetrics", "int", 23) ? 1 : 2, 4, 0x12, 0x5B, 0x5C]      ; right and middle button, Alt, Windows
        if (DllCall("GetAsyncKeyState", "int", key, "short") & 0x8000)
            findLeft := true
    SetTimer(FindCheck, -120)                ; longer than GlazeWM insists (100 ms), and MouseWatch has run
}

FindCheck() {
    global findTries
    if (!findGui || DllCall("GetForegroundWindow", "ptr") = findGui.Hwnd)
        return
    if (findLeft || clickTime > findLost - 150 || ++findTries > 3)
        return FindClose()
    FindActivate()
}

FindActivate() {
    global findLost := A_TickCount
    try WinActivate(findGui.Hwnd), findEdit.Focus()      ; it can close while this runs
    SetTimer(FindCheck, -120)
}

; Alt inside the finder: most likely Alt+Tab, which can be over before focus moves.
FindAlt(key, lParam, msg, hwnd) {
    global findLeft
    if (findGui && hwnd = findEdit.Hwnd && key = 0x12)
        findLeft := true
}
