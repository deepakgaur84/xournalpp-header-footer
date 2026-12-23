; Makes Ctrl+S in Xournal++ apply headers and footers, then save.
; Needs AutoHotkey v2 (https://www.autohotkey.com).
#Requires AutoHotkey v2.0
#SingleInstance Force

#HotIf WinActive("ahk_exe xournalpp.exe")
$^s::Send "^!s"
#HotIf
