#Requires AutoHotkey v2.0
#SingleInstance Force
#NoTrayIcon
; Workspace bar for GlazeWM, at the top centre of each monitor.
;   Blue cell  : focused workspace         Yellow cell: prefix pressed, waiting for a key
;   Gray cell  : workspace shown on the other monitor
;   Bright number with a dot: has windows  Dim number : empty
; The right side shows the time.
; The bar is normally hidden. It appears when you press the prefix or change
; workspace, then hides after HIDE_AFTER ms. To keep it visible: ALWAYS_SHOW := true.
; Clicks pass through it. GlazeWM starts this file, and it exits with GlazeWM.
;
; This file also handles the number keys. Each monitor has its own 1-9 (left: 1-9,
; right: R1-R9), but GlazeWM has no "number N on this monitor" command. So a number
; key makes config.yaml turn the empty mode "goN" / "sendN" on and off as a signal, and
; this file sends the command with the right workspace name. No bar, no number keys.

TITLE := "glazewm-bar"
PORT := 6123
ALWAYS_SHOW := false, HIDE_AFTER := 1200
SHOW_CLOCK := true, CLOCK_WIDTH := 42
; Sizes (pixels): number cell, padding, shadow, distance from the top, font.
CELL := 24, PAD := 3, SHADOW := 6, TOP := 4, FONT := 12
; ARGB colors.
C_BG := 0xF21E1E2E, C_BLUE := 0xFF8DBCFF, C_YELLOW := 0xFFF9E2AF, C_GRAY := 0xFF585B70
C_DARK := 0xFF11111B, C_TEXT := 0xFFF5F5F5, C_DIM := 0xFF7F849C
EVENTS := "focus_changed focused_container_moved window_managed window_unmanaged "
    . "workspace_activated workspace_deactivated workspace_updated monitor_added "
    . "monitor_updated monitor_removed binding_modes_changed application_exiting"

bars := Map()          ; monitor id -> {gui, key}
monitors := []
side := "", mode := "", shown := "", visible := false, clock := ""
sock := -1, rx := Buffer(1 << 22), rxLen := 0
querying := false, dirty := false, querySeq := 0, querySent := 0, lastRead := 0
jobs := []             ; key signals and clicks waiting for fresh data: {name, need}

DetectHiddenWindows(true)
Persistent
DllCall("LoadLibrary", "str", "ws2_32")
DllCall("ws2_32\WSAStartup", "ushort", 0x202, "ptr", Buffer(408))
DllCall("LoadLibrary", "str", "gdiplus")
gsi := Buffer(24, 0), NumPut("uint", 1, gsi, 0)
DllCall("gdiplus\GdiplusStartup", "ptr*", &gdipToken := 0, "ptr", gsi, "ptr", 0)
DllCall("gdiplus\GdipCreateFontFamilyFromName", "wstr", "Segoe UI", "ptr", 0, "ptr*", &family := 0)
DllCall("gdiplus\GdipCreateFont", "ptr", family, "float", FONT, "int", 1, "int", 2, "ptr*", &hFont := 0)
DllCall("gdiplus\GdipCreateStringFormat", "int", 0x1000, "int", 0, "ptr*", &hFormat := 0)
DllCall("gdiplus\GdipSetStringFormatAlign", "ptr", hFormat, "int", 1)
DllCall("gdiplus\GdipSetStringFormatLineAlign", "ptr", hFormat, "int", 1)
OnMessage(0x8001, OnSocket, 5)
#Include border.ahk
#Include popup.ahk
#Include find.ahk
#Include mouse.ahk
BorderStart()
MouseStart()
Connect()

; ---------- Connection to GlazeWM (WebSocket on localhost) ----------

Connect() {
    global sock, rxLen, querying, dirty, jobs, lastRead
    loop {
        s := DllCall("ws2_32\socket", "int", 2, "int", 1, "int", 6, "ptr")
        addr := Buffer(16, 0), NumPut("ushort", 2, addr, 0)
        NumPut("ushort", DllCall("ws2_32\htons", "ushort", PORT, "ushort"), addr, 2), NumPut("uint", 0x0100007F, addr, 4)
        if (DllCall("ws2_32\connect", "ptr", s, "ptr", addr, "int", 16) = 0 && Handshake(s)) {
            sock := s, rxLen := 0, querying := false, dirty := false, jobs := [], lastRead := A_TickCount
            SendText("sub --events " EVENTS)
            SendText("query binding-modes")
            Refresh()
            ; FD_READ | FD_CLOSE -> OnSocket
            DllCall("ws2_32\WSAAsyncSelect", "ptr", s, "ptr", A_ScriptHwnd, "uint", 0x8001, "int", 0x21)
            SetTimer(Watch, 500)
            return
        }
        DllCall("ws2_32\closesocket", "ptr", s)
        if (A_Index >= 20 && !ProcessExist("glazewm.exe"))
            ExitApp
        Sleep(A_Index < 20 ? 250 : 2000)
    }
}

; Safety net, twice a second. Every message can get lost somewhere, so nothing here
; may depend on a single one:
;   - Windows announces new data only once until it is read, and AHK can drop that.
;   - GlazeWM keeps 16 events per subscriber. When more pile up, its sending loop
;     hangs without an error until it sees any "unsub", even for an unknown id.
;   - The reply to "unsub" also proves that the connection is alive.
Watch() {
    static tick := 0
    global querying
    ReadSocket()
    if (sock = -1)
        return
    if (A_TickCount - lastRead > 10000)
        return Reconnect()
    if (querying && A_TickCount - querySent > 3000)      ; the reply is lost, ask again
        querying := false, Refresh()
    if Mod(++tick, 4)
        return
    SendText("unsub --id 00000000-0000-0000-0000-000000000000")
    if (mode != "")                                      ; do not stay yellow if the end was missed
        SendText("query binding-modes")
}

Handshake(s) {
    req := "GET / HTTP/1.1`r`nHost: localhost:" PORT "`r`nUpgrade: websocket`r`nConnection: Upgrade`r`n"
        . "Sec-WebSocket-Key: Z2xhemV3bS1iYXItYWhrIQ==`r`nSec-WebSocket-Version: 13`r`n`r`n"
    buf := Buffer(StrLen(req)), StrPut(req, buf, buf.Size, "CP0")
    DllCall("ws2_32\send", "ptr", s, "ptr", buf, "int", buf.Size, "int", 0)
    DllCall("ws2_32\setsockopt", "ptr", s, "int", 0xFFFF, "int", 0x1006, "uint*", 2000, "int", 4)   ; wait 2 seconds at most
    resp := "", one := Buffer(1)
    while !InStr(resp, "`r`n`r`n") {      ; byte by byte, so the first data frame is not swallowed
        if (DllCall("ws2_32\recv", "ptr", s, "ptr", one, "int", 1, "int", 0) != 1)
            return false
        resp .= Chr(NumGet(one, 0, "uchar"))
    }
    return InStr(resp, " 101 ") > 0
}

SendText(text) {
    if (sock = -1)
        return
    n := StrPut(text, "UTF-8") - 1
    f := Buffer(n + 9, 0)                 ; all-zero mask, so the data stays as is
    NumPut("uchar", 0x81, f, 0)
    if (n < 126)
        NumPut("uchar", 0x80 | n, f, 1), h := 6
    else
        NumPut("uchar", 0x80 | 126, f, 1), NumPut("uchar", n >> 8, f, 2), NumPut("uchar", n & 255, f, 3), h := 8
    StrPut(text, f.Ptr + h, n + 1, "UTF-8")
    sent := DllCall("ws2_32\send", "ptr", sock, "ptr", f, "int", n + h, "int", 0)
    if (sent != n + h && !(sent < 0 && A_LastError = 10035))      ; 10035: busy, not broken
        Reconnect()
}

OnSocket(wParam, lParam, *) {
    Critical
    if (wParam != sock)
        return
    if ((lParam & 0xFFFF) = 0x20)         ; FD_CLOSE
        return Reconnect()
    ReadSocket()
}

; Read everything that is waiting. Safe to call at any time, also while it is running.
ReadSocket() {
    static busy := false, again := false
    Critical
    if busy {
        again := true
        return
    }
    busy := true
    try {
        loop {
            again := false
            while (sock != -1 && ReadChunk())
                continue
        } until !again
    } finally
        busy := false
}

; Handle one chunk of data. Returns false when nothing is waiting.
ReadChunk() {
    global rxLen, lastRead
    n := DllCall("ws2_32\recv", "ptr", sock, "ptr", rx.Ptr + rxLen, "int", rx.Size - rxLen, "int", 0)
    if (n < 0)
        return A_LastError = 10035 ? false : Reconnect()      ; 10035: nothing waiting
    if (n = 0 || rxLen + n >= rx.Size)
        return Reconnect()
    rxLen += n, pos := 0, lastRead := A_TickCount
    while (rxLen - pos >= 2) {
        op := NumGet(rx, pos, "uchar") & 15, len := NumGet(rx, pos + 1, "uchar") & 127, h := 2
        if (len = 126) {
            if (rxLen - pos < 4)
                break
            len := NumGet(rx, pos + 2, "uchar") << 8 | NumGet(rx, pos + 3, "uchar"), h := 4
        } else if (len = 127) {
            if (rxLen - pos < 10)
                break
            len := 0, h := 10
            loop 8
                len := len << 8 | NumGet(rx, pos + 1 + A_Index, "uchar")
        }
        if (rxLen - pos < h + len)
            break
        if (op = 1)
            try OnText(StrGet(rx.Ptr + pos + h, len, "UTF-8"))
            catch as e                    ; one bad message must not stop the rest
                OutputDebug("glazewm-bar: " e.Message " (line " e.Line ")")
        else if (op = 8)
            return Reconnect()
        pos += h + len
    }
    if pos {
        DllCall("RtlMoveMemory", "ptr", rx, "ptr", rx.Ptr + pos, "uptr", rxLen - pos)
        rxLen -= pos
    }
    return true
}

Reconnect() {
    global sock
    if (sock = -1)
        return false
    SetTimer(Watch, 0)
    DllCall("ws2_32\closesocket", "ptr", sock), sock := -1
    SetTimer(Connect, -300)
    return false
}

; ---------- Messages ----------

Refresh() {
    global querying, dirty, querySeq, querySent
    if querying
        dirty := true
    else
        querying := true, dirty := false, querySeq++, querySent := A_TickCount, SendText("query monitors")
}

OnText(text) {
    if InStr(text, '"eventType":"application_exiting"')
        ExitApp
    if InStr(text, '"eventType":"binding_modes_changed"')
        OnMode(FirstName(text, "newBindingModes"))
    else if InStr(text, '"eventType":') {
        Refresh()
        BorderCheck()        ; windows running as admin send no events to border.ahk
    } else if InStr(text, '"clientMessage":"query binding-modes"')
        SetMode(FirstName(text, "bindingModes"))
    else if InStr(text, '"clientMessage":"query monitors"')
        OnMonitors(text)
}

FirstName(text, list) => RegExMatch(text, '"' list '":\[\{[^\[]*?"name":"([^"]*)"', &m) ? m[1] : ""

; A mode was turned on or off. Some modes are only signals for a key press.
OnMode(name) {
    if !(name ~= "^(go\d|send\d|popup|find|layout)$")
        return SetMode(name)
    ; Something changed just before this key: wait for the new state, or a quick
    ; "other monitor, then 2" would still use the old monitor.
    if querying
        jobs.Push({name: name, need: querySeq + dirty})
    else
        RunSignal(name)
}

RunSignal(name) {
    if (name = "popup" || name = "find")
        SetTimer(name = "popup" ? PopupToggle : FindOpen, -1)
    else if (name = "layout")
        FlipLayout()
    else if (name = "mouse")
        MouseSync()
    else {
        workspace := side SubStr(name, -1)
        if (SubStr(name, 1, 4) = "send")
            SendText("command move --workspace " workspace)
        SendText("command focus --workspace " workspace)
    }
}

SetMode(name) {
    global mode, findLeft
    if (name = mode)
        return
    mode := name
    if (mode != "")
        findLeft := true                     ; a command follows, which may take focus from the finder
    BorderColor(mode != "")
    Reveal()
}

OnMonitors(text) {
    global monitors, side, querying, shown
    querying := false
    try {
        list := ParseJson(text)["data"]["monitors"]
        seen := Map(), gone := [], now := "", newSide := side
        for mon in list {
            seen[mon["id"]] := true
            for w in mon["children"] {
                if w["hasFocus"]
                    newSide := SubStr(w["name"], 1, 1) = "R" ? "R" : ""
                if w["isDisplayed"]
                    now .= w["name"] " "
            }
        }
        monitors := list, side := newSide
        while (jobs.Length && jobs[1].need <= querySeq)
            RunSignal(jobs.RemoveAt(1).name)
        for mon in monitors
            Draw(mon)
        for id in bars
            if !seen.Has(id)
                gone.Push(id)
        for id in gone
            bars[id].gui.Destroy(), bars.Delete(id)
        if (now != shown) {
            shown := now
            Reveal()
        }
    } finally
        if dirty
            Refresh()
}

; Switch the current workspace between columns and rows. GlazeWM can only do this
; when given the workspace id, and it does not redraw by itself.
FlipLayout() {
    for mon in monitors
        for w in mon["children"]
            if w["hasFocus"]
                SendText("command --id " w["id"] " toggle-tiling-direction"), SendText("command wm-redraw")
}

; Show the bar. It stays while a key is awaited, otherwise a timer hides it.
Reveal() {
    global visible := true, clock := SHOW_CLOCK ? FormatTime(, "HH:mm") : ""
    for mon in monitors
        Draw(mon)
    for id, b in bars
        DllCall("ShowWindow", "ptr", b.gui.Hwnd, "int", 4)      ; show without taking focus
    SetTimer(Conceal, (mode != "" || ALWAYS_SHOW) ? 0 : -HIDE_AFTER)
    if (ALWAYS_SHOW && SHOW_CLOCK)
        SetTimer(Reveal, -20000)
}

Conceal() {
    global visible := false
    for id, b in bars
        DllCall("ShowWindow", "ptr", b.gui.Hwnd, "int", 0)
}

; ---------- Drawing ----------

; Workspaces on the right monitor are named R1-R9 but shown as 1-9 (display_name).
Label(w) => w["displayName"] != "" ? w["displayName"] : w["name"]

Draw(m) {
    global bars
    id := m["id"], list := m["children"], active := false
    key := mode "," m["x"] "," m["y"] "," m["width"]
    for w in list {
        key .= "|" Label(w) w["hasFocus"] w["isDisplayed"] (w["children"].Length > 0)
        if w["hasFocus"]
            active := true
    }
    key .= "|" clock
    if !bars.Has(id) {
        ; E0x80000: per-pixel transparency, E0x20: click-through, E0x08000000: never takes focus.
        g := Gui("-Caption +AlwaysOnTop +ToolWindow -DPIScale +E0x80000 +E0x20 +E0x08000000", TITLE)
        g.Show("Hide w10 h10")
        bars[id] := {gui: g, key: ""}
        if visible
            DllCall("ShowWindow", "ptr", g.Hwnd, "int", 4)
    }
    b := bars[id]
    DllCall("SetWindowPos", "ptr", b.gui.Hwnd, "ptr", -1, "int", 0, "int", 0, "int", 0, "int", 0, "uint", 0x13)
    if (b.key = key)
        return
    accent := !active ? C_GRAY : mode = "" ? C_BLUE : C_YELLOW

    boxW := list.Length * CELL + PAD * 2 + (clock != "" ? CLOCK_WIDTH + 8 : 0), boxH := CELL + PAD * 2
    width := boxW + SHADOW * 2, height := boxH + SHADOW * 2
    bi := Buffer(40, 0), NumPut("uint", 40, "int", width, "int", -height, "ushort", 1, "ushort", 32, bi)
    dc := DllCall("CreateCompatibleDC", "ptr", 0, "ptr")
    bmp := DllCall("CreateDIBSection", "ptr", dc, "ptr", bi, "uint", 0, "ptr*", &bits := 0, "ptr", 0, "uint", 0, "ptr")
    old := DllCall("SelectObject", "ptr", dc, "ptr", bmp, "ptr")
    DllCall("gdiplus\GdipCreateFromHDC", "ptr", dc, "ptr*", &gfx := 0)
    DllCall("gdiplus\GdipSetSmoothingMode", "ptr", gfx, "int", 4)
    DllCall("gdiplus\GdipSetTextRenderingHint", "ptr", gfx, "int", 4)

    loop SHADOW {          ; shadow: faint layers on top of each other
        d := SHADOW - A_Index
        Box(gfx, SHADOW - d, SHADOW - d + 2, boxW + d * 2, boxH + d * 2 - 2, 8 + d, 0x10000000)
    }
    Box(gfx, SHADOW + 1, SHADOW + 1, boxW - 2, boxH - 2, 8, C_BG, accent, 1.5)

    for w in list {
        x := SHADOW + PAD + (A_Index - 1) * CELL, y := SHADOW + PAD
        used := w["children"].Length > 0, color := used ? C_TEXT : C_DIM
        if w["hasFocus"]
            Box(gfx, x + 1, y + 1, CELL - 2, CELL - 2, 5, accent), color := C_DARK
        else if w["isDisplayed"]
            Box(gfx, x + 1, y + 1, CELL - 2, CELL - 2, 5, C_GRAY), color := C_TEXT
        Write(gfx, Label(w), color, x, y - (used ? 2 : 0), CELL)
        if used
            Box(gfx, x + CELL / 2 - 1.5, y + CELL - 6, 3, 3, 1.5, color)
    }
    if (clock != "") {
        x := SHADOW + PAD + list.Length * CELL + 4, y := SHADOW + PAD
        Box(gfx, x, y + 5, 1, CELL - 10, 0.5, C_GRAY)
        Write(gfx, clock, C_TEXT, x + 4, y, CLOCK_WIDTH)
    }

    at := Buffer(8), NumPut("int", m["x"] + (m["width"] - width) // 2, "int", m["y"] + TOP - SHADOW, at)
    size := Buffer(8), NumPut("int", width, "int", height, size)
    done := DllCall("UpdateLayeredWindow", "ptr", b.gui.Hwnd, "ptr", 0, "ptr", at, "ptr", size, "ptr", dc
        , "int64*", 0, "uint", 0, "uint*", 0x01FF0000, "uint", 2)
    b.key := done ? key : ""                ; it fails while the screen is off or locked: draw again next time
    DllCall("gdiplus\GdipDeleteGraphics", "ptr", gfx)
    DllCall("SelectObject", "ptr", dc, "ptr", old), DllCall("DeleteObject", "ptr", bmp), DllCall("DeleteDC", "ptr", dc)
}

Write(gfx, text, color, x, y, w) {
    DllCall("gdiplus\GdipCreateSolidFill", "uint", color, "ptr*", &brush := 0)
    rc := Buffer(16), NumPut("float", x, "float", y, "float", w, "float", CELL, rc)
    DllCall("gdiplus\GdipDrawString", "ptr", gfx, "wstr", text, "int", -1, "ptr", hFont, "ptr", rc, "ptr", hFormat, "ptr", brush)
    DllCall("gdiplus\GdipDeleteBrush", "ptr", brush)
}

; Rounded rectangle: fill, plus a border if given.
Box(gfx, x, y, w, h, radius, fill, border := 0, thick := 0) {
    d := radius * 2
    DllCall("gdiplus\GdipCreatePath", "int", 0, "ptr*", &path := 0)
    for a in [[x, y, 180], [x + w - d, y, 270], [x + w - d, y + h - d, 0], [x, y + h - d, 90]]
        DllCall("gdiplus\GdipAddPathArc", "ptr", path, "float", a[1], "float", a[2], "float", d, "float", d, "float", a[3], "float", 90)
    DllCall("gdiplus\GdipClosePathFigure", "ptr", path)
    DllCall("gdiplus\GdipCreateSolidFill", "uint", fill, "ptr*", &brush := 0)
    DllCall("gdiplus\GdipFillPath", "ptr", gfx, "ptr", brush, "ptr", path)
    DllCall("gdiplus\GdipDeleteBrush", "ptr", brush)
    if border {
        DllCall("gdiplus\GdipCreatePen1", "uint", border, "float", thick, "int", 2, "ptr*", &pen := 0)
        DllCall("gdiplus\GdipDrawPath", "ptr", gfx, "ptr", pen, "ptr", path)
        DllCall("gdiplus\GdipDeletePen", "ptr", pen)
    }
    DllCall("gdiplus\GdipDeletePath", "ptr", path)
}

; Minimal JSON reader: object -> Map, array -> Array.
ParseJson(s) {
    pos := 1
    return Value()

    Skip() {
        while InStr(" `t`r`n", c := SubStr(s, pos, 1)) && c != ""
            pos++
    }
    Value() {
        Skip()
        c := SubStr(s, pos, 1)
        if (c = "{") {
            o := Map(), pos++, Skip()
            if (SubStr(s, pos, 1) = "}")
                return (pos++, o)
            loop {
                Skip(), k := Str(), Skip(), pos++      ; the colon
                o[k] := Value(), Skip()
                if (SubStr(s, pos++, 1) != ",")
                    return o
            }
        }
        if (c = "[") {
            a := [], pos++, Skip()
            if (SubStr(s, pos, 1) = "]")
                return (pos++, a)
            loop {
                a.Push(Value()), Skip()
                if (SubStr(s, pos++, 1) != ",")
                    return a
            }
        }
        if (c = '"')
            return Str()
        if !RegExMatch(s, "A)(?:true|false|null|-?[\d.eE+-]+)", &m, pos)
            throw Error("JSON")
        pos += m.Len
        return m[0] = "true" ? 1 : m[0] = "false" ? 0 : m[0] = "null" ? "" : m[0] + 0
    }
    Str() {
        if !RegExMatch(s, 'As)"((?:[^"\\]++|\\.)*+)"', &m, pos)
            throw Error("JSON")
        pos += m.Len
        return m[1]      ; only names and ids matter here, so escapes are not decoded
    }
}
