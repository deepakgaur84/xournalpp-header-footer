; Applies headers and footers in Xournal++ on Ctrl+S and when you close the window.
; Needs AutoHotkey v2 (https://www.autohotkey.com) and the HeaderFooter plugin.
#Requires AutoHotkey v2.0
#SingleInstance Force
SetTitleMatchMode "RegEx"
CoordMode "Mouse", "Screen"

; The main window only, not the plugin's settings window or other dialogs
MainWindow := "- Xournal\+\+$ ahk_exe xournalpp.exe"

#HotIf WinActive(MainWindow)
$^s::Send "^!s"
$^q::SaveAndClose(WinExist("A"))
$!F4::SaveAndClose(WinExist("A"))

#HotIf OverCloseButton()
$LButton::
{
    MouseGetPos , , &id
    SaveAndClose(id)
}
#HotIf

OverCloseButton()
{
    try
    {
        MouseGetPos &x, &y, &id
        if !WinExist(MainWindow " ahk_id " id)
            return false
        ; Ask the window what is under the mouse: 20 means the close button
        point := (x & 0xFFFF) | ((y & 0xFFFF) << 16)
        return SendMessage(0x84, 0, point, , "ahk_id " id, , , , 500) = 20
    }
    return false
}

SaveAndClose(id)
{
    win := "ahk_id " id
    try
    {
        WinActivate win
        ; A notebook that has never been saved closes as usual, so Xournal++ can ask you
        if !InStr(WinGetTitle(win), "Unsaved Document")
        {
            KeyWait "Alt"
            KeyWait "Ctrl"
            Send "^!s"
            Sleep 700
            ; Wait up to 30 seconds for the save to finish
            Loop 150
            {
                if !DllCall("IsHungAppWindow", "Ptr", id) && !InStr(WinGetTitle(win), "*")
                    break
                Sleep 200
            }
            ; Not saved: leave the window open
            if InStr(WinGetTitle(win), "*")
                return
        }
        WinClose win
    }
}
