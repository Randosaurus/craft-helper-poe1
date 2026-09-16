; ============================================================================================;
; Path of Exile Crafting Helper
; ============================================================================================;
; (c) Berdy & his digital scripting buddy - 11/2025
; ============================================================================================;
; VERSION LOG:
; v1.0 (11/2025) - Initial stable release
;     - CraftHelper monitoring (F2)
;     - AutoClicker with alternating Shift & Alt clicks for Alt/Aug or Chance/Scour spamming (F3)
;     - Block left mouse clicks when target color detected
;     - Pixel/Color Finder Tooltip (F1)
;     - Emergency exit (Numpad7)
; ============================================================================================;
; HOTKEY OVERVIEW:
; F1       - Toggle permanent Pixel/Color Finder Tooltip (shows color under mouse)
; F2       - Toggle CraftHelper Pixel Monitoring ON/OFF (monitors target pixel)
; F3       - Toggle AutoClicker (holds Shift, alternates normal/Alt clicks)
; Numpad7  - Emergency Exit: stops all timers, releases Shift, closes script
; LButton  - Blocked automatically by CraftHelper when target color detected
;
; Put item to craft inside currency tab
; ============================================================================================;

#SingleInstance Force
SetBatchLines, -1
CoordMode, Pixel, Screen
SendMode, Input

; =========================================
; CraftHelper Config
; =========================================
pixelX := 388			; Works on 1440p, use pixel finder (F1) if you use a different resolution
pixelY := 576			; Works on 1440p, use pixel finder (F1) if you use a different resolution
targetColorHex := "E7B477"	; Color of regex hit border
tolerance := 60
monitoring := false
blockClicks := false

; =========================================
; AutoClicker Config
; =========================================
clicking := false
minInterval := 290
maxInterval := 340
altNext := false
nextClickTime := 0

; =========================================
; CraftHelper Hotkeys
; =========================================
F2::  ; Toggle pixel monitoring
monitoring := !monitoring
if (monitoring) {
    ToolTip, CraftHelper Monitoring ON
    SetTimer, CheckPixel, 50
} else {
    ToolTip, CraftHelper Monitoring OFF
    SetTimer, CheckPixel, Off
    blockClicks := false
}
Sleep, 600
ToolTip
return

; =========================================
; CraftHelper Timer
; =========================================
SetTimer, CheckPixel, Off
return

CheckPixel:
if (!monitoring)
    return

PixelGetColor, rawColor, %pixelX%, %pixelY%, RGB
if (ErrorLevel) {
    ToolTip, Pixel read FAILED at %pixelX% x %pixelY%
    Sleep, 600
    ToolTip
    return
}

rawHex := RegExReplace(rawColor, "0x", "")
StringUpper, rawHex, rawHex
if (StrLen(rawHex) < 6) {
    rawHex := SubStr("000000", 1, 6 - StrLen(rawHex)) . rawHex
}

curNum := "0x" . rawHex
rCur := (curNum >> 16) & 0xFF
gCur := (curNum >> 8) & 0xFF
bCur := curNum & 0xFF

tR := "0x" . SubStr(targetColorHex,1,2)
tG := "0x" . SubStr(targetColorHex,3,2)
tB := "0x" . SubStr(targetColorHex,5,2)

dx := rCur - tR
dy := gCur - tG
dz := bCur - tB
dist := Sqrt(dx*dx + dy*dy + dz*dz)

state := "ROLLING"
if (dist <= tolerance)
    state := "BLOCKED"

ToolTip, CraftHelper Monitoring ON`n`nTarget Pixel: %pixelX% x %pixelY%`nTarget Color: #%rawHex%`nState: %state%

blockClicks := (dist <= tolerance)
return

; =========================================
; Block left mouse clicks for CraftHelper
; =========================================
$*LButton::
if (blockClicks) {
    return
} else {
    Click
}
return

; =========================================
; AutoClicker Hotkeys
; =========================================
*$F3::   ; Toggle AutoClicker
clicking := !clicking
if (clicking) {
    Send, {Shift down}   ; hold shift automatically
    Random, rnd, %minInterval%, %maxInterval%
    nextClickTime := A_TickCount + rnd
    SetTimer, ClickTicker, 10
    ToolTip, AutoClicker ON
    SetTimer, RemoveTip, -2000
} else {
    SetTimer, ClickTicker, Off
    Send, {Shift up}     ; release shift
    ToolTip, AutoClicker OFF
    SetTimer, RemoveTip, -2000
}
return

ClickTicker:
if (!clicking)
    return
if (A_TickCount < nextClickTime)
    return

; --- BLOCK if CraftHelper says so ---
if (!blockClicks) {
    if (altNext) {
        Send, {Alt down}
        Sleep, 5
        Click
        Sleep, 5
        Send, {Alt up}
    } else {
        Click
    }
    altNext := !altNext
}

Random, rnd, %minInterval%, %maxInterval%
nextClickTime := A_TickCount + rnd
return

; =========================================
; Emergency Exit
; =========================================
Numpad7::
clicking := false
monitoring := false
SetTimer, ClickTicker, Off
SetTimer, CheckPixel, Off
Send, {Shift up}
ExitApp
return

; =========================================
; Pixel/Color Finder
; =========================================
F1::  ; Toggle pixel/color finder
permanentTooltip := !permanentTooltip
SetTimer, UpdateTooltip, % permanentTooltip ? 100 : "Off"
if (!permanentTooltip)
    ToolTip
return

UpdateTooltip:
MouseGetPos, mx, my
PixelGetColor, c, %mx%, %my%, RGB
if (!ErrorLevel) {
    c := RegExReplace(c, "0x", "")
    StringUpper, c, c
    ToolTip, Pixel Color: #%c%`nCoordinates: %mx% x %my%
} else {
    ToolTip, Pixel read FAILED
}
return

RemoveTip:
ToolTip
return
