; ==============================================================================================
; Path of Exile Crafting Helper
; ==============================================================================================
; (c) Berdy & his digital scripting buddy - 11/2025
; ==============================================================================================
; VERSION LOG:
; v1.0 (11/2025) - Initial stable release
;     - CraftHelper monitoring (F2)
;     - AutoClicker with alternating Shift & Alt clicks for Alt/Aug or Alch/Scour spamming (F3)
;     - Block left mouse clicks when target color detected
;     - Emergency exit (Numpad7)
;
; v1.1 (03/2026) - Feature & bugfix update
;     - Automatic window coordinate detection for target pixel
;     - One-button AutoCrafting: F3 starts and auto-stops on hit
;     - Removed legacy PixelFinder function (F1)
;     - Fixed cursor/mouse being blocked when not actively crafting
;
; v1.2 (09/2026) - Bugfix & timing update
;     - Fixed altNext not resetting between crafting sessions
;     - Randomized click hold delay (15-25ms) for both normal and Alt-clicks
;
; v1.3 (09/2026) - Bug fix
;     - Pixel detection now works independent of monitor scaling
; ==============================================================================================
; HOTKEY OVERVIEW:
; F2       - Toggle Pixel Monitoring ON/OFF for manual crafting
; F3       - Start automated crafting (stops automatically on hit or manual toggle)
; Numpad7  - Emergency Exit: stops all timers, releases Shift/Alt, closes script
;
; Put item to craft inside currency tab
; ==============================================================================================

#SingleInstance Force
DllCall("SetProcessDPIAware")  
SetBatchLines, -1
CoordMode, Pixel, Screen
SendMode, Input
#UseHook On

#IfWinActive, ahk_class POEWindowClass

; =========================================
; CraftHelper Config
; =========================================
targetColorHex := "E7B477"
tolerance := 60
monitoring := false
blockClicks := false

; =========================================
; AutoClicker Config
; =========================================
clicking := false
minInterval := 200
maxInterval := 250
altNext := false
nextClickTime := 0

; =========================================
; CraftHelper Hotkeys
; =========================================
F2::  ; Toggle pixel monitoring
monitoring := !monitoring
if (monitoring) {
    ToolTip, CraftHelper Monitoring ON, % mx + 50, % my
    SetTimer, CheckPixel, 25
    Hotkey, $*LButton, LButtonBlock, On
} else {
    ToolTip, CraftHelper Monitoring OFF, % mx + 50, % my
    SetTimer, CheckPixel, Off
    blockClicks := false
    Hotkey, $*LButton, Off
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
IfWinNotActive, ahk_class POEWindowClass
    return

if (!monitoring)
    return

WinGetPos, winX, winY, winWidth, winHeight, ahk_class POEWindowClass
pixelX := Floor(winX + (winWidth * 0.1516))
pixelY := Floor(winY + (winHeight * 0.4))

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
{
    state := "BLOCKED"

    ; --- Stop AutoClicker on hit ---
    if (clicking) {
        clicking := false
	Send, {Shift up}{Alt up}
        SetTimer, ClickTicker, Off
    	SoundBeep, 900, 400

        ; --- Stop Monitoring as well ---
        monitoring := false
        SetTimer, CheckPixel, Off
	blockClicks := false
        Hotkey, $*LButton, Off
        ToolTip, HIT - Crafting stopped
        SetTimer, RemoveTip, -2000
    }
}

MouseGetPos, mx, my
ToolTip, CraftHelper Monitoring ON`n`nState: %state%, % mx + 50, % my

blockClicks := monitoring && (dist <= tolerance)
return

RemoveTip:
ToolTip
return

; =========================================
; Dynamic LButton Block
; =========================================
LButtonBlock:
if (blockClicks) {
    return
}
Send, {Blind}{LButton}
return

; =========================================
; AutoClicker Hotkeys
; =========================================
*$F3::
if (clicking) {
    clicking := false
    monitoring := false
    SetTimer, ClickTicker, Off
    SetTimer, CheckPixel, Off
    Send, {Shift up}{Alt up}
    Hotkey, $*LButton, Off
    return
}

; --- Start AutoClicker ---
monitoring := true
blockClicks := false
SetTimer, CheckPixel, 25
Hotkey, $*LButton, LButtonBlock, On

clicking := true
altNext := false
Send, {Shift down}
Random, rnd, %minInterval%, %maxInterval%
nextClickTime := A_TickCount + rnd
SetTimer, ClickTicker, 10
return

ClickTicker:
IfWinNotActive, ahk_class POEWindowClass
    return

if (!clicking)
    return

if (A_TickCount < nextClickTime)
    return

if (!blockClicks) {
    if (altNext) {
        Send, {Alt down}
        Random, holdA, 15, 25
        Sleep, %holdA%
        Click, Down
        Random, holdD, 15, 25
        Sleep, %holdD%
        Click, Up
        Random, holdB, 15, 25
        Sleep, %holdB%
        Send, {Alt up}
    } else {
        Click, Down
        Random, holdC, 15, 25
        Sleep, %holdC%
        Click, Up
    }
    altNext := !altNext
}

Random, rnd, %minInterval%, %maxInterval%
nextClickTime := A_TickCount + rnd
return

; =========================================
; Emergency Exit
; =========================================
$*Numpad7::
; force absolute priority
Critical
Thread, Priority, 100

; stop everything immediately
clicking := false
monitoring := false
SetTimer, ClickTicker, Off
SetTimer, CheckPixel, Off

; release modifiers
Send, {Shift up}{Alt up}
Hotkey, $*LButton, Off
Hotkey, $*F3, Off

ExitApp
return