#Requires AutoHotkey v2.0
#SingleInstance Force
SendMode "Event"
SetKeyDelay -1, -1
SetMouseDelay -1
SetDefaultMouseSpeed 0
CoordMode "Mouse", "Client"
CoordMode "Pixel", "Client"
ProcessSetPriority "AboveNormal"
DllCall("winmm\timeBeginPeriod", "UInt", 1)    ; makes short pauses accurate

; ============================================================
;  Files next to this script:
;    fisch_v2_settings.ini  - settings and rod profiles
;    fisch_totals.ini       - all-time totals, including each rod's
;    fisch_history.csv      - one line per session (opens in Excel)
;    fisch_reel_log.txt     - notes on doubtful reels, for fault finding
;    fisch_failures\        - screenshots when something goes wrong
;    fisch_catches\         - screenshots of new highest weights
; ============================================================
version := "3.7 (7 December 2026)"
iniPath := A_ScriptDir "\fisch_v2_settings.ini"
historyPath := A_ScriptDir "\fisch_history.csv"
totalsPath := A_ScriptDir "\fisch_totals.ini"
shotFolder := A_ScriptDir "\fisch_failures"
readPath := A_Temp "\fisch_read.png"     ; the picture currently being read, deleted on exit
sendPath := A_Temp "\fisch_send.png"     ; a screenshot on its way to Discord
catchFolder := A_ScriptDir "\fisch_catches"
if !FileExist(iniPath)
    FileAppend "[Settings]`n", iniPath

; ---------- Default settings ----------
; These can differ between rod profiles
rodDefaults := [["CastStyle", 1], ["CastHoldMs", 150], ["LongCastMs", 575], ["FirstShakeMs", 3500],
    ["ReelEndMs", 300], ["LeadMs", 110], ["FishLeadMs", 40], ["HoverPx", 6], ["EdgePercent", 80], ["RodKey", 1]]
; These are the same for every rod
otherDefaults := [["SinkWaitMs", 100], ["RecastDelayMs", 250], ["ShakeMode", 1], ["ShakeGapMs", 5],
    ["EnterGiveUpMs", 400], ["ShakeRepeatMs", 300], ["NoShakeMs", 5000], ["AutoTune", 1], ["TuneBlock", 20],
    ["Tolerance", 8], ["AutoRecast", 1], ["SafetyRecasts", 10], ["StopAfterMinutes", 0],
    ["StopAfterCatches", 0], ["ZoomOutSteps", 12], ["ShowStatus", 1], ["CompactPanel", 0], ["Theme", 1],
    ["Sounds", 1], ["Volume", 100], ["SoundStart", "beep"], ["SoundStop", "beep"],
    ["SoundWarn", "beep"], ["SoundAlarm", "beep"], ["SaveFailShots", 1], ["RodCheck", 1], ["DisconnectCheck", 1],
    ["HideAway", 1], ["PanelOpacity", 91], ["TextSize", 100], ["ReelGraph", 1], ["Wallet", 1], ["BaitWarn", 1],
    ["BaitLow", 100], ["QuestAlert", 1], ["StopOnFish", 0], ["StopFish", ""], ["Speak", 1], ["SpeakEvery", 100],
    ["HeavyKg", 100], ["StrongSeconds", 20], ["AutoProfile", 1], ["TopList", 1], ["BestiaryAlert", 1],
    ["BestiaryShot", 1], ["DiscordOn", 0], ["DiscordUrl", ""], ["DiscordShot", 1], ["DiscordProblems", 1],
    ["DiscordCatches", 1], ["DiscordBait", 1], ["LiveView", 1], ["KeyStart", "F6"], ["KeyPause", "h"], ["KeyHelp", "F1"], ["KeySettings", "F7"], ["KeyQuit", "F8"]]
; What the status panel can show: id, label, shown on the one-line panel by default
statList := [["Caught", "Caught", 1], ["Lost", "Lost", 1], ["Rate", "Catch rate", 1], ["Last20", "Last 20 rate", 0],
    ["Recasts", "Recasts", 1], ["Streak", "Streak", 1], ["PerHour", "Catches per hour", 1], ["Time", "Time", 1],
    ["ReelTime", "Average reel time", 0], ["BiteWait", "Average bite wait", 0], ["Profile", "Rod, cast and lead", 0],
    ["Keys", "Key list", 1]]
for item in statList {
    otherDefaults.Push(["Full" item[1], 1])
    otherDefaults.Push(["Mini" item[1], item[3]])
}

cfg := {}
for pair in rodDefaults
    ReadSetting(pair[1], pair[2])
for pair in otherDefaults
    ReadSetting(pair[1], pair[2])
cfg.PanelX := IniRead(iniPath, "Settings", "PanelX", "")
cfg.PanelY := IniRead(iniPath, "Settings", "PanelY", "")
cfg.LiveX := IniRead(iniPath, "Settings", "LiveX", "")
cfg.LiveY := IniRead(iniPath, "Settings", "LiveY", "")
cfg.ChecklistDone := IniRead(iniPath, "Settings", "ChecklistDone", "0")
cfg.ActiveProfile := IniRead(iniPath, "Settings", "ActiveProfile", "Default")
LoadProfile(cfg.ActiveProfile)

themes := [
    {name: "Dark",   bg: "1B1D24", text: "E6E6E6", muted: "9AA0AE", good: "5CE07A", warn: "FFD24A", bad: "FF5C5C"},
    {name: "Light",  bg: "F2F3F5", text: "1F2430", muted: "5F6675", good: "147A33", warn: "8A5A00", bad: "B3261E"},
    {name: "Ocean",  bg: "0F2A3F", text: "E3F2FF", muted: "8FB3CC", good: "4FE3C1", warn: "FFD166", bad: "FF6B6B"},
    {name: "Forest", bg: "16261A", text: "E8F3E6", muted: "99B39A", good: "8EE07A", warn: "F2C94C", bad: "F2755A"},
    {name: "Purple", bg: "241B33", text: "EFE7FF", muted: "A998C4", good: "C69CFF", warn: "FFD24A", bad: "FF6B8B"}]

; ---------- Screen positions (measured at 1919x1079) ----------
FishColor  := 0x434B5B
TrackLeft  := 573 / 1919
TrackRight := 1347 / 1919
RowY       := 912 / 1079    ; row through the reel bar
AboveY     := 896 / 1079    ; fish line sticking out above the bar
BelowY     := 948 / 1079    ; fish line sticking out below the bar
ProgY      := 981 / 1079    ; row through the progress bar
ProgLeft   := 750 / 1919
ProgRight  := 1169 / 1919
; points on the loading screen shown after a disconnect: x, y, colour
loadingPoints := [[0.03, 0.04, 0x272931], [0.50, 0.04, 0x272931], [0.97, 0.04, 0x272931],
    [0.03, 0.25, 0x272931], [0.97, 0.25, 0x272931], [0.15, 0.50, 0x272931], [0.85, 0.50, 0x272931],
    [0.03, 0.75, 0x1D1F25], [0.97, 0.75, 0x1D1F25], [0.30, 0.92, 0x16181C], [0.70, 0.92, 0x16181C]]
; places that are dark on the "press any key" title screen
titleDark := [[0.20, 0.45], [0.30, 0.50], [0.70, 0.50], [0.20, 0.65], [0.35, 0.70], [0.65, 0.70],
    [0.50, 0.28], [0.50, 0.78]]

; ---------- State ----------
Game := "ahk_exe RobloxPlayerBeta.exe"
running := false      ; a session is in progress
paused := false
busy := false         ; the main loop hasn't finished yet
holding := false
cameraSet := false    ; camera is set up once each time the script is opened
blindCasts := 0       ; casts in a row where no SHAKE or reel was seen
enterStreak := 0      ; buttons in a row that Enter failed to press
rodSpot := -1         ; where the equipped rod's white outline was seen
rodMisses := 0
stopReason := ""
stateText := ""
stateKind := "good"
warning := ""
stats := {}
totalsBase := {}
ResetStats()
reel := {open: false, progress: -1, frames: 0, inside: 0, shot: false, ms: 0,
    interrupted: false, lineAt: 0, progressAt: 0, ignored: 0, gaps: 0, trace: [], strong: false}
tuneList := [["LeadMs", 15, 50, 220], ["FishLeadMs", 10, 0, 120], ["HoverPx", 2, 0, 20]]
tune := {index: 1, testing: false, kept: 0, score: 0, sum: 0, count: 0, dirs: [1, 1, 1]}
frame := {w: 0, h: 0, dc: 0, bmp: 0, bits: 0, screenW: 0, screenH: 0, lastLine: -1}    ; reel picture
shot := {w: 0, h: 0, dc: 0, bmp: 0, bits: 0}      ; shake picture
hotImg := {w: 0, h: 0, dc: 0, bmp: 0, bits: 0}    ; hotbar picture
titleImg := {w: 0, h: 0, dc: 0, bmp: 0, bits: 0}  ; title screen logo
popImg := {w: 0, h: 0, dc: 0, bmp: 0, bits: 0}    ; middle of the screen, for the disconnect pop-up
screenDC := DllCall("GetDC", "Ptr", 0, "Ptr")     ; kept open, which saves time on every reading
textImg := {w: 0, h: 0, dc: 0, bmp: 0, bits: 0}   ; text being read
bigImg := {w: 0, h: 0, dc: 0, bmp: 0, bits: 0}    ; the same, doubled in size
reader := {ready: false, failed: "", busy: false, errors: 0, engine: 0, decoder: 0, last: Map(),
    nextWallet: 0, nextBait: 0, nextQuest: 0, catchPending: false, rodDue: false}
outbox := []          ; Discord alerts waiting to be sent
graph := {win: 0, bars: [], values: [], label: 0, every: 150, next: 0}
panel := 0
ui := {}
settingsWin := 0
summaryWin := 0
helpWin := 0
checkWin := 0
testWin := 0
testText := 0
testReads := {}       ; what the self-test last read
dragging := 0         ; one of the macro's windows is being dragged
; the live view window, and the latest things the macro saw for it
live := {win: 0, lines: [], fish: -1, bar: -1, inside: false, at: 0, shakeAt: 0, shakeX: 0, shakeY: 0,
    rod: "", last: ""}
boxes := Map()        ; outlines drawn by the self-test
chatting := false     ; the Roblox chat box is open
alarmOn := false      ; the problem alarm is repeating
myPid := ProcessExist()

A_TrayMenu.Add()
A_TrayMenu.Add("Settings", (*) => OpenSettings())
A_TrayMenu.Add("Summary and records", (*) => ShowRecords(2))
A_TrayMenu.Add("Help", (*) => ShowHelp())
A_TrayMenu.Add("Checklist", (*) => ShowChecklist())
A_TrayMenu.Add("Self-test", (*) => StartSelfTest())
A_TrayMenu.Add("Live view on/off", (*) => ToggleLive())

OnExit Cleanup
OnMessage 0x0201, PanelMouseDown    ; dragging the panel and live view
OnMessage 0x0231, DragStarted
OnMessage 0x0232, PanelMoved
SeedRecords()
SetupHotkeys()
HotIf CanChat
Hotkey "~/", ChatOpened       ; the ~ lets the key still reach Roblox
HotIf
stateText := "Ready - press " PrettyKey(cfg.KeyStart)
BuildPanel()
BuildLive()
SetTimer UpdatePanel, 500
SetTimer UpdateLive, 250
CheckSize()
if (cfg.ChecklistDone != "1")
    ShowChecklist()

; ============================================================
;  Settings and profiles
; ============================================================
ReadSetting(name, fallback) {
    raw := IniRead(iniPath, "Settings", name, "")
    if (raw = "") {
        IniWrite fallback, iniPath, "Settings", name
        cfg.%name% := fallback
        return
    }
    cfg.%name% := CleanValue(raw, fallback, name)
}

; Numbers must be numbers; hotkeys stay as text
CleanValue(raw, fallback, name) {
    if (SubStr(name, 1, 5) = "Sound" && !(fallback is Number))
        return raw          ; a file path, so leave it exactly as it is
    value := Trim(RegExReplace(raw, "\s+`;.*"))
    if !(fallback is Number)
        return value
    if IsNumber(value)
        return Number(value)
    MsgBox name " in the settings file isn't a number, so " fallback " is being used."
    return fallback
}

IsRodKey(name) {
    for pair in rodDefaults {
        if (pair[1] = name)
            return true
    }
    return false
}

SaveKey(name, value) {
    section := (IsRodKey(name) && cfg.ActiveProfile != "Default") ? "Rod." cfg.ActiveProfile : "Settings"
    IniWrite value, iniPath, section, name
}

ProfileList() {
    list := ["Default"]
    Loop Parse IniRead(iniPath), "`n", "`r" {
        if (SubStr(A_LoopField, 1, 4) = "Rod.")
            list.Push(SubStr(A_LoopField, 5))
    }
    return list
}

; Puts a profile's rod settings into cfg
LoadProfile(name) {
    found := false
    for entry in ProfileList() {
        if (entry = name)
            found := true
    }
    cfg.ActiveProfile := found ? name : "Default"
    section := (cfg.ActiveProfile = "Default") ? "Settings" : "Rod." cfg.ActiveProfile
    for pair in rodDefaults {
        key := pair[1]
        raw := IniRead(iniPath, section, key, "")
        if (raw = "")
            raw := IniRead(iniPath, "Settings", key, "")
        cfg.%key% := (raw = "") ? pair[2] : CleanValue(raw, pair[2], key)
    }
}

SwitchProfile(name) {
    global rodSpot
    RevertTrial()
    LoadProfile(name)
    IniWrite cfg.ActiveProfile, iniPath, "Settings", "ActiveProfile"
    ResetTuner()
    rodSpot := -1
    RebuildPanel()
}

; ============================================================
;  Hotkeys (changeable in settings)
; ============================================================
; true while the settings window (or one of its pop-ups) is in front, so keys can be typed there
SettingsActive(*) => settingsWin && WinActive("ahk_pid " myPid)
; none of these work while you're typing in chat
InGame(*) => !chatting && WinActive(Game)
InSession(*) => running && !chatting && WinActive(Game)
InGameOrMine(*) => ((!chatting && WinActive(Game)) || WinActive("ahk_pid " myPid)) && !SettingsActive()
CanChat(*) => running && WinActive(Game)
InChat(*) => chatting && WinActive(Game)
NotInSettings(*) => !SettingsActive()
; an F key can quit from anywhere; any other key only works in Roblox or the macro windows
QuitContext() => RegExMatch(cfg.KeyQuit, "i)^F\d+$") ? NotInSettings : InGameOrMine

KeyTable() => [[cfg.KeyStart, InGame, StartKey], [cfg.KeyPause, InSession, PauseKey],
    [cfg.KeyHelp, InGameOrMine, HelpKey], [cfg.KeySettings, InGameOrMine, SettingsKey],
    [cfg.KeyQuit, QuitContext(), QuitKey]]

RegisterKeys() {
    for entry in KeyTable() {
        HotIf entry[2]
        Hotkey entry[1], entry[3], "On"
    }
    HotIf
}

UnregisterKeys() {
    for entry in KeyTable() {
        HotIf entry[2]
        try Hotkey entry[1], "Off"
    }
    HotIf
}

; At start-up: if a key in the settings file is unusable, go back to the usual keys
SetupHotkeys() {
    problem := KeyProblem([cfg.KeyStart, cfg.KeyPause, cfg.KeyHelp, cfg.KeySettings, cfg.KeyQuit])
    if (problem = "") {
        try {
            RegisterKeys()
            return
        }
        UnregisterKeys()
        problem := "A key name in the settings file isn't recognised."
    }
    MsgBox problem "`nThe usual hotkeys are being used instead."
    for pair in otherDefaults {
        key := pair[1]
        if (SubStr(key, 1, 3) = "Key") {
            cfg.%key% := pair[2]
            IniWrite pair[2], iniPath, "Settings", key
        }
    }
    RegisterKeys()
}

; Returns "" if the five keys are usable, otherwise what's wrong
KeyProblem(keys) {
    used := Map()
    for key in keys {
        if (key = "")
            return "Every action needs a key."
        bare := RegExReplace(key, "^[\^!+#<>*~$]+")
        for taken in ["Enter", "NumpadEnter", "i", "o", "\", "/", "LButton", "RButton"] {
            if (bare = taken)
                return PrettyKey(key) " is used by the macro or the game, so pick another key."
        }
        if used.Has(StrLower(key))
            return PrettyKey(key) " is set for two actions."
        used[StrLower(key)] := true
    }
    return ""
}

PrettyKey(key) {
    bare := RegExReplace(key, "^[\^!+#<>*~$]+")
    mods := SubStr(key, 1, StrLen(key) - StrLen(bare))
    text := (InStr(mods, "^") ? "Ctrl+" : "") (InStr(mods, "!") ? "Alt+" : "")
        . (InStr(mods, "+") ? "Shift+" : "") (InStr(mods, "#") ? "Win+" : "")
    return text (StrLen(bare) = 1 ? StrUpper(bare) : bare)
}

KeyLine() => PrettyKey(cfg.KeyStart) " start/end   " PrettyKey(cfg.KeyPause) " pause   "
    . PrettyKey(cfg.KeySettings) " settings   " PrettyKey(cfg.KeyHelp) " help   " PrettyKey(cfg.KeyQuit) " quit"

StartKey(*) {
    if running
        EndSession("Stopped by you")
    else
        StartSession()
}
PauseKey(*) => SetPaused(!paused)
HelpKey(*) => ShowHelp()
SettingsKey(*) => OpenSettings()
QuitKey(*) => ExitApp()

; ============================================================
;  Pausing while you chat
; ============================================================
; "/" opens Roblox chat. Pause, or the macro's Enter presses would send half a message.
ChatOpened(*) {
    global chatting, warning
    if !running
        return
    chatting := true
    SetPaused(true)
    SetState("Paused for chat", "warn")
    warning := "Send with Enter (or click the game), then press " PrettyKey(cfg.KeyPause) " to carry on."
    ChatKeys("On")
    UpdatePanel()
}

; These close the chat box. They are only switched on while it's open.
ChatKeys(state) {
    HotIf InChat
    for key in ["~Enter", "~NumpadEnter", "~Escape", "~LButton"]
        Hotkey key, ChatClosed, state
    HotIf
}

ChatClosed(*) {
    global warning
    if !chatting
        return
    ForgetChat()
    SetState("Paused - press " PrettyKey(cfg.KeyPause), "warn")
    warning := "Press " PrettyKey(cfg.KeyPause) " to carry on fishing."
    UpdatePanel()
}

ForgetChat() {
    global chatting
    if !chatting
        return
    chatting := false
    ChatKeys("Off")
}

Cleanup(*) {
    Hold(false)
    if running {
        StopClock()
        SaveTotals()
        WriteHistory("Macro closed")
    }
    try FileDelete readPath
    try FileDelete sendPath
    DllCall("ReleaseDC", "Ptr", 0, "Ptr", screenDC)
    DllCall("winmm\timeEndPeriod", "UInt", 1)
    return 0
}

Active() => running && !paused && WinActive(Game)

Hold(down) {
    global holding
    if (down = holding)
        return
    holding := down
    Click down ? "Down" : "Up"
}

; ============================================================
;  Sessions, statistics and all-time totals
; ============================================================
ResetStats() {
    global stats
    stats := {caught: 0, lost: 0, unsure: 0, recasts: 0, streak: 0, best: 0, failed: 0, activeMs: 0,
        since: 0, last: [], reelMs: 0, reelCount: 0, waitMs: 0, waitCount: 0,
        reequips: 0, tuneTried: 0, tuned: Map(), rods: Map(), started: "", written: false,
        catchTimes: [], bestHour: 0, strong: 0, seen: Map(), heaviest: 0, heaviestName: "", quest: "",
        questDone: false, bait: -1, baitWarned: false, level: -1, levelStart: -1, levelMarks: [],
        money: -1, moneyStart: -1, bests: 0, bestAt: -100000, orphanAt: -100000, bestSeen: Map(),
        casts: 0, baitCasts: 0, baitMaybe: -1, baitHits: 0}
}

LoadTotals() {
    total := {}
    for key in ["Sessions", "Caught", "Lost", "Unsure", "Recasts", "BestStreak", "Seconds"] {
        raw := IniRead(totalsPath, "T", key, "0")
        total.%key% := IsNumber(raw) ? Number(raw) : 0
    }
    return total
}

; Totals = what was there before this session + this session so far
NowTotals() {
    if !totalsBase.HasOwnProp("Sessions")
        return LoadTotals()
    return {Sessions: totalsBase.Sessions, Caught: totalsBase.Caught + stats.caught,
        Lost: totalsBase.Lost + stats.lost, Unsure: totalsBase.Unsure + stats.unsure,
        Recasts: totalsBase.Recasts + stats.recasts, BestStreak: Max(totalsBase.BestStreak, stats.best),
        Seconds: totalsBase.Seconds + SessionMs() // 1000}
}

SaveTotals() {
    total := NowTotals()
    for key in ["Sessions", "Caught", "Lost", "Unsure", "Recasts", "BestStreak", "Seconds"]
        IniWrite total.%key%, totalsPath, "T", key
    UpdateRecords()
}

TotalsText() {
    total := NowTotals()
    judged := total.Caught + total.Lost
    return "All-time: " total.Caught " caught, " total.Lost " lost"
        . (judged ? " (" Round(100 * total.Caught / judged) "%)" : "")
        . "`n" total.Sessions " sessions, " Clock(total.Seconds * 1000) " fishing, best streak " total.BestStreak
}

; Caught and lost for each rod profile, kept in the totals file
AddRodResult(caught) {
    section := "Rod." cfg.ActiveProfile
    key := caught ? "Caught" : "Lost"
    count := IniRead(totalsPath, section, key, "0")
    IniWrite (IsNumber(count) ? Number(count) : 0) + 1, totalsPath, section, key
}

RodTotalsText() {
    if !FileExist(totalsPath)
        return ""
    text := ""
    shown := 0
    Loop Parse IniRead(totalsPath), "`n", "`r" {
        if (SubStr(A_LoopField, 1, 4) != "Rod.")
            continue
        shown += 1
        if (shown > 8) {
            text .= "`n  (more in fisch_totals.ini)"
            break
        }
        caught := IniRead(totalsPath, A_LoopField, "Caught", "0") + 0
        lost := IniRead(totalsPath, A_LoopField, "Lost", "0") + 0
        text .= "`n  " SubStr(A_LoopField, 5) ":  " caught " caught, " lost " lost"
            . (caught + lost ? " (" Round(100 * caught / (caught + lost)) "%)" : "")
    }
    return text = "" ? "" : "By rod:" text
}

ResetTotals(label) {
    global totalsBase
    win := settingsWin
    win.Opt("+OwnDialogs")
    if running {
        MsgBox "End the session first (" PrettyKey(cfg.KeyStart) " in Roblox), then reset.", "Reset totals", "Icon!"
        return
    }
    answer := MsgBox("Reset all-time totals, personal bests, the top 15 and the totals for each rod?`n`nThis can't be undone. "
        . "Your history file and settings are kept.", "Reset totals", "YesNo Icon! Default2")
    if (answer != "Yes" || settingsWin != win)
        return
    if FileExist(totalsPath)
        FileDelete totalsPath
    IniWrite 1, totalsPath, "Best", "Seeded"      ; don't bring old bests back from the history file
    totalsBase := {}
    label.Value := TotalsText()
}

HistoryHeader() => "Date,Started,Ended,Rod profile,Minutes fishing,Caught,Lost,Unreadable,Catch rate %,"
    . "Catches per hour,Recasts,Best streak,Average reel s,Average bite wait s,Rod re-equips,"
    . "Auto-tune changes,Why it ended`r`n"

; Adds one line for the session that has just ended
WriteHistory(reason) {
    global warning
    if (stats.written || stats.started = "")
        return
    stats.written := true
    rods := ""
    for name in stats.rods
        rods .= (rods = "" ? "" : " + ") name
    judged := stats.caught + stats.lost
    ms := SessionMs()
    fields := [FormatTime(stats.started, "yyyy-MM-dd"), FormatTime(stats.started, "HH:mm"), FormatTime(, "HH:mm"),
        rods = "" ? cfg.ActiveProfile : rods, Format("{:.1f}", ms / 60000), stats.caught, stats.lost, stats.unsure,
        judged ? Round(100 * stats.caught / judged) : "", ms >= 60000 ? PerHour() : "", stats.recasts, stats.best,
        stats.reelCount ? Format("{:.1f}", stats.reelMs / stats.reelCount / 1000) : "",
        stats.waitCount ? Format("{:.1f}", stats.waitMs / stats.waitCount / 1000) : "",
        stats.reequips, TuneText("; "), reason]
    line := ""
    for index, value in fields
        line .= (index > 1 ? "," : "") '"' StrReplace(value, '"', '""') '"'
    line .= "`r`n"
    try {
        if !FileExist(historyPath)
            FileAppend HistoryHeader(), historyPath, "UTF-8"
        FileAppend line, historyPath, "UTF-8"
    } catch {
        ; usually because it's open in Excel, so don't lose the session
        spare := "fisch_history_" FormatTime(, "yyyyMMdd-HHmmss") ".csv"
        try FileAppend HistoryHeader() line, A_ScriptDir "\" spare, "UTF-8"
        warning := "History file was busy, so this session went to " spare
    }
}

OpenPath(path) {
    settingsWin.Opt("-AlwaysOnTop +OwnDialogs")      ; don't sit on top of what opens
    try
        Run '"' path '"'
    catch
        MsgBox "Windows couldn't open:`n" path, "Open", "Icon!"
}

OpenHistory() {
    if FileExist(historyPath) {
        OpenPath(historyPath)
    } else {
        settingsWin.Opt("+OwnDialogs")
        MsgBox "There's no history yet. A line is added each time a session ends.", "History", "Iconi"
    }
}

OpenShots() {
    DirCreate shotFolder
    OpenPath(shotFolder)
}

OpenCatches() {
    DirCreate catchFolder
    OpenPath(catchFolder)
}

; Keeps the old history under a dated name and starts an empty one
NewHistory() {
    win := settingsWin
    win.Opt("+OwnDialogs")
    answer := MsgBox("Start a new history file?`n`nThe current one is kept, renamed with today's date.",
        "New history file", "YesNo Icon? Default2")
    if (answer != "Yes" || settingsWin != win)
        return
    kept := "fisch_history_old_" FormatTime(, "yyyyMMdd-HHmmss") ".csv"
    win.Opt("+OwnDialogs")
    try {
        if FileExist(historyPath)
            FileMove historyPath, A_ScriptDir "\" kept
        else
            kept := ""
        FileAppend HistoryHeader(), historyPath, "UTF-8"
    } catch {
        MsgBox "Couldn't do that. Close the history file if it's open, then try again.", "New history file", "Icon!"
        return
    }
    MsgBox "New history file started." (kept = "" ? "" : "`nThe old one is now " kept), "New history file", "Iconi"
}

StartSession() {
    global running, paused, stopReason, warning, enterStreak, blindCasts, rodSpot, rodMisses, totalsBase
    if busy
        return
    StopAlarm()
    StopSound()          ; in case a long sound is still playing
    ForgetChat()
    ResetStats()
    stats.started := A_Now
    totalsBase := LoadTotals()
    totalsBase.Sessions += 1
    reel.open := false
    paused := false
    stopReason := ""
    warning := ""
    enterStreak := 0
    blindCasts := 0
    rodSpot := -1
    rodMisses := 0
    reader.failed := ""
    reader.errors := 0
    reader.last := Map()
    reader.catchPending := false
    reader.rodDue := true
    live.rod := ""
    live.last := ""
    live.at := 0
    live.shakeAt := 0
    running := true
    SetTimer Run1, -1    ; run separately so the hotkeys still work
}

EndSession(reason) {
    global running, stopReason
    if !running
        return
    stopReason := reason
    running := false
    Hold(false)
}

SetPaused(on) {
    global paused, warning
    if (!running || on = paused)
        return
    paused := on
    if on {
        Hold(false)
        StopClock()
        SetState("Paused - press " PrettyKey(cfg.KeyPause), "warn")
    } else {
        CloseWindows()
        if InStr(warning, "carry on")
            warning := ""
        stats.since := A_TickCount
        reader.rodDue := true       ; you may have changed rods
        SetState("Resuming", "warn")
    }
    SetClickThrough()
}

StopClock() {
    if stats.since
        stats.activeMs += A_TickCount - stats.since
    stats.since := 0
}

SessionMs() => stats.activeMs + (stats.since ? A_TickCount - stats.since : 0)

Rate() {
    total := stats.caught + stats.lost
    return total ? Round(100 * stats.caught / total) "%" : "-"
}

LastRate() {
    if !stats.last.Length
        return "-"
    good := 0
    for result in stats.last
        good += result
    return Round(100 * good / stats.last.Length) "%"
}

PerHour() {
    ms := SessionMs()
    return ms >= 60000 ? Round(stats.caught * 3600000 / ms) : "-"
}

AverageSeconds(ms, count) => count ? Format("{:.1f} s", ms / count / 1000) : "-"

Clock(ms) {
    seconds := ms // 1000
    return Format("{:02}:{:02}:{:02}", seconds // 3600, Mod(seconds // 60, 60), Mod(seconds, 60))
}

; ============================================================
;  Main loop
; ============================================================
Run1() {
    global running, busy
    busy := true
    CloseWindows()
    sizeWarned := CheckSize()
    ShowPanel()
    SetClickThrough()
    SaveTotals()
    if !sizeWarned
        PlayTune("start")
    CheckRodAtStart()
    if cfg.Speak
        Voice()               ; loading it now avoids a hiccup the first time it speaks
    FirstReadings()
    stats.since := A_TickCount
    while running {
        if !WinExist(Game) {
            EndSession("Roblox closed")
            break
        }
        if (!paused && !WinActive(Game))
            SetPaused(true)          ; clicked away: pause
        if paused {
            Sleep 100
            continue
        }
        if (cfg.StopAfterMinutes > 0 && SessionMs() >= cfg.StopAfterMinutes * 60000) {
            EndSession("Time limit reached")
            break
        }
        if (cfg.StopAfterCatches > 0 && stats.caught >= cfg.StopAfterCatches) {
            EndSession("Catch limit reached")
            break
        }
        if CheckDisconnect()
            break
        SetCamera()
        if Active()
            Cycle()
    }
    Hold(false)
    StopClock()
    running := false
    ForgetChat()
    alarm := IsProblem(stopReason)
    SetState(alarm ? stopReason : "Stopped", "bad")
    SetClickThrough()
    GraphHide()
    if (stopReason != "Disconnected" && WinActive(Game)) {
        if reader.catchPending
            ReadCatches()
        ReadWallet()
    }
    SaveTotals()
    WriteHistory(stopReason = "" ? "Finished" : stopReason)
    if (alarm || stopReason = "Roblox closed")
        Notify("DiscordProblems", "Fishing stopped: " stopReason)
    UpdatePanel()
    PlayTune(alarm ? "alarm" : "stop")
    if alarm
        SetTimer Say.Bind("Fishing stopped. " stopReason), -1500     ; after the alarm beeps
    ShowSummary()
    if alarm
        StartAlarm()
    busy := false
}

IsProblem(reason) => reason = "Safety stop" || reason = "Disconnected" || reason = "Rod not equipped"

; A problem alarm repeats every 5 seconds until you dismiss it
StartAlarm() {
    global alarmOn
    if (!cfg.Sounds || !cfg.Volume || cfg.SoundAlarm = "none" || running)
        return
    alarmOn := true
    SetTimer RepeatAlarm, 5000
}

RepeatAlarm() {
    if alarmOn
        PlayTune("alarm")
}

StopAlarm() {
    global alarmOn
    if !alarmOn
        return
    alarmOn := false
    SetTimer RepeatAlarm, 0
    StopSound()
}

; One cast, shake and reel
Cycle() {
    global warning, rodMisses
    stats.rods[cfg.ActiveProfile] := true
    if (ReelShowing() || (reel.open && FrameShowing())) {
        if !reel.open
            NewReel()
        reel.interrupted := false
    } else {
        if reel.open {
            if reel.interrupted {
                stats.unsure += 1      ; it ended while paused, so the result is unknown
                reel.open := false
            } else {
                FinishReel()
            }
        }
        CheckRodProfile()
        if !Active()
            return
        SetState("Casting")
        began := A_TickCount
        Cast()
        Sleep cfg.SinkWaitMs
        SetState("Shaking")
        if !ShakePhase() {
            if !Active()
                return
            FailedCast()
            return
        }
        stats.waitMs += A_TickCount - began
        stats.waitCount += 1
        rodMisses := 0
        if InStr(warning, "equipped")
            warning := ""
        NewReel()
    }
    stats.failed := 0
    SetState("Reeling")
    ParkMouse()          ; so reeling clicks don't land on a menu button
    GraphShow()
    began := Millis()
    Reel1()
    GraphHide()
    spent := Millis() - began
    if !Active() {
        reel.ms += spent
        reel.interrupted := true
        return           ; paused or stopped mid-reel, so don't count it yet
    }
    reel.ms += Max(0, spent - cfg.ReelEndMs)
    Sleep cfg.RecastDelayMs
    if (ReelShowing() || FrameShowing())
        return           ; same reel still going, the next cycle carries on
    if (cfg.DisconnectCheck && DisconnectScreen() != "") {
        reel.open := false
        return           ; cut off by a disconnect, so don't count it
    }
    FinishReel()
    if !cfg.AutoRecast
        EndSession("One reel finished")
}

; A cast that never reached a reel
FailedCast() {
    global warning
    stats.recasts += 1
    stats.failed += 1
    SaveTotals()
    if (stats.failed = 1)
        SaveShot("no-reel")
    if CheckRod()
        return
    if (cfg.SafetyRecasts > 0 && stats.failed >= cfg.SafetyRecasts) {
        warning := stats.failed " casts in a row with no reel. Check your rod and connection."
        SaveShot("safety-stop")
        EndSession("Safety stop")
    } else if !cfg.AutoRecast {
        EndSession("One cast finished")
    }
}

NewReel() {
    reel.open := true
    reel.progress := -1
    reel.frames := 0
    reel.inside := 0
    reel.shot := false
    reel.ms := 0
    reel.interrupted := false
    reel.lineAt := Millis()
    reel.progressAt := 0
    reel.ignored := 0
    reel.gaps := 0
    reel.trace := []
    reel.strong := false
    frame.lastLine := -1
    GraphReset()
}

; A fish is only lost if the progress bar drains away to nearly nothing
FinishReel() {
    reel.open := false
    stats.reelMs += reel.ms
    stats.reelCount += 1
    if (reel.progress < 0) {
        stats.unsure += 1
        SaveTotals()
        return
    }
    caught := reel.progress >= 0.2
    if (!caught || reel.progress < 0.5 || reel.ignored || reel.gaps)
        LogReel(caught)
    if !caught
        SaveShot("counted-lost")      ; shows the screen just after, to check the verdict
    if caught {
        stats.caught += 1
        stats.streak += 1
        stats.best := Max(stats.best, stats.streak)
        NoteCatchTime()
        reader.catchPending := true      ; read the catch message after the next cast
        if (cfg.SpeakEvery > 0 && Mod(stats.caught, cfg.SpeakEvery) = 0)
            Say(stats.caught " fish caught")
    } else {
        stats.lost += 1
        stats.streak := 0
    }
    stats.last.Push(caught ? 1 : 0)
    if (stats.last.Length > 20)
        stats.last.RemoveAt(1)
    SaveTotals()
    AddRodResult(caught)
    if (cfg.AutoTune && reel.frames >= 10)
        TuneReel((caught ? 0.5 : 0) + 0.5 * reel.inside / reel.frames)
}

; Keeps the latest trustworthy progress reading
NoteProgress(level, now) {
    static previous := -2
    if (!reel.trace.Length || Abs(level - previous) >= 0.02) {
        previous := level
        reel.trace.Push(level)
        if (reel.trace.Length > 30)
            reel.trace.RemoveAt(1)
    }
    if (level < 0)
        return
    ; the bar drains gradually, so a sudden fall is a bad reading (a flash or fade)
    if (reel.progress >= 0 && level < reel.progress - (0.12 + (now - reel.progressAt) * 0.0008)) {
        reel.ignored += 1
        return
    }
    reel.progress := level
    reel.progressAt := now
}

; Notes down doubtful reels so a wrong count can be traced. Stays under about 40 KB.
LogReel(caught) {
    path := A_ScriptDir "\fisch_reel_log.txt"
    text := FormatTime(, "dd/MM HH:mm:ss") (caught ? "  caught" : "  LOST") "  last=" Round(reel.progress * 100)
        . "%  seconds=" Format("{:.1f}", reel.ms / 1000) "  frames=" reel.frames "  line gaps=" reel.gaps
        . "  sudden falls ignored=" reel.ignored "`r`n  readings:"
    for level in reel.trace
        text .= " " (level < 0 ? "?" : Round(level * 100))
    try {
        if (FileExist(path) && FileGetSize(path) > 40000)
            FileDelete path
        FileAppend text "`r`n", path
    }
}

; ============================================================
;  Auto-tuning: reel lead, fish prediction and hover zone, one at a time
; ============================================================
TuneReel(score) {
    tune.sum += score
    tune.count += 1
    if (tune.count < cfg.TuneBlock)
        return
    result := tune.sum / tune.count
    tune.sum := 0
    tune.count := 0
    name := tuneList[tune.index][1]
    if tune.testing {
        stats.tuneTried += 1
        if (result <= tune.score + 0.02) {
            ; no clear gain: put it back, and move on to the next setting
            cfg.%name% := tune.kept
            tune.dirs[tune.index] := -tune.dirs[tune.index]
            tune.testing := false
            tune.index := Mod(tune.index, tuneList.Length) + 1
            return
        }
        SaveKey(name, cfg.%name%)      ; it helped, so keep it
        RecordTune(name, tune.kept, cfg.%name%)
        entries := TuneLog()
        entries.Push([cfg.ActiveProfile, name, tune.kept, cfg.%name%])
        SaveTuneLog(entries)
    }
    tune.score := result
    StartTrial()
}

; Remember where each value started this session and where it ended up
RecordTune(name, before, after) {
    id := cfg.ActiveProfile "|" name
    if stats.tuned.Has(id)
        stats.tuned[id].to := after
    else
        stats.tuned[id] := {profile: cfg.ActiveProfile, name: name, from: before, to: after}
}

TuneText(separator) {
    labels := Map("LeadMs", "Reel lead", "FishLeadMs", "Fish prediction", "HoverPx", "Hover zone")
    text := ""
    for id, change in stats.tuned {
        if (change.from = change.to)
            continue
        text .= (text = "" ? "" : separator) labels[change.name] " " change.from " -> " change.to
        if (stats.rods.Count > 1)
            text .= " (" change.profile ")"
    }
    return text
}

; A setting's proven value, ignoring one that is only being tried out
Proven(name) => (tune.testing && tuneList[tune.index][1] = name) ? tune.kept : cfg.%name%

StartTrial() {
    item := tuneList[tune.index]
    name := item[1]
    tune.kept := cfg.%name%
    trial := tune.kept + tune.dirs[tune.index] * item[2]
    if (trial < item[3] || trial > item[4]) {
        tune.dirs[tune.index] := -tune.dirs[tune.index]
        trial := tune.kept + tune.dirs[tune.index] * item[2]
    }
    cfg.%name% := Max(item[3], Min(item[4], trial))
    tune.testing := true
}

; Undo a value that is only being tried out
RevertTrial() {
    if !tune.testing
        return
    name := tuneList[tune.index][1]
    cfg.%name% := tune.kept
    tune.testing := false
}

ResetTuner() {
    tune.testing := false
    tune.sum := 0
    tune.count := 0
}

; ============================================================
;  Rod and disconnect checks
; ============================================================
; The equipped hotbar slot has a thin white outline. Returns where it is, or -1.
FindHighlight() {
    if !GameRect(&cx, &cy, &w, &h)
        return -1
    left := Round(w * 500 / 1919)
    if !Grab(hotImg, cx + left, cy + Round(h * 1000 / 1079), Round(w * 920 / 1919), Round(h * 22 / 1079))
        return -1
    low := w * 55 / 1919
    high := w * 80 / 1919
    row := 0
    while (row < hotImg.h) {
        run := 0
        x := 0
        while (x <= hotImg.w) {
            white := false
            if (x < hotImg.w) {
                c := NumGet(hotImg.bits, (row * hotImg.w + x) * 4, "UInt")
                white := (c >> 16 & 255) >= 245 && (c >> 8 & 255) >= 245 && (c & 255) >= 245
            }
            if white {
                run += 1
            } else {
                if (run >= low && run <= high)
                    return left + x - run // 2
                run := 0
            }
            x += 1
        }
        row += 1
    }
    return -1
}

CheckRodAtStart() {
    global warning
    if (cfg.RodCheck && WinActive(Game) && !ReelShowing() && FindHighlight() < 0)
        warning := "No hotbar slot looks selected. Is your rod equipped?"
}

; Is the white outline where the rod was last seen?
RodSeen() {
    spot := FindHighlight()
    return spot >= 0 && (rodSpot < 0 || Abs(spot - rodSpot) <= 20)
}

; Presses the rod's number key. A number key also unequips, so if the outline
; doesn't appear, press once more to leave things as they were.
ReEquipRod() {
    if (cfg.RodKey < 1 || cfg.RodKey > 9)
        return false
    Loop 2 {
        if !Active()
            return false
        Tap(String(Round(cfg.RodKey)))
        Sleep 700
        if (Active() && RodSeen())
            return true
    }
    return false
}

; After a failed cast: is the rod still equipped? Returns true if it ended the session.
CheckRod() {
    global rodMisses, warning
    if (!cfg.RodCheck || !Active())
        return false
    if (cfg.DisconnectCheck && DisconnectScreen() != "")
        return false          ; not a rod problem, and the disconnect check will stop it
    if RodSeen() {
        rodMisses := 0
        return false
    }
    if ReEquipRod() {
        rodMisses := 0
        stats.reequips += 1
        warning := "Your rod was unequipped, so it was put back on."
        return false
    }
    if !Active()
        return false
    rodMisses += 1
    warning := "Your rod doesn't look equipped."
    ; only stop if the outline was seen earlier, so we know the check works here
    if (rodMisses < 2 || rodSpot < 0) {
        PlayTune("warn")
        return false
    }
    SaveShot("rod-not-equipped")
    EndSession("Rod not equipped")
    return true
}

LooksLikeLoading() {
    if !GameRect(&cx, &cy, &w, &h)
        return false
    misses := 0
    for point in loadingPoints {
        c := PixelGetColor(Round(w * point[1]), Round(h * point[2]))
        target := point[3]
        if (Abs((c >> 16 & 255) - (target >> 16 & 255)) > 6 || Abs((c >> 8 & 255) - (target >> 8 & 255)) > 6
            || Abs((c & 255) - (target & 255)) > 6) {
            misses += 1
            if (misses > 1)
                return false
        }
    }
    return true
}

; The title screen: white FISCH logo and fish on a dark background
LooksLikeTitle() {
    if !GameRect(&cx, &cy, &w, &h)
        return false
    misses := 0
    for point in titleDark {
        c := PixelGetColor(Round(w * point[1]), Round(h * point[2]))
        if ((c >> 16 & 255) > 75 || (c >> 8 & 255) > 75 || (c & 255) > 75) {
            misses += 1
            if (misses > 1)
                return false
        }
    }
    left := Round(w * 795 / 1919)
    top := Round(h * 372 / 1079)
    if !Grab(titleImg, cx + left, cy + top, Round(w * 1125 / 1919) - left, Round(h * 565 / 1079) - top)
        return false
    ; share of white in the lettering, then in the fish underneath
    letters := WhiteShare(0, 0, titleImg.w, Round(h * 133 / 1079))
    fishLogo := WhiteShare(Round(w * 90 / 1919), Round(h * 133 / 1079), Round(w * 240 / 1919), titleImg.h)
    return letters >= 0.12 && letters <= 0.40 && fishLogo >= 0.30 && fishLogo <= 0.70
}

WhiteShare(x0, y0, x1, y1) {
    white := 0
    total := 0
    y := y0
    while (y < y1) {
        x := x0
        while (x < x1) {
            c := NumGet(titleImg.bits, (y * titleImg.w + x) * 4, "UInt")
            if ((c >> 16 & 255) >= 235 && (c >> 8 & 255) >= 235 && (c & 255) >= 235)
                white += 1
            total += 1
            x += 4
        }
        y += 4
    }
    return total ? white / total : 0
}

; Roblox's "Disconnected" pop-up: a grey box in the middle with Leave and a white
; Reconnect button. The blurred scenery behind it doesn't matter.
LooksLikePopup() {
    if !GameRect(&cx, &cy, &w, &h)
        return false
    scale := h / 1079
    left := Round(w / 2 - 200 * scale)
    top := Round(h / 2 - 110 * scale)
    if !Grab(popImg, cx + left, cy + top, Round(400 * scale), Round(340 * scale))
        return false
    ; places along the button row, measured from the middle of the screen
    white := [20, 35, 50, 150, 170]          ; inside the Reconnect button
    grey := [-190, -160, -30, 0, 190]        ; the box around it and inside Leave
    rows := 0
    y := Round(40 * scale)
    while (y <= popImg.h) {
        if (y < popImg.h && PopupRow(y, white, grey, scale)) {
            rows += 1
        } else {
            ; the button is 36 rows tall, with plain grey box above it
            if (rows >= 24 * scale && rows <= 46 * scale
                && PopupRow(y - rows - Round(30 * scale), [], [-190, 0, 190], scale))
                return true
            rows := 0
        }
        y += 1
    }
    return false
}

PopupRow(y, white, grey, scale) {
    for offset in white {
        c := NumGet(popImg.bits, (y * popImg.w + Round((200 + offset) * scale)) * 4, "UInt")
        if ((c >> 16 & 255) < 245 || (c >> 8 & 255) < 245 || (c & 255) < 245)
            return false
    }
    for offset in grey {
        c := NumGet(popImg.bits, (y * popImg.w + Round((200 + offset) * scale)) * 4, "UInt")
        ; the box is exactly (57, 59, 61)
        if (Abs((c >> 16 & 255) - 57) > 6 || Abs((c >> 8 & 255) - 59) > 6 || Abs((c & 255) - 61) > 6)
            return false
    }
    return true
}

; "popup", "loading", "title" or "" if none of them is showing
DisconnectScreen() {
    if LooksLikePopup()
        return "popup"
    if LooksLikeLoading()
        return "loading"
    return LooksLikeTitle() ? "title" : ""
}

; Ends the session if one of these is seen twice
CheckDisconnect() {
    global warning
    static lastLook := 0, seen := 0
    if (!cfg.DisconnectCheck || !Active() || A_TickCount - lastLook < 600)
        return false
    if (A_TickCount - lastLook > 4000)
        seen := 0
    lastLook := A_TickCount
    found := DisconnectScreen()
    seen := (found = "") ? 0 : seen + 1
    if (found = "popup") {
        ; confirm straight away, so no more keys are pressed into the pop-up
        Sleep 150
        if (Active() && LooksLikePopup())
            seen := 2
    }
    if (seen < 2)
        return false
    seen := 0
    warning := found = "popup" ? "Roblox showed its 'Disconnected' pop-up."
        : "The " found " screen appeared, so you were probably disconnected."
    SaveShot("disconnected")
    EndSession("Disconnected")
    return true
}

; ============================================================
;  Casting and shaking
; ============================================================
Cast() {
    if !Active()
        return
    stats.casts += 1
    ParkMouse()
    Hold(true)
    Sleep (cfg.CastStyle = 2) ? cfg.LongCastMs : cfg.CastHoldMs
    Hold(false)
}

; Shakes until the reel appears (true), or gives up so we can recast (false)
ShakePhase() {
    global blindCasts, enterStreak, warning, rodSpot
    seen := false              ; has a SHAKE button appeared for this cast?
    lastSign := A_TickCount
    useClick := (cfg.ShakeMode = 2)
    enterFails := 0
    spotX := -999
    spotY := -999
    spotSince := 0
    clicked := false
    lastClick := 0
    TimedReadings()
    lastSign := A_TickCount
    while Active() {
        if ReelShowing() {
            blindCasts := 0
            return true
        }
        if CheckDisconnect()
            return false
        if !useClick
            PressEnter()
        if FindShake(&x, &y) && Active() {
            now := A_TickCount
            live.shakeAt := now
            live.shakeX := x
            live.shakeY := y
            if (!seen && cfg.RodCheck) {
                spot := FindHighlight()      ; remember where the equipped rod is
                if (spot >= 0)
                    rodSpot := spot
            }
            seen := true
            blindCasts := 0
            lastSign := now
            if (Abs(x - spotX) > 30 || Abs(y - spotY) > 30) {
                ; a new button. If we never had to click the last one, Enter works.
                if (!useClick && spotX >= 0 && !clicked) {
                    enterFails := 0
                    enterStreak := 0
                    if InStr(warning, "Enter")
                        warning := ""
                }
                spotX := x
                spotY := y
                spotSince := now
                clicked := false
            }
            ; click mode clicks at once; Enter mode gives Enter a chance first
            due := !clicked || now - lastClick >= cfg.ShakeRepeatMs
            if (!useClick && now - spotSince < cfg.EnterGiveUpMs)
                due := false
            if due {
                if (!useClick && !clicked) {
                    enterFails += 1
                    enterStreak += 1
                    if (enterStreak = 3) {
                        warning := "Enter isn't working. Press \ to turn on UI navigation."
                        PlayTune("warn")
                        SaveShot("enter-failed")
                    }
                    if (enterFails >= 2)
                        useClick := true    ; Enter isn't working, click from now on
                }
                ClickAt(x, y)
                clicked := true
                lastClick := A_TickCount
            }
        } else if !useClick {
            PressEnter()
        }
        limit := seen ? cfg.NoShakeMs : cfg.FirstShakeMs
        if (!seen && blindCasts >= 3)
            limit := 20000     ; can't see SHAKE here, so don't keep recasting
        if (A_TickCount - lastSign > limit) {
            if !seen
                blindCasts += 1
            return false
        }
        Sleep cfg.ShakeGapMs
    }
    return false
}

PressEnter() {
    if !Active()
        return
    Send "{Enter down}"
    Sleep 8
    Send "{Enter up}"
}

; Move the mouse to a clear patch of the screen
ParkMouse() {
    if !Active()
        return
    WinGetClientPos ,, &w, &h, Game
    MouseMove Round(w * 0.25), Round(h * 0.60)
}

; Click a spot. The tiny extra move helps Roblox notice the mouse is there.
ClickAt(x, y) {
    if !Active()
        return
    MouseMove x, y
    MouseMove 1, 0, 0, "R"
    Sleep 10
    Click "Down"
    Sleep 15
    Click "Up"
}

; ---------- Camera ----------
; First person, then back out. Only happens on the first F6.
SetCamera() {
    global cameraSet
    if cameraSet
        return
    SetState("Setting camera", "warn")
    Loop 40 {              ; more than enough taps of I to reach first person
        if !Active()
            return         ; stopped early, so do it again next time
        Tap("i")
    }
    Sleep 300
    Loop cfg.ZoomOutSteps {
        if !Active()
            return
        Tap("o")
    }
    Sleep 500
    cameraSet := true
}

Tap(key) {
    Send "{" key " down}"
    Sleep 40
    Send "{" key " up}"
    Sleep 80
}


; ============================================================
;  Status panel (drag it while stopped or paused)
; ============================================================
CurrentTheme() => themes[Max(1, Min(themes.Length, Round(cfg.Theme)))]

BuildPanel() {
    global panel
    wasCritical := A_IsCritical
    Critical
    theme := CurrentTheme()
    ; always on top, no title bar, never takes focus
    panel := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x08000000")
    panel.BackColor := theme.bg
    ui.rows := []
    ui.keys := 0
    if cfg.CompactPanel {
        panel.SetFont(FontSize(9) " bold c" theme.good, "Segoe UI")
        ui.state := panel.AddText("x12 y6 w" Sized(118), "")
        panel.SetFont(FontSize(9) " norm c" theme.text, "Segoe UI")
        width := Sized(400)
        left := 14 + Sized(118)
        ids := ChosenStats(["Caught", "Lost", "Rate", "Last20", "Recasts", "Streak", "PerHour", "Time",
            "ReelTime", "BiteWait", "Profile"], "Mini")
        if ids.Length {
            ; size the line to fit the longest values it is likely to hold
            control := panel.AddText("x" left " y6", SampleLine(ids))
            control.GetPos(, , &textWidth)
            ui.rows.Push({control: control, ids: ids})
            width := Max(width, left + textWidth + 12)
        }
        y := 6 + Sized(20)
        if cfg.MiniKeys {
            panel.SetFont(FontSize(8) " norm c" theme.muted, "Segoe UI")
            ui.keys := panel.AddText("x12 y" y, KeyLine())
            ui.keys.GetPos(, , &keyWidth)
            width := Max(width, keyWidth + 24)
            y += Sized(18)
        }
    } else {
        panel.SetFont(FontSize(11) " bold c" theme.good, "Segoe UI")
        ui.state := panel.AddText("x12 y6 w" Sized(344), "")
        panel.SetFont(FontSize(9) " norm c" theme.text, "Segoe UI")
        width := Sized(344) + 24
        y := 6 + Sized(24)
        for group in [["Caught", "Lost", "Rate", "Last20"], ["Recasts", "Streak", "PerHour"],
            ["Time", "ReelTime", "BiteWait"], ["Profile"]] {
            ids := ChosenStats(group, "Full")
            if !ids.Length
                continue          ; nothing ticked on this line, so leave it out
            ui.rows.Push({control: panel.AddText("x12 y" y " w" Sized(344), ""), ids: ids})
            y += Sized(18)
        }
        if cfg.FullKeys {
            panel.SetFont(FontSize(8) " norm c" theme.muted, "Segoe UI")
            y += 2
            ui.keys := panel.AddText("x12 y" y " w" Sized(344), "")
            y += Sized(18)
        }
    }
    panel.SetFont(FontSize(8) " norm c" theme.warn, "Segoe UI")
    ui.warn := panel.AddText("x12 y" y " w" (width - 24) " h" Sized(30), "")
    ui.width := width
    ui.height := y + Sized(30) + 4
    SetState(stateText, stateKind)
    UpdatePanel()
    ShowPanel()
    SetClickThrough()
    Critical wasCritical
}

; The text size setting, applied to a font size or a length
TextScale() => Max(80, Min(160, cfg.TextSize)) / 100
FontSize(points) => "s" Round(points * TextScale())
Sized(length) => Round(length * TextScale())

ChosenStats(ids, prefix) {
    chosen := []
    for id in ids {
        key := prefix id
        if cfg.%key%
            chosen.Push(id)
    }
    return chosen
}

SampleLine(ids) {
    samples := Map("Caught", "Caught 8888", "Lost", "Lost 888", "Rate", "100%", "Last20", "Last 20: 100%",
        "Recasts", "Recasts 888", "Streak", "Streak 8888", "PerHour", "888/h", "Time", "88:88:88",
        "ReelTime", "Reel 88.8 s", "BiteWait", "Bite wait 88.8 s", "Profile", cfg.ActiveProfile ", Quick, lead 888 (auto)")
    text := ""
    for id in ids
        text .= "|  " samples[id] "  "
    return text
}

StatText(id, compact) {
    switch id {
        case "Caught": return "Caught " stats.caught
        case "Lost": return "Lost " stats.lost
        case "Rate": return (compact ? "" : "Rate ") Rate()
        case "Last20": return "Last 20: " LastRate()
        case "Recasts": return "Recasts " stats.recasts
        case "Streak": return "Streak " stats.streak (compact ? "" : " (best " stats.best ")")
        case "PerHour": return compact ? PerHour() "/h" : "Per hour " PerHour()
        case "Time": return (compact ? "" : "Time ") Clock(SessionMs())
        case "ReelTime": return "Reel " AverageSeconds(stats.reelMs, stats.reelCount)
        case "BiteWait": return "Bite wait " AverageSeconds(stats.waitMs, stats.waitCount)
    }
    return cfg.ActiveProfile ", " (cfg.CastStyle = 2 ? "Long" : "Quick") ", lead " cfg.LeadMs
        . (cfg.AutoTune ? " (auto)" : "")
}

; With "hide when Roblox isn't in front" on, it also shows while a macro window is in use
PanelWanted() => cfg.ShowStatus && (!cfg.HideAway || WinActive(Game) || WinActive("ahk_pid " myPid)) ? true : false

RebuildPanel() {
    global panel
    wasCritical := A_IsCritical
    Critical
    if panel
        panel.Destroy()
    panel := 0
    GraphDestroy()        ; remade with the current colours at the next reel
    BuildPanel()
    BuildLive()
    Critical wasCritical
}

ShowPanel() {
    if !panel
        return
    if !PanelWanted() {
        panel.Hide()
        return
    }
    width := ui.width
    height := ui.height
    scale := A_ScreenDPI / 96
    left := 0
    top := 0
    w := A_ScreenWidth
    h := A_ScreenHeight
    if WinExist(Game) {
        WinGetClientPos &cx, &cy, &cw, &ch, Game
        if (cw > 400 && ch > 300) {
            left := cx
            top := cy
            w := cw
            h := ch
        }
    }
    ; usual spot: bottom left (the long one-line panel sits higher, clear of the hotbar)
    x := left + (cfg.CompactPanel ? 10 : 90)
    y := top + h - Round((cfg.CompactPanel ? 300 : height + 6) * scale)
    ; a spot you dragged it to, as long as it's still on a screen
    if (IsNumber(cfg.PanelX) && IsNumber(cfg.PanelY)) {
        minX := SysGet(76)
        minY := SysGet(77)
        if (cfg.PanelX > minX - 200 && cfg.PanelX < minX + SysGet(78) - 60
            && cfg.PanelY > minY - 20 && cfg.PanelY < minY + SysGet(79) - 30) {
            x := cfg.PanelX
            y := cfg.PanelY
        }
    }
    panel.Show("NoActivate x" x " y" y " w" width " h" height)
    WinSetTransparent Round(255 * Max(30, Min(100, cfg.PanelOpacity)) / 100), panel
    ; keep the panel out of screen captures so it can't confuse the detection
    DllCall("SetWindowDisplayAffinity", "Ptr", panel.Hwnd, "UInt", 0x11)
}

; Clicks pass through while fishing; the rest of the time you can drag them
SetClickThrough() {
    for window in [panel, live.win] {
        if window
            WinSetExStyle((running && !paused) ? "+0x20" : "-0x20", window)
    }
}

PanelMouseDown(wParam, lParam, msg, hwnd) {
    for window in [panel, live.win] {
        if (window && hwnd = window.Hwnd) {
            PostMessage 0xA1, 2, 0, , window     ; drag as if it had a title bar
            return 0
        }
    }
}

DragStarted(*) {
    global dragging
    dragging := A_TickCount
}

; Screen updates wait while a window is being dragged, so it moves smoothly
BeingDragged() => dragging && GetKeyState("LButton", "P")

PanelMoved(wParam, lParam, msg, hwnd) {
    global dragging
    dragging := 0
    if (live.win && hwnd = live.win.Hwnd) {
        WinGetPos &x, &y, , , live.win
        cfg.LiveX := x
        cfg.LiveY := y
        IniWrite x, iniPath, "Settings", "LiveX"
        IniWrite y, iniPath, "Settings", "LiveY"
    }
    if (panel && hwnd = panel.Hwnd) {
        WinGetPos &x, &y, , , panel
        cfg.PanelX := x
        cfg.PanelY := y
        IniWrite x, iniPath, "Settings", "PanelX"
        IniWrite y, iniPath, "Settings", "PanelY"
    }
}

SetState(text, kind := "good") {
    global stateText, stateKind
    stateText := text
    stateKind := kind
    if !panel
        return
    wasCritical := A_IsCritical
    Critical
    theme := CurrentTheme()
    size := FontSize(cfg.CompactPanel ? 9 : 11)
    ui.state.SetFont(size " bold c" theme.%kind%, "Segoe UI")    ; full font, or it shrinks
    ui.state.Value := text
    Critical wasCritical
}

; Update the "press X" wording after the keys change
RefreshStateText() {
    if paused
        SetState("Paused - press " PrettyKey(cfg.KeyPause), "warn")
    else if (!running && InStr(stateText, "Ready"))
        SetState("Ready - press " PrettyKey(cfg.KeyStart))
}

SetText(control, text) {
    if (control.Value != text)
        control.Value := text
}

UpdatePanel() {
    if (!panel || BeingDragged())
        return
    wasCritical := A_IsCritical
    Critical
    for row in ui.rows {
        text := ""
        for id in row.ids {
            if cfg.CompactPanel
                text .= "|  " StatText(id, true) "  "
            else
                text .= (text = "" ? "" : "   ") StatText(id, false)
        }
        SetText(row.control, text)
    }
    if ui.keys
        SetText(ui.keys, KeyLine())
    SetText(ui.warn, warning)
    ; hide or bring back the panel as you switch windows
    if (PanelWanted() != (DllCall("IsWindowVisible", "Ptr", panel.Hwnd) ? true : false))
        ShowPanel()
    Critical wasCritical
}

; ============================================================
;  Live view: what the macro is seeing while it fishes.
;  It only shows things already read, so it adds no scanning.
; ============================================================
BuildLive() {
    wasCritical := A_IsCritical
    Critical
    if live.win {
        live.win.Destroy()
        live.win := 0
    }
    live.lines := []
    if cfg.LiveView {
        theme := CurrentTheme()
        window := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x08000000")
        window.BackColor := theme.bg
        window.SetFont(FontSize(10) " bold c" theme.good, "Segoe UI")
        window.AddText("x10 y6 w" Sized(300), "Live view")
        window.SetFont(FontSize(9) " norm c" theme.text, "Segoe UI")
        y := 8 + Sized(20)
        ; one control per line, so only the lines that change are redrawn
        Loop 9 {
            live.lines.Push(window.AddText("x10 y" y " w" Sized(300) " h" Sized(18), ""))
            y += Sized(18)
        }
        window.SetFont(FontSize(8) " norm c" theme.muted, "Segoe UI")
        window.AddText("x10 y" (y + 2) " w" Sized(300) " h" Sized(17), "Drag me while stopped or paused.")
        live.win := window
        live.width := Sized(300) + 20
        live.height := y + Sized(17) + 8
        ShowLive()
        SetClickThrough()
        UpdateLive()
    }
    Critical wasCritical
}

LiveWanted() => cfg.LiveView && !testWin
    && (!cfg.HideAway || WinActive(Game) || WinActive("ahk_pid " myPid)) ? true : false

ShowLive() {
    if !live.win
        return
    if !LiveWanted() {
        live.win.Hide()
        return
    }
    left := 0
    top := 0
    tall := A_ScreenHeight
    if WinExist(Game) {
        WinGetClientPos &cx, &cy, &cw, &ch, Game
        if (cw > 400 && ch > 300) {
            left := cx
            top := cy
            tall := ch
        }
    }
    ; usual spot: down the left side, under the quest
    x := left + 10
    y := top + Round(tall * 170 / 1079)
    if (IsNumber(cfg.LiveX) && IsNumber(cfg.LiveY)) {
        minX := SysGet(76)
        minY := SysGet(77)
        if (cfg.LiveX > minX - 200 && cfg.LiveX < minX + SysGet(78) - 60
            && cfg.LiveY > minY - 20 && cfg.LiveY < minY + SysGet(79) - 30) {
            x := cfg.LiveX
            y := cfg.LiveY
        }
    }
    live.win.Show("NoActivate x" x " y" y " w" live.width " h" live.height)
    WinSetTransparent Round(255 * Max(30, Min(100, cfg.PanelOpacity)) / 100), live.win
    ; kept out of screen captures, so the macro and its screenshots can't see it
    DllCall("SetWindowDisplayAffinity", "Ptr", live.win.Hwnd, "UInt", 0x11)
}

UpdateLive() {
    if (!live.win || BeingDragged())
        return
    wasCritical := A_IsCritical
    Critical
    if (LiveWanted() != (DllCall("IsWindowVisible", "Ptr", live.win.Hwnd) ? true : false))
        ShowLive()
    if LiveWanted() {
        for index, text in LiveText()
            SetText(live.lines[index], text)
    }
    Critical wasCritical
}

; The nine lines of the live view
LiveText() {
    now := A_TickCount
    reeling := running && !paused && now - live.at < 600
    position := "Reel:  not reeling"
    gauge := "Progress:  -"
    if reeling {
        position := "Fish " Round(live.fish * 100) "% along,  bar "
            . (live.bar < 0 ? "not seen" : Round(live.bar * 100) "% (fish " (live.inside ? "inside)" : "outside)"))
        if (reel.progress >= 0)
            gauge := "Progress:  " Round(reel.progress * 100) "%"
    }
    shake := "SHAKE:  none seen yet"
    if live.shakeAt
        shake := "SHAKE:  last seen " Format("{:.0f}", (now - live.shakeAt) / 1000) " s ago at "
            . live.shakeX ", " live.shakeY
    bait := !cfg.BaitWarn ? "off" : stats.bait < 0 ? "-" : Commas(stats.bait)
    wallet := !cfg.Wallet ? "Level and C$:  off" : "Level:  " (stats.level < 0 ? "-" : stats.level)
        . "     C$:  " (stats.money < 0 ? "-" : Commas(stats.money))
    quest := !cfg.QuestAlert ? "off" : stats.quest = "" ? "-" : stats.quest . (stats.questDone ? " (caught)" : "")
    last := !CatchReadingOn() ? "off" : live.last = "" ? "-" : live.last
    return [position, gauge, shake, "Bait left:  " bait, wallet, "Quest fish:  " quest,
        "Held rod:  " (live.rod = "" ? "-" : live.rod), "Profile:  " cfg.ActiveProfile, "Last catch:  " last]
}

ToggleLive() {
    cfg.LiveView := cfg.LiveView ? 0 : 1
    IniWrite cfg.LiveView, iniPath, "Settings", "LiveView"
    BuildLive()
}

; ============================================================
;  Window size check and sounds
; ============================================================
CheckSize() {
    global warning
    if !WinExist(Game)
        return false
    WinGetClientPos ,, &w, &h, Game
    if (w < 400 || h < 300)
        return false            ; minimised
    if (Abs(w - 1920) > 8 || Abs(h - 1080) > 8) {
        warning := "Game window is " w "x" h ". This macro was built for 1920x1080 full screen."
        PlayTune("warn")
        return true
    } else if InStr(warning, "Game window") {
        warning := ""
    }
    return false
}

; kind is "start", "stop", "warn" or "alarm"
PlayTune(kind) {
    if !cfg.Sounds
        return
    key := "Sound" kind
    PlayChoice(cfg.%key%, kind, cfg.Volume)
}

; choice is "beep", "none" or the path of a sound file; volume is 0 to 100.
; Returns false only if a chosen file couldn't be played.
PlayChoice(choice, kind, volume) {
    if (choice = "none")
        return true
    StopSound()
    volume := Max(0, Min(100, volume))
    if !volume
        return true
    if (choice != "beep" && PlayFile(choice, volume))
        return true
    BeepTune(kind, volume)          ; also used if the file has gone or won't play
    return choice = "beep"
}

; Plays a file at the chosen volume, without holding up the macro
PlayFile(path, volume) {
    if !FileExist(path)
        return false
    if Mci('open "' path '" type mpegvideo alias fischsound')
        return false
    loudness := Round(1000 * (volume / 100) ** 2)     ; squared, so the slider feels even
    if (Mci("setaudio fischsound volume to " loudness) || Mci("play fischsound")) {
        StopSound()
        return false
    }
    return true
}

; Windows' media player commands. Returns 0 if the command worked.
Mci(command) => DllCall("winmm\mciSendStringW", "Str", command, "Ptr", 0, "UInt", 0, "Ptr", 0, "UInt")

StopSound() {
    Mci("close fischsound")
}

; The beeps are made here, because Windows' own beep has no volume control
BeepTune(kind, volume) {
    static made := Map()
    name := kind " " volume
    if !made.Has(name) {
        ; each part is [pitch, milliseconds]; pitch 0 is a short silence
        if (kind = "start")
            parts := [[660, 90], [880, 120]]
        else if (kind = "stop")
            parts := [[880, 90], [660, 120]]
        else if (kind = "warn")
            parts := [[440, 200]]
        else
            parts := [[880, 200], [0, 100], [880, 200], [0, 100], [880, 200]]
        made[name] := BeepWave(parts, volume)
    }
    ; flags: play from memory (4), no Windows default sound if it fails (2)
    DllCall("winmm\PlaySoundW", "Ptr", made[name], "Ptr", 0, "UInt", 6)
}

; Builds a small sound file in memory (mono, 16-bit)
BeepWave(parts, volume) {
    sampleRate := 22050
    lead := sampleRate * 30 // 1000            ; a moment of silence so the start isn't clipped
    total := lead
    for part in parts
        total += sampleRate * part[2] // 1000
    wave := Buffer(44 + total * 2, 0)
    NumPut("UInt", 0x46464952, "UInt", 36 + total * 2, "UInt", 0x45564157, "UInt", 0x20746D66, "UInt", 16,
        "UShort", 1, "UShort", 1, "UInt", sampleRate, "UInt", sampleRate * 2, "UShort", 2, "UShort", 16,
        "UInt", 0x61746164, "UInt", total * 2, wave)
    peak := 0.6 * 32767 * (volume / 100) ** 2
    offset := 44 + lead * 2
    for part in parts {
        count := sampleRate * part[2] // 1000
        Loop count {
            i := A_Index - 1
            if part[1] {
                fade := Min(1, i / 100, (count - 1 - i) / 100)     ; soft edges, no clicks
                NumPut("Short", Round(peak * fade * Sin(6.2831853 * part[1] * i / sampleRate)), wave, offset)
            }
            offset += 2
        }
    }
    return wave
}

; ============================================================
;  Pop-up windows: summary, help, checklist, self-test
; ============================================================
ThemedWindow(title, options := "+AlwaysOnTop +ToolWindow") {
    theme := CurrentTheme()
    win := Gui(options, title)
    win.BackColor := theme.bg
    win.SetFont("s10 norm c" theme.text, "Segoe UI")
    return win
}

CloseWindows() {
    CloseSummary()
    CloseHelp()
    CloseSettings()
    CloseChecklist()
    CloseSelfTest()
}

SummaryText() {
    text := "Time fishing:  " Clock(SessionMs())
        . "`nCaught:  " stats.caught
        . "`nLost:  " stats.lost
        . "`nCatch rate:  " Rate()
        . "`nLast " stats.last.Length " fish:  " LastRate()
        . "`nCatches per hour:  " PerHour()
        . "`nBest streak:  " stats.best
        . "`nRecasts:  " stats.recasts
        . "`nAverage reel time:  " AverageSeconds(stats.reelMs, stats.reelCount)
        . "`nWaiting for bites:  " Clock(stats.waitMs) " (average " AverageSeconds(stats.waitMs, stats.waitCount) ")"
    if stats.unsure
        text .= "`nUnreadable reels:  " stats.unsure
    if stats.reequips
        text .= "`nRod put back on:  " stats.reequips " times"
    if stats.bests
        text .= "`nNew highest weights:  " stats.bests
    if stats.strong
        text .= "`nLong fights (strong fish):  " stats.strong
    if stats.heaviest
        text .= "`nHeaviest fish:  " stats.heaviest " kg " stats.heaviestName
    if (cfg.BaitWarn && stats.bait >= 0)
        text .= "`nBait left:  " Commas(stats.bait)
    if cfg.Wallet {
        if (stats.level >= 0)
            text .= "`nLevel:  " stats.levelStart " -> " stats.level " (+" (stats.level - stats.levelStart) ")"
                . "`nNext level:  " NextLevelText()
        if (stats.money >= 0) {
            gained := stats.money - stats.moneyStart
            text .= "`nC$:  " Commas(stats.money) " (" (gained < 0 ? "-" : "+") Commas(Abs(gained)) ")"
        }
        if (stats.level < 0 && stats.money < 0 && stats.started != "")
            text .= "`nLevel and C$:  couldn't be read"
    }
    text .= "`nRod profile:  " cfg.ActiveProfile
        . "`nLead " Proven("LeadMs") ", fish prediction " Proven("FishLeadMs") ", hover " Proven("HoverPx")
    changes := TuneText("`n  ")
    if (changes != "")
        text .= "`n`nAuto-tune changes this session:`n  " changes
    else if !cfg.AutoTune
        text .= "`n`nAuto-tune is off."
    else if stats.tuneTried
        text .= "`n`nAuto-tune tried " stats.tuneTried " changes and kept none."
    else
        text .= "`n`nAuto-tune: not enough reels yet to judge a change."
    return text
}

; page 1 is this session, 2 the records, 3 the top 15
ShowSummary(page := 1, options := "NoActivate") {
    global summaryWin
    CloseSummary()
    summaryWin := ThemedWindow("Session summary")
    theme := CurrentTheme()
    view := {page: page}
    if (stats.started = "")
        heading := "No session yet since the macro was opened"
    else if running
        heading := "Session so far"
    else
        heading := stopReason = "" ? "Session finished" : stopReason
    view.names := [summaryWin.AddButton("xm w120", "This session"), summaryWin.AddButton("x+6 yp w120", "Records"),
        summaryWin.AddButton("x+6 yp w120", "Top 15")]
    summaryWin.SetFont("s12 bold c" theme.good)
    view.heading := summaryWin.AddText("xm w400", "")
    summaryWin.SetFont("s10 norm c" theme.text)
    view.titles := [heading, "Personal bests and all-time stats", "Heaviest catches"]
    view.texts := [stats.started = "" ? "Press " PrettyKey(cfg.KeyStart) " in Roblox to start one."
        : SummaryText(), RecordsText(), TopText()]
    ; the pages sit in the same place, and the buttons go below the tallest one
    first := summaryWin.AddText("xm y+8 w400", view.texts[1])
    first.GetPos(&left, &top, , &tallest)
    view.bodies := [first]
    Loop 2 {
        body := summaryWin.AddText("x" left " y" top " w400", view.texts[A_Index + 1])
        body.GetPos(, , , &tall)
        tallest := Max(tallest, tall)
        view.bodies.Push(body)
    }
    copy := summaryWin.AddButton("x" left " y" (top + tallest + 10) " w100", "Copy")
    copy.OnEvent("Click", (*) => CopySummary(copy, "Fisch - " view.titles[view.page] "`n" view.texts[view.page]))
    summaryWin.AddButton("x+8 yp w100", "Close").OnEvent("Click", (*) => DismissSummary())
    if (IsProblem(stopReason) && !running)
        summaryWin.AddButton("x+8 yp w100", "Stop alarm").OnEvent("Click", (*) => StopAlarm())
    view.copy := copy
    view.names[1].OnEvent("Click", (*) => ShowPage(view, 1))
    view.names[2].OnEvent("Click", (*) => ShowPage(view, 2))
    view.names[3].OnEvent("Click", (*) => ShowPage(view, 3))
    ShowPage(view, page)
    summaryWin.OnEvent("Close", (*) => DismissSummary())
    summaryWin.Show(options)
}

ShowPage(view, page) {
    view.page := page
    view.heading.Value := view.titles[page]
    view.copy.Text := "Copy"
    Loop 3 {
        view.bodies[A_Index].Visible := (A_Index = page)
        view.names[A_Index].Enabled := (A_Index != page)      ; the greyed one is the page you're on
    }
}

; Opened from the tray menu, help or settings
ShowRecords(page := 2) {
    SetPaused(true)
    ShowSummary(page, "")
}

DismissSummary() {
    StopSound()
    CloseSummary()
}

CopySummary(button, text, *) {
    A_Clipboard := StrReplace(text, "`n", "`r`n")
    button.Text := "Copied"
}

CloseSummary() {
    global summaryWin
    StopAlarm()
    if summaryWin {
        summaryWin.Destroy()
        summaryWin := 0
    }
}

; A plain window rather than a message box, so it never holds up the macro
ShowHelp() {
    global helpWin
    StopAlarm()
    SetPaused(true)
    if helpWin {
        helpWin.Show()
        return
    }
    helpWin := ThemedWindow("Fisch macro help")
    helpWin.AddText("xm w430", PrettyKey(cfg.KeyStart) "  -  start a session, or end it and see the summary`n"
        . PrettyKey(cfg.KeyPause) "  -  pause or resume (keeps your counts and clock)`n"
        . PrettyKey(cfg.KeySettings) "  -  settings and rod profiles`n"
        . PrettyKey(cfg.KeyHelp) "  -  this help`n"
        . PrettyKey(cfg.KeyQuit) "  -  close the macro`n`n"
        . "Before starting: equip your rod and press \ to turn on UI navigation.`n"
        . "Clicking away from Roblox pauses. Click back in and press " PrettyKey(cfg.KeyPause) ".`n"
        . "Pressing / to chat pauses too. Send your message, then press " PrettyKey(cfg.KeyPause) ".`n"
        . "Drag the status panel while stopped or paused to move it.`n"
        . "All-time totals are kept in fisch_totals.ini, history in fisch_history.csv.`n"
        . "Failure screenshots are saved in the fisch_failures folder, new highest weights in fisch_catches.`n`n"
        . TotalsText()
        . "`n" RodTotalsText() "`n`nVersion " version)
    helpWin.AddButton("xm w100", "Checklist").OnEvent("Click", (*) => ShowChecklist())
    helpWin.AddButton("x+8 yp w100", "Self-test").OnEvent("Click", (*) => StartSelfTest())
    helpWin.AddButton("x+8 yp w100", "Records").OnEvent("Click", (*) => ShowRecords())
    helpWin.AddButton("x+8 yp w100 Default", "Close").OnEvent("Click", (*) => CloseHelp())
    helpWin.OnEvent("Close", (*) => CloseHelp())
    helpWin.OnEvent("Escape", (*) => CloseHelp())
    helpWin.Show()
}

CloseHelp() {
    global helpWin
    if helpWin {
        helpWin.Destroy()
        helpWin := 0
    }
}

; ---------- First-run checklist ----------
ShowChecklist() {
    global checkWin
    SetPaused(true)
    CloseWindows()
    checkWin := ThemedWindow("Before you start")
    rows := {}
    rows.open := checkWin.AddText("xm w430", "")
    rows.size := checkWin.AddText("xm w430", "")
    rows.rod := checkWin.AddText("xm w430", "")
    rows.nav := checkWin.AddCheckbox("xm w430", "I pressed \ in Roblox and UI navigation is on (tick this yourself)")
    checkWin.AddText("xm w430 c" CurrentTheme().muted, "Check now briefly switches to Roblox to look at the screen.")
    checkWin.AddButton("xm w100 Default", "Check now").OnEvent("Click", (*) => CheckNow(rows))
    checkWin.AddButton("x+8 yp w100", "Done").OnEvent("Click", (*) => CloseChecklist())
    checkWin.OnEvent("Close", (*) => CloseChecklist())
    FillChecklist(rows, -2)
    checkWin.Show()
}

; spot: where the hotbar outline is, -1 if none, -2 if not looked yet
FillChecklist(rows, spot) {
    open := WinExist(Game)
    rows.open.Value := (open ? "[OK]  " : "[  ]  ") "Roblox is open"
    w := 0
    h := 0
    if open
        WinGetClientPos ,, &w, &h, Game
    good := Abs(w - 1920) <= 8 && Abs(h - 1080) <= 8
    rows.size.Value := (good ? "[OK]  " : "[  ]  ") "Game window is 1920x1080"
        . (w > 400 ? " (it is " w "x" h ")" : " (can't tell while minimised)")
    if (spot = -2)
        rows.rod.Value := "[  ]  Rod equipped - press Check now"
    else if (spot < 0)
        rows.rod.Value := "[  ]  Rod equipped - no hotbar slot looks selected"
    else
        rows.rod.Value := "[OK]  A hotbar slot is selected (make sure it's your rod)"
}

CheckNow(rows) {
    win := checkWin
    spot := -2
    if WinExist(Game) {
        win.Hide()
        WinActivate Game
        if WinWaitActive(Game, , 2) {
            Sleep 800
            spot := FindHighlight()
        }
        if (checkWin != win)
            return          ; closed in the meantime
        win.Show()
    }
    FillChecklist(rows, spot)
}

CloseChecklist() {
    global checkWin
    if !checkWin
        return
    checkWin.Destroy()
    checkWin := 0
    cfg.ChecklistDone := "1"
    IniWrite 1, iniPath, "Settings", "ChecklistDone"
}

; ---------- Self-test: shows what the macro can see. Never clicks or types. ----------
StartSelfTest() {
    global testWin, testText, testReads
    SetPaused(true)
    CloseWindows()
    testReads := {bait: "", soft: "", wallet: "", quest: "", message: "", rod: "", matched: "",
        step: 0, done: 0, ms: 0}
    testWin := ThemedWindow("Self-test", "+AlwaysOnTop +ToolWindow +E0x08000000")
    testText := testWin.AddText("xm w380 h450", "Starting...")
    testWin.AddText("xm w380", "Outlines: red = fish line, green = bar, blue = progress,`n"
        . "yellow = SHAKE, pink = selected hotbar slot.")
    testWin.AddText("xm w380 c" CurrentTheme().muted, "Click on Roblox so it can look. It never clicks or types.")
    testWin.AddButton("xm w100", "Close").OnEvent("Click", (*) => CloseSelfTest())
    testWin.OnEvent("Close", (*) => CloseSelfTest())
    testWin.Show("NoActivate x20 y150")
    DllCall("SetWindowDisplayAffinity", "Ptr", testWin.Hwnd, "UInt", 0x11)
    if WinExist(Game)
        WinActivate Game
    UpdateLive()          ; hides the live view, which would overlap
    SetTimer TestTick, 250
}

; The work is spread out: the reel every time, the slower searches once a second and one
; piece of text at a time. Only the drawing at the end can't be interrupted.
TestTick() {
    static ticks := 0, button := false, bx := 0, by := 0, spot := -1, away := "", shakeTime := 0
    if (!testWin || BeingDragged())
        return
    window := testWin
    if !WinExist(Game) || !WinActive(Game) {
        Critical
        if (testWin = window) {
            HideBoxes()
            SetText(testText, WinExist(Game) ? "Click on the Roblox window." : "Roblox is not open.")
        }
        return
    }
    WinGetClientPos ,, &w, &h, Game
    ticks += 1
    began := Millis()
    seen := Look(&bar, &fish, &size, &inside)
    reelTime := Millis() - began
    level := seen ? Progress() : -1
    switch Mod(ticks, 4) {
        case 1:
            began := Millis()
            button := FindShake(&bx, &by)
            shakeTime := Millis() - began
            spot := FindHighlight()
        case 3:
            away := DisconnectScreen()
            TestReadStep()
        default:
            TestReadStep()
    }
    Critical
    if (testWin != window)
        return              ; closed while it was looking
    if GameRect(&cx, &cy, &gw, &gh) {
        left := cx + Round(gw * TrackLeft)
        if seen
            DrawBox("fish", "FF3B30", left + fish - 9, cy + gh * AboveY - 4, 18, gh * (BelowY - AboveY) + 8)
        else
            HideBox("fish")
        if (seen && bar != "")
            DrawBox("bar", "34C759", left + bar - size / 2, cy + gh * RowY - 20, size, 40)
        else
            HideBox("bar")
        if (level >= 0)
            DrawBox("progress", "0A84FF", cx + gw * ProgLeft - 3, cy + gh * ProgY - 9,
                Max(10, gw * (ProgRight - ProgLeft) * level + 6), 18)
        else
            HideBox("progress")
        if button {
            radius := 66.5 * gh / 1079
            DrawBox("shake", "FFD60A", cx + bx - radius, cy + by - radius, radius * 2, radius * 2)
        } else {
            HideBox("shake")
        }
        if (spot >= 0)
            DrawBox("slot", "FF2D95", cx + spot - gw * 36 / 1919, cy + gh * 1006 / 1079, gw * 72 / 1919, gh * 72 / 1079)
        else
            HideBox("slot")
    }
    barLine := "not seen"
    if (seen && bar != "")
        barLine := (inside ? "white (fish inside)" : "brown (fish outside)") ", centre " Round(bar) ", width " Round(size)
    SetText(testText, "Game window: " w "x" h
        . "`nFish line: " (seen ? "seen at " Round(fish) : "not seen")
        . "`nBar: " barLine
        . "`nProgress: " (level >= 0 ? Round(level * 100) "%" : "not seen")
        . "`nSHAKE button: " (button ? "seen at " bx ", " by : "not seen")
        . "`nSelected hotbar slot: " (spot >= 0 ? "seen at " spot : "not seen")
        . "`nDisconnect screen: " (away = "" ? "no" : away = "popup" ? "the pop-up" : away " screen")
        . "`n`nTime to read the reel bar: " Format("{:.1f}", reelTime) " ms"
        . "`nTime to search for SHAKE: " Format("{:.1f}", shakeTime) " ms"
        . "`n`n" ReadingsText())
}

; Reads one thing; the next call reads the next one
TestReadStep() {
    reads := testReads
    reads.step := Mod(reads.step, 6) + 1
    began := Millis()
    switch reads.step {
        case 1: reads.bait := ReadArea("bait", false, 0, 3)
        case 2: reads.soft := ReadArea("bait", 2, 0, 3)
        case 3: reads.wallet := ReadArea("wallet")
        case 4: reads.quest := ReadArea("quest")
        case 5: reads.message := ReadArea("catch")
        case 6:
            spot := FindHighlight()
            rods := spot >= 0 ? ReadSlot(spot) : ["", ""]
            reads.rod := LongerName(rods)
            reads.matched := MatchProfile(rods)
    }
    reads.ms := Millis() - began
    reads.done += 1
}

; What the Windows text reader last made of each area
ReadingsText() {
    if (reader.failed != "")
        return "SCREEN TEXT: not working - " reader.failed
    reads := testReads
    if (reads.done < 6)
        return "SCREEN TEXT: reading..."
    count := ParseBait(reads.bait)
    other := ParseBait(reads.soft)
    level := ParseLevel(reads.wallet)
    money := ParseMoney(reads.wallet)
    wanted := ParseQuest(reads.quest)
    caught := ParseCatches(reads.message)
    return "SCREEN TEXT (last read took " Round(reads.ms) " ms)"
        . "`nBait left: " (count < 0 ? "unclear" : count) " / " (other < 0 ? "unclear" : other) " (two ways)"
        . "`nLevel: " (level < 0 ? "not found" : level) "     C$: " (money < 0 ? "not found" : money)
        . "`nQuest fish: " (wanted = "" ? "none found" : wanted)
        . "`nHeld rod: " (reads.rod = "" ? "not found" : reads.rod)
        . "`nProfile it matches: " (reads.matched = "" ? "none" : reads.matched)
        . "`nCatch message: " (caught.Length ? caught[1].name ", " caught[1].kg " kg" : "none on screen")
        . "`n`nRaw bait: " ShortLine(reads.bait)
        . "`nRaw level/C$: " ShortLine(reads.wallet)
        . "`nRaw quest: " ShortLine(reads.quest)
}

ShortLine(text) => SubStr(Trim(StrReplace(StrReplace(text, "`r"), "`n", " / "), " /"), 1, 55)

; A hollow rectangle on screen. Clicks pass through it and the macro can't see it.
DrawBox(id, colour, x, y, w, h) {
    if !boxes.Has(id) {
        outline := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x08000020")
        outline.BackColor := colour
        boxes[id] := {win: outline, shape: ""}
    }
    box := boxes[id]
    x := Round(x)
    y := Round(y)
    w := Round(w)
    h := Round(h)
    shape := x " " y " " w " " h
    if (shape = box.shape)
        return
    box.shape := shape
    box.win.Show("NoActivate x" x " y" y " w" w " h" h)
    WinSetTransparent 255, box.win
    edge := 3
    ; the outer rectangle with the inner one cut out
    WinSetRegion("0-0 " w "-0 " w "-" h " 0-" h " 0-0 " edge "-" edge " " (w - edge) "-" edge " "
        . (w - edge) "-" (h - edge) " " edge "-" (h - edge) " " edge "-" edge, box.win)
    DllCall("SetWindowDisplayAffinity", "Ptr", box.win.Hwnd, "UInt", 0x11)
}

HideBox(id) {
    if (boxes.Has(id) && boxes[id].shape != "") {
        boxes[id].win.Hide()
        boxes[id].shape := ""
    }
}

HideBoxes() {
    for id in boxes
        HideBox(id)
}

DestroyBoxes() {
    for id, box in boxes
        box.win.Destroy()
    boxes.Clear()
}

CloseSelfTest() {
    global testWin
    if testWin {
        SetTimer TestTick, 0
        DestroyBoxes()
        testWin.Destroy()
        testWin := 0
    }
}

; ============================================================
;  Settings window
; ============================================================
OpenSettings() {
    global settingsWin
    StopAlarm()
    SetPaused(true)
    if settingsWin {
        settingsWin.Show()
        return
    }
    RevertTrial()       ; show the proven values, not one being tried out
    ResetTuner()
    settingsWin := Gui("+AlwaysOnTop", "Fisch macro settings")
    settingsWin.SetFont("s9", "Segoe UI")
    controls := Map()

    profiles := ProfileList()
    chosen := 1
    for index, entry in profiles {
        if (entry = cfg.ActiveProfile)
            chosen := index
    }
    settingsWin.AddText("xm ym+4", "Rod profile")
    picker := settingsWin.AddDropDownList("x+8 yp-4 w180 Choose" chosen, profiles)
    picker.OnEvent("Change", (*) => PickProfile(picker, controls, before))
    settingsWin.AddButton("x+8 yp-1 w60", "New").OnEvent("Click", (*) => NewProfile(controls, before))
    settingsWin.AddButton("x+6 yp w60", "Rename").OnEvent("Click", (*) => RenameProfile(controls, before))
    settingsWin.AddButton("x+6 yp w60", "Delete").OnEvent("Click", (*) => DeleteProfile())
    settingsWin.AddText("xm y+6 w640 c606060", "Settings marked * are saved separately for each rod profile. "
        . "Switching profile saves your changes first.")

    tabs := settingsWin.AddTab3("xm y+8 w660", ["Reeling", "Casting", "Stops", "Display", "Sounds", "Voice",
        "Extras", "Catches", "Rods", "Discord", "Keys", "Advanced", "Data"])

    tabs.UseTab(1)
    AddSliderRow(controls, true, "LeadMs", "Reel lead *", 40, 250,
        "How early the bar starts braking. Bar overshoots the fish: raise it. Bar lags behind: lower it.")
    AddSliderRow(controls, false, "FishLeadMs", "Fish prediction *", 0, 150,
        "How far ahead it guesses where the fish is going. Lower it for fish that change direction a lot.")
    AddSliderRow(controls, false, "HoverPx", "Hover zone *", 0, 30,
        "How close (in pixels) counts as on target. Inside this it taps to hold the bar still.")
    AddSliderRow(controls, false, "EdgePercent", "End-of-track pinning *", 0, 150,
        "When the fish is near either end, push the bar fully into that end. Higher starts sooner.")
    AddCheckRow(controls, "AutoTune", "Tune lead, fish prediction and hover zone automatically",
        "Tries one small change at a time over a block of reels and keeps it only if results improve.")
    settingsWin.AddButton("xs y+10 w230", "Undo last auto-tune change").OnEvent("Click",
        (*) => UndoTune(controls, before))
    settingsWin.AddText("xs y+3 w450 c606060", "Asks you to confirm first. Press it again to go back further.")

    tabs.UseTab(2)
    settingsWin.AddText("Section w170", "Cast style *")
    controls["CastStyle"] := settingsWin.AddDropDownList("x+6 yp-3 w220 Choose" (cfg.CastStyle = 2 ? 2 : 1), ["Quick", "Long"])
    AddSliderRow(controls, false, "CastHoldMs", "Quick cast hold (ms) *", 30, 600,
        "How long the mouse is held for a quick cast.")
    AddSliderRow(controls, false, "LongCastMs", "Long cast hold (ms) *", 200, 2000,
        "How long the mouse is held when cast style is Long.")
    AddSliderRow(controls, false, "RecastDelayMs", "Pause before recast (ms)", 0, 3000,
        "Wait after a reel ends before casting again. Raise it if casts get missed.")
    AddSliderRow(controls, false, "FirstShakeMs", "Wait for first SHAKE (ms) *", 1000, 20000,
        "If no SHAKE appears in this time, the line is cast again.")
    settingsWin.AddText("xs y+12 w170", "Shake method")
    controls["ShakeMode"] := settingsWin.AddDropDownList("x+6 yp-3 w220 Choose" (cfg.ShakeMode = 2 ? 2 : 1),
        ["Enter, click as backup", "Click only"])
    AddSliderRow(controls, false, "ZoomOutSteps", "Camera zoom steps", 0, 30,
        "How many times O is tapped after going into first person.")
    redo := settingsWin.AddButton("xs y+10 w170", "Redo camera setup")
    redo.OnEvent("Click", (*) => RedoCamera(redo))
    settingsWin.AddText("x+8 yp+4 w270 c606060", "Happens next time you start or resume.")

    tabs.UseTab(3)
    AddSliderRow(controls, true, "SafetyRecasts", "Safety stop after", 0, 50,
        "Stops after this many casts in a row with no reel. 0 turns it off.")
    AddSliderRow(controls, false, "StopAfterMinutes", "Stop after minutes", 0, 720,
        "Ends the session after this much fishing time. 0 turns it off.")
    AddSliderRow(controls, false, "StopAfterCatches", "Stop after catches", 0, 5000,
        "Ends the session after this many fish. 0 turns it off.")
    AddCheckRow(controls, "AutoRecast", "Keep fishing", "Untick to stop after a single cast.")
    AddCheckRow(controls, "RodCheck", "Check the rod is still equipped",
        "Looks for the white outline on your hotbar. Warns, then stops, if it disappears.")
    AddSliderRow(controls, false, "RodKey", "Rod's number key *", 0, 9,
        "If the rod comes off, this key puts it back before giving up. 0 = don't re-equip.")
    AddCheckRow(controls, "DisconnectCheck", "Stop on a disconnect",
        "Stops on the Disconnected pop-up, the loading screen or the press-any-key screen.")

    tabs.UseTab(4)
    names := []
    for theme in themes
        names.Push(theme.name)
    settingsWin.AddText("Section w170", "Colour theme")
    controls["Theme"] := settingsWin.AddDropDownList("x+6 yp-3 w220 Choose" Max(1, Min(themes.Length, Round(cfg.Theme))), names)
    settingsWin.AddText("xs y+4 w440 c606060", "Colours the status panel and pop-up windows. This window stays standard.")
    AddCheckRow(controls, "ShowStatus", "Show status panel", "You can drag it while stopped or paused.")
    AddCheckRow(controls, "HideAway", "Hide the panel when Roblox isn't in front", "It comes back when you return.")
    AddCheckRow(controls, "CompactPanel", "Compact one-line panel", "A slim version with the keys and warnings underneath.")
    AddSliderRow(controls, false, "PanelOpacity", "Panel solidness (%)", 30, 100, "")
    AddSliderRow(controls, false, "TextSize", "Panel text size (%)", 80, 160, "")
    settingsWin.AddText("xs y+14 w170", "What the panel shows")
    settingsWin.AddText("x+6 yp w80", "Full panel")
    settingsWin.AddText("x+6 yp w80", "One line")
    for item in statList {
        full := "Full" item[1]
        mini := "Mini" item[1]
        settingsWin.AddText("xs y+6 w170 c404040", item[2])
        controls[full] := settingsWin.AddCheckbox("x+6 yp w80 Checked" (cfg.%full% ? 1 : 0), "")
        controls[mini] := settingsWin.AddCheckbox("x+6 yp w80 Checked" (cfg.%mini% ? 1 : 0), "")
    }

    tabs.UseTab(5)
    controls["Sounds"] := settingsWin.AddCheckbox("Section Checked" (cfg.Sounds ? 1 : 0), "Play sounds")
    AddSliderRow(controls, false, "Volume", "Volume (%)", 0, 100,
        "How loud the macro's sounds are. Roblox and your Windows volume aren't changed.")
    AddSoundRow(controls, "SoundStart", "start", "Session starts", "When you start fishing.")
    AddSoundRow(controls, "SoundStop", "stop", "Session ends", "When you stop, or a time or catch limit is reached.")
    AddSoundRow(controls, "SoundWarn", "warn", "Warning", "Rod, window size or Enter not working.")
    AddSoundRow(controls, "SoundAlarm", "alarm", "Problem stop", "Disconnect, rod not equipped or safety stop.")
    settingsWin.AddButton("xs y+14 w110", "Stop sound").OnEvent("Click", (*) => StopSound())
    settingsWin.AddText("xs y+8 w450 c606060", "You can use your own .wav or .mp3 files. A file plays once, all the "
        . "way through, so short clips work best. Test works even before you save.")

    tabs.UseTab(6)
    controls["Speak"] := settingsWin.AddCheckbox("Section Checked" (cfg.Speak ? 1 : 0), "Spoken alerts (Windows voice)")
    settingsWin.AddText("xs y+3 w450 c606060", "Says when a quest or target fish is caught, bait is low, or fishing "
        . "stops with a problem. Uses the volume on the Sounds tab; Play sounds must be ticked.")
    AddSliderRow(controls, false, "SpeakEvery", "Count out every (fish)", 0, 1000,
        "For example, 100 says '100 fish caught', then '200 fish caught'. 0 turns it off.")
    AddSliderRow(controls, false, "HeavyKg", "Announce fish over (kg)", 0, 2000,
        "Reads the catch message and calls out heavy fish by name. 0 turns it off.")
    AddSliderRow(controls, false, "StrongSeconds", "Strong fish after (seconds)", 0, 90,
        "Says 'strong fish on the line' when a reel lasts this long. 0 turns it off.")
    settingsWin.AddButton("xs y+14 w110", "Test voice").OnEvent("Click",
        (*) => Say("100 fish caught. Strong fish on the line.", controls["Volume"].Value))

    tabs.UseTab(7)
    controls["ReelGraph"] := settingsWin.AddCheckbox("Section Checked" (cfg.ReelGraph ? 1 : 0),
        "Live progress graph while reeling")
    settingsWin.AddText("xs y+3 w450 c606060", "A small graph to the right of the reel bar.")
    AddCheckRow(controls, "LiveView", "Live view window",
        "Shows what the macro sees while it fishes. Drag it while stopped or paused.")
    AddCheckRow(controls, "Wallet", "Track level and C$",
        "Shows what you gained in the summary, and estimates your next level after two level-ups.")
    AddCheckRow(controls, "BaitWarn", "Warn when bait is low", "Reads the 'Current Bait' line now and then.")
    AddSliderRow(controls, false, "BaitLow", "Low bait means", 0, 1000, "Warns once when this many or fewer are left.")
    settingsWin.AddButton("xs y+14 w230", "Save and test screen reading").OnEvent("Click",
        (*) => SaveAndTest(controls, before))
    settingsWin.AddText("xs y+3 w450 c606060", "Text is read by the reader built into Windows, on your PC only.")

    tabs.UseTab(8)
    controls["TopList"] := settingsWin.AddCheckbox("Section Checked" (cfg.TopList ? 1 : 0),
        "Keep a top 15 of my heaviest catches")
    settingsWin.AddText("xs y+3 w450 c606060", "Shown on the Top 15 tab of the summary window.")
    settingsWin.AddButton("xs y+8 w170", "View top 15").OnEvent("Click", (*) => ShowRecords(3))
    AddCheckRow(controls, "BestiaryAlert", "Alert on 'Bestiary: New Highest Weight'",
        "A warning, a sound and the voice when the game shows that message.")
    AddCheckRow(controls, "BestiaryShot", "Screenshot each new highest weight",
        "Saved in the fisch_catches folder (newest 50). Works with the alert on or off.")
    AddCheckRow(controls, "QuestAlert", "Alert on my Angler Quest fish",
        "Reads the quest in the top left, and tells you when you catch that fish.")
    AddCheckRow(controls, "StopOnFish", "Stop when I catch one of these fish", "")
    controls["StopFish"] := settingsWin.AddEdit("xs y+4 w450", cfg.StopFish)
    settingsWin.AddText("xs y+3 w450 c606060", "Separate names with commas. Part of a name works: 'shark' matches any shark.")

    tabs.UseTab(9)
    controls["AutoProfile"] := settingsWin.AddCheckbox("Section Checked" (cfg.AutoProfile ? 1 : 0),
        "Switch profile to match the rod I'm holding")
    settingsWin.AddText("xs y+3 w450 c606060", "Checked when you start or resume. While this is on, a matching rod "
        . "decides the profile; if nothing matches, your chosen profile stays.")
    settingsWin.AddText("xs y+14 w450", "Rods that use the '" cfg.ActiveProfile "' profile")
    controls["RodNames"] := settingsWin.AddEdit("xs y+4 w450", BoundRods(cfg.ActiveProfile))
    settingsWin.AddText("xs y+3 w450 c606060", "Separate names with commas. A profile named after a rod matches it "
        . "without being listed here. Choose another profile at the top to list rods for it.")
    settingsWin.AddButton("xs y+8 w170", "Read my rod now").OnEvent("Click",
        (*) => ReadRodNow(controls["RodNames"]))
    settingsWin.AddText("xs y+14 w450 c404040", BindingsText())

    tabs.UseTab(10)
    controls["DiscordOn"] := settingsWin.AddCheckbox("Section Checked" (cfg.DiscordOn ? 1 : 0),
        "Send alerts to my Discord channel")
    settingsWin.AddText("xs y+14 w450", "Webhook link")
    controls["DiscordUrl"] := settingsWin.AddEdit("xs y+4 w450 Password", cfg.DiscordUrl)
    settingsWin.AddText("xs y+3 w450 c606060", "In Discord: channel settings, Integrations, Webhooks, New Webhook, "
        . "Copy Webhook URL. Keep it private, as anyone with it can post in your channel.")
    AddCheckRow(controls, "DiscordShot", "Attach a screenshot of the game",
        "It can show your username and chat. Only the Roblox window is captured.")
    AddCheckRow(controls, "DiscordProblems", "Problems", "Disconnect, safety stop, rod not equipped or Roblox closed.")
    AddCheckRow(controls, "DiscordCatches", "Special catches", "New highest weight, and your quest or target fish if ticked on the Catches tab.")
    AddCheckRow(controls, "DiscordBait", "Low bait", "Needs 'Warn when bait is low' ticked on the Extras tab.")
    settingsWin.AddButton("xs y+14 w170", "Send test message").OnEvent("Click",
        (*) => TestDiscord(controls, before))

    tabs.UseTab(11)
    first := true
    for row in [["KeyStart", "Start / end session"], ["KeyPause", "Pause / resume"], ["KeySettings", "Settings"],
        ["KeyHelp", "Help"], ["KeyQuit", "Close the macro"]] {
        name := row[1]
        settingsWin.AddText(first ? "Section w170" : "xs y+12 w170", row[2])
        controls[name] := settingsWin.AddHotkey("x+6 yp-3 w220", cfg.%name%)
        first := false
    }
    settingsWin.AddText("xs y+12 w440 c606060", "Click a box and press the new key. These keys are paused while this "
        . "window is open. Enter, I, O and \ can't be used. Pick keys you don't play or chat with: "
        . "F keys and Ctrl combinations work well.")
    settingsWin.AddText("xs y+8 w450 c606060", "/ is watched too: pressing it pauses the macro while you chat.")

    tabs.UseTab(12)
    AddSliderRow(controls, true, "SinkWaitMs", "Wait after casting (ms)", 0, 1000,
        "Pause between letting go of a cast and starting to shake.")
    AddSliderRow(controls, false, "ShakeGapMs", "Gap between shakes (ms)", 0, 50,
        "Time between checks while shaking. Lower is faster.")
    AddSliderRow(controls, false, "EnterGiveUpMs", "Enter before clicking (ms)", 100, 2000,
        "How long a SHAKE button may survive Enter before it gets clicked.")
    AddSliderRow(controls, false, "ShakeRepeatMs", "Click again after (ms)", 100, 1000,
        "How soon to click the same button again if it is still there.")
    AddSliderRow(controls, false, "NoShakeMs", "Give up after SHAKE (ms)", 1000, 15000,
        "Recast if no new button or reel appears for this long.")
    AddSliderRow(controls, false, "ReelEndMs", "Reel finished after (ms) *", 100, 1000,
        "How long the reel must be gone before it counts as finished.")
    AddSliderRow(controls, false, "Tolerance", "Colour tolerance", 2, 30,
        "How close colours must be for the reel. Change only if the self-test misses it.")
    AddSliderRow(controls, false, "TuneBlock", "Reels per auto-tune test", 5, 60,
        "More reels give a fairer test but tune more slowly.")

    tabs.UseTab(13)
    byRod := RodTotalsText()
    totalsLabel := settingsWin.AddText("Section w470", TotalsText() (byRod = "" ? "" : "`n" byRod))
    settingsWin.AddButton("xs y+10 w170", "Reset all-time totals").OnEvent("Click", (*) => ResetTotals(totalsLabel))
    settingsWin.AddButton("x+8 yp w170", "View records").OnEvent("Click", (*) => ShowRecords())
    settingsWin.AddButton("xs y+16 w170", "Open history file").OnEvent("Click", (*) => OpenHistory())
    settingsWin.AddButton("x+8 yp w170", "Start new history file").OnEvent("Click", (*) => NewHistory())
    settingsWin.AddButton("xs y+8 w170", "Open screenshot folder").OnEvent("Click", (*) => OpenShots())
    settingsWin.AddButton("x+8 yp w170", "Open settings folder").OnEvent("Click", (*) => OpenPath(A_ScriptDir))
    settingsWin.AddButton("xs y+8 w170", "Open catch screenshots").OnEvent("Click", (*) => OpenCatches())
    AddCheckRow(controls, "SaveFailShots", "Save failure screenshots", "Keeps the newest 20 in the fisch_failures folder.")

    tabs.UseTab()
    ; remember what each control started with, so Save only writes real changes
    before := Map()
    for name, control in controls
        before[name] := control.Value
    settingsWin.AddButton("xm y+12 w80 Default", "Save").OnEvent("Click", (*) => SaveAndClose(controls, before))
    settingsWin.AddButton("x+8 yp w80", "Cancel").OnEvent("Click", (*) => CloseSettings())
    settingsWin.AddButton("x+8 yp w130", "Save and self-test").OnEvent("Click", (*) => SaveAndTest(controls, before))
    settingsWin.AddButton("x+8 yp w130", "Reset to defaults").OnEvent("Click", (*) => ResetDefaults())
    settingsWin.OnEvent("Close", (*) => CloseSettings())
    settingsWin.OnEvent("Escape", (*) => CloseSettings())
    settingsWin.Show()
}

; A labelled slider with its value and a plain explanation underneath
AddSliderRow(controls, first, name, label, low, high, explain) {
    settingsWin.AddText(first ? "Section w170" : "xs y+12 w170", label)
    slider := settingsWin.AddSlider("x+6 yp-2 w220 h24 AltSubmit Range" low "-" high, Round(cfg.%name%))
    readout := settingsWin.AddText("x+6 yp+2 w45", slider.Value)
    slider.OnEvent("Change", ShowValue.Bind(readout))
    if (explain != "")
        settingsWin.AddText("xs y+8 w450 c606060", explain)
    controls[name] := slider
}

AddCheckRow(controls, name, label, explain) {
    controls[name] := settingsWin.AddCheckbox("xs y+12 Checked" (cfg.%name% ? 1 : 0), label)
    if (explain != "")
        settingsWin.AddText("xs y+3 w450 c606060", explain)
}

RedoCamera(button) {
    global cameraSet
    cameraSet := false
    button.Text := "Will run on next start"
}

; One sound: a list to pick from and a Test button
AddSoundRow(controls, name, kind, label, explain) {
    labels := ["Beeps (default)", "No sound"]
    values := ["beep", "none"]
    ; offer only the Windows sounds this PC actually has
    for soundName in ["chimes", "chord", "ding", "notify", "tada", "Windows Exclamation", "Windows Critical Stop",
        "Alarm01", "Alarm05", "Ring01"] {
        path := A_WinDir "\Media\" soundName ".wav"
        if FileExist(path) {
            labels.Push("Windows: " soundName)
            values.Push(path)
        }
    }
    current := cfg.%name%
    chosen := 0
    for index, value in values {
        if (value = current)
            chosen := index
    }
    if !chosen {
        labels.Push((FileExist(current) ? "File: " : "Missing: ") FileNameOf(current))
        values.Push(current)
        chosen := values.Length
    }
    labels.Push("Choose a file...")
    values.Push("browse")
    settingsWin.AddText("xs y+14 w130", label)
    list := settingsWin.AddDropDownList("x+6 yp-4 w230 Choose" chosen, labels)
    choice := SoundChoice(list, labels, values, chosen)
    list.OnEvent("Change", SoundPicked.Bind(choice))
    settingsWin.AddButton("x+6 yp-1 w60", "Test").OnEvent("Click", TestSound.Bind(choice, kind, controls))
    settingsWin.AddText("xs y+3 w450 c606060", explain)
    controls[name] := choice
}

; Lets the settings code treat a sound list like any other control
class SoundChoice {
    __New(list, labels, values, chosen) {
        this.list := list
        this.labels := labels
        this.values := values
        this.last := chosen
    }
    Value {
        get {
            picked := this.values[this.list.Value]
            return (picked = "browse") ? this.values[this.last] : picked
        }
    }
}

; Plays the picked sound at the slider's volume, saved or not
TestSound(choice, kind, controls, *) {
    if !PlayChoice(choice.Value, kind, controls["Volume"].Value) {
        settingsWin.Opt("+OwnDialogs")
        MsgBox("That file couldn't be played, so you heard the beeps instead.`nTry a different .wav or .mp3.",
            "Sound file", "Icon!")
    }
}

SoundPicked(choice, *) {
    if (choice.values[choice.list.Value] != "browse") {
        choice.last := choice.list.Value
        return
    }
    win := settingsWin
    win.Opt("+OwnDialogs")
    path := FileSelect(1, , "Choose a sound", "Sounds (*.wav; *.mp3)")
    if (settingsWin != win)
        return              ; settings were closed in the meantime
    if (path != "" && !CanStore(path)) {
        win.Opt("+OwnDialogs")
        MsgBox "That file's name or folder has characters the settings file can't save.`n"
            . "Rename it, or move it to a simpler folder, and try again.", "Sound file", "Icon!"
        path := ""
    }
    if (path = "") {
        choice.list.Choose(choice.last)
        return
    }
    found := 0
    for index, value in choice.values {
        if (value = path)
            found := index
    }
    if !found {
        found := choice.values.Length      ; just above "Choose a file..."
        choice.values.InsertAt(found, path)
        choice.labels.InsertAt(found, "File: " FileNameOf(path))
        choice.list.Delete()
        choice.list.Add(choice.labels)
    }
    choice.list.Choose(found)
    choice.last := found
}

; Does the path survive being written to the settings file and read back?
CanStore(path) {
    IniWrite path, iniPath, "Settings", "SoundCheck"
    same := IniRead(iniPath, "Settings", "SoundCheck", "") == path
    IniDelete iniPath, "Settings", "SoundCheck"
    return same
}

FileNameOf(path) {
    SplitPath path, &fileName
    return fileName
}

ShowValue(label, slider, *) {
    label.Value := slider.Value
}

; Writes the changes. Returns false (and says why) if the hotkeys won't work.
ApplySettings(controls, before) {
    global cameraSet
    order := ["KeyStart", "KeyPause", "KeyHelp", "KeySettings", "KeyQuit"]
    keys := []
    keysChanged := false
    for name in order {
        keys.Push(controls[name].Value)
        if (controls[name].Value != before[name])
            keysChanged := true
    }
    if keysChanged {
        problem := KeyProblem(keys)
        if (problem = "") {
            old := []
            for name in order
                old.Push(cfg.%name%)
            UnregisterKeys()
            for index, name in order
                cfg.%name% := keys[index]
            try {
                RegisterKeys()
            } catch {
                UnregisterKeys()
                for index, name in order
                    cfg.%name% := old[index]
                RegisterKeys()
                problem := "One of those keys can't be used as a hotkey."
            }
        }
        if (problem != "") {
            settingsWin.Opt("+OwnDialogs")
            MsgBox problem, "Hotkeys", "Icon!"
            return false
        }
        for name in order
            IniWrite cfg.%name%, iniPath, "Settings", name
    }
    rebuild := keysChanged
    for name, control in controls {
        if (SubStr(name, 1, 3) = "Key" || control.Value == before[name])
            continue
        if (name = "RodNames") {
            ; belongs to the profile shown, not to the general settings
            IniWrite Trim(control.Value, " ,"), iniPath, ProfileSection(cfg.ActiveProfile), name
            continue
        }
        cfg.%name% := control.Value
        SaveKey(name, control.Value)
        if (name = "ZoomOutSteps")
            cameraSet := false     ; apply the new zoom on the next start
        if (name = "Theme" || name = "CompactPanel" || name = "ShowStatus" || name = "HideAway"
            || name = "PanelOpacity" || name = "TextSize" || name = "LiveView"
            || SubStr(name, 1, 4) = "Full" || SubStr(name, 1, 4) = "Mini")
            rebuild := true
    }
    for name, control in controls
        before[name] := control.Value
    if (cfg.DiscordOn && !ValidWebhook(cfg.DiscordUrl)) {
        settingsWin.Opt("+OwnDialogs")
        MsgBox("Discord alerts are ticked, but the webhook link is missing or isn't a Discord one, "
            . "so nothing will be sent.", "Discord", "Icon!")
    }
    if rebuild
        RebuildPanel()
    RefreshStateText()
    UpdatePanel()
    return true
}

SaveAndClose(controls, before) {
    if ApplySettings(controls, before)
        CloseSettings()
}

SaveAndTest(controls, before) {
    if ApplySettings(controls, before)
        StartSelfTest()
}

PickProfile(picker, controls, before) {
    target := picker.Text
    if !ApplySettings(controls, before) {
        picker.Text := cfg.ActiveProfile
        return
    }
    CloseSettings()
    SwitchProfile(target)
    OpenSettings()
}

NewProfile(controls, before) {
    win := settingsWin
    win.Opt("+OwnDialogs")
    answer := InputBox("Name for the new rod profile, for example the rod's name.`n"
        . "It starts as a copy of the current one.", "New rod profile", "w360 h140")
    if (answer.Result != "OK" || settingsWin != win)
        return
    name := Trim(answer.Value)
    problem := NameProblem(name, "")
    if (problem != "") {
        win.Opt("+OwnDialogs")
        MsgBox problem, "New rod profile", "Icon!"
        return
    }
    if !ApplySettings(controls, before)
        return
    for pair in rodDefaults {
        key := pair[1]
        IniWrite cfg.%key%, iniPath, "Rod." name, key
    }
    CloseSettings()
    SwitchProfile(name)
    OpenSettings()
}

; Returns "" if the name can be used. current is the profile being renamed, if any.
NameProblem(name, current) {
    if !RegExMatch(name, "^[A-Za-z0-9 _()'-]{1,30}$")
        return "Use up to 30 letters, numbers, spaces, - _ ( ) or '."
    if (SubStr(name, 1, 1) = "'" && SubStr(name, -1) = "'")
        return "The name can't be wrapped in ' marks."
    for entry in ProfileList() {
        if (entry = name && !(current != "" && entry = current))
            return "There is already a profile called " entry "."
    }
    return ""
}

RenameProfile(controls, before) {
    win := settingsWin
    win.Opt("+OwnDialogs")
    old := cfg.ActiveProfile
    if (old = "Default") {
        MsgBox("The Default profile can't be renamed. Use New to make a copy with your own name.",
            "Rename rod profile", "Icon!")
        return
    }
    answer := InputBox("New name for the '" old "' profile.`nIts settings and catch totals move with it.",
        "Rename rod profile", "w360 h140", old)
    if (answer.Result != "OK" || settingsWin != win)
        return
    name := Trim(answer.Value)
    if (name == old)
        return                  ; nothing changed
    problem := NameProblem(name, old)
    if (problem != "") {
        win.Opt("+OwnDialogs")
        MsgBox problem, "Rename rod profile", "Icon!"
        return
    }
    if !ApplySettings(controls, before)     ; keep any changes made in this window
        return
    CloseSettings()
    MoveProfile(old, name)
    OpenSettings()
}

MoveProfile(old, name) {
    ; The settings file ignores capitals, so for a capitals-only change
    ; the old section has to be removed before the new one is written
    sameSection := (name = old)
    rods := BoundRods(old)
    if sameSection
        IniDelete iniPath, "Rod." old
    for pair in rodDefaults {
        key := pair[1]
        IniWrite cfg.%key%, iniPath, "Rod." name, key
    }
    if !sameSection
        IniDelete iniPath, "Rod." old
    if (rods != "")
        IniWrite rods, iniPath, "Rod." name, "RodNames"
    cfg.ActiveProfile := name
    IniWrite name, iniPath, "Settings", "ActiveProfile"
    MoveRodTotals(old, name)
    RenameTuneLog(old, name)
    ; a paused session should use the new name in its summary and history
    if stats.rods.Has(old) {
        stats.rods.Delete(old)
        stats.rods[name] := true
    }
    moved := Map()
    for id, change in stats.tuned {
        if (change.profile = old)
            change.profile := name
        moved[change.profile "|" change.name] := change
    }
    stats.tuned := moved
    RebuildPanel()
}

MoveRodTotals(old, name) {
    if !FileExist(totalsPath)
        return
    caught := IniRead(totalsPath, "Rod." old, "Caught", "0") + 0
    lost := IniRead(totalsPath, "Rod." old, "Lost", "0") + 0
    if !(caught + lost)
        return
    IniDelete totalsPath, "Rod." old
    ; add to anything already saved under the new name, so nothing is lost
    caught += IniRead(totalsPath, "Rod." name, "Caught", "0") + 0
    lost += IniRead(totalsPath, "Rod." name, "Lost", "0") + 0
    IniWrite caught, totalsPath, "Rod." name, "Caught"
    IniWrite lost, totalsPath, "Rod." name, "Lost"
}

DeleteProfile() {
    win := settingsWin
    win.Opt("+OwnDialogs")
    name := cfg.ActiveProfile
    if (name = "Default") {
        MsgBox "The Default profile can't be deleted. Pick another profile first.", "Delete profile", "Icon!"
        return
    }
    if (MsgBox("Delete the '" name "' rod profile?", "Delete profile", "YesNo Icon! Default2") != "Yes"
        || settingsWin != win)
        return
    CloseSettings()
    IniDelete iniPath, "Rod." name
    RenameTuneLog(name, "")
    SwitchProfile("Default")
    OpenSettings()
}

ResetDefaults() {
    global cameraSet
    win := settingsWin
    win.Opt("+OwnDialogs")
    answer := MsgBox("Reset settings to their defaults?`n`nThis includes the hotkeys, the panel position and the "
        . "auto-tuned reel values for the '" cfg.ActiveProfile "' profile.`n`nYour all-time totals, other rod "
        . "profiles, rod lists and Discord link are kept.", "Reset to defaults", "YesNo Icon! Default2")
    if (answer != "Yes" || settingsWin != win)
        return
    CloseSettings()
    UnregisterKeys()
    for pair in otherDefaults {
        key := pair[1]
        if (key = "DiscordUrl")
            continue
        cfg.%key% := pair[2]
        IniWrite pair[2], iniPath, "Settings", key
    }
    for pair in rodDefaults {
        key := pair[1]
        cfg.%key% := pair[2]
        SaveKey(key, pair[2])
    }
    RegisterKeys()
    cfg.PanelX := ""
    cfg.PanelY := ""
    IniDelete iniPath, "Settings", "PanelX"
    IniDelete iniPath, "Settings", "PanelY"
    cfg.LiveX := ""
    cfg.LiveY := ""
    IniDelete iniPath, "Settings", "LiveX"
    IniDelete iniPath, "Settings", "LiveY"
    ResetTuner()
    tune.index := 1
    tune.dirs := [1, 1, 1]
    RenameTuneLog(cfg.ActiveProfile, "")
    cameraSet := false
    RebuildPanel()
    RefreshStateText()
    OpenSettings()
}

CloseSettings() {
    global settingsWin
    if settingsWin {
        settingsWin.Destroy()
        settingsWin := 0
    }
}

; ============================================================
;  Reading text on screen, with the text reader built into Windows
;  (nothing to download; the pictures never leave your PC)
; ============================================================
; Areas at 1919x1079: left, top, width, height
TextArea(name) {
    switch name {
        case "catch": return [480, 775, 960, 118]     ; "You just caught a ..."
        case "bait": return [740, 950, 440, 28]
        case "wallet": return [1640, 990, 275, 86]    ; level and C$
    }
    return [10, 62, 520, 86]                          ; Angler Quest
}

ReaderReady() {
    if reader.ready
        return true
    if (reader.failed != "")
        return false
    try {
        engines := WinRtClass("Windows.Media.Ocr.OcrEngine", "{5BFFA85A-3384-3540-9940-699120D428A8}")
        reader.decoder := WinRtClass("Windows.Graphics.Imaging.BitmapDecoder", "{438CCB26-BCEF-4E95-BAD6-23A822E58D01}")
        ComCall(10, engines, "Ptr*", &pointer := 0)     ; a reader for your Windows language
        if !pointer
            throw Error("no text-reading language is installed in Windows")
        reader.engine := ComValue(13, pointer)
        reader.ready := true
    } catch as problem {
        ReaderFailed(problem.Message)
        return false
    }
    return true
}

; Turn the reading features off for this run, and say why. Fishing carries on.
ReaderFailed(message) {
    global warning
    reader.failed := message
    reader.ready := false
    warning := "Screen reading is off: " message
}

; Returns the text in one of the areas above, or "" if it can't be read.
; clean = true turns bright text black on white first, which helps on busy scenery.
ReadArea(name, clean := false, area := 0, zoom := 2) {
    if (reader.busy || !ReaderReady() || !GameRect(&cx, &cy, &w, &h))
        return ""
    reader.busy := true
    text := ""
    try {
        if !area
            area := TextArea(name)
        width := Round(w * area[3] / 1919)
        height := Round(h * area[4] / 1079)
        if Grab(textImg, cx + Round(w * area[1] / 1919), cy + Round(h * area[2] / 1079), width, height) {
            if (clean = 2)
                MakeSoft(textImg)
            else if clean
                MakeInk(textImg)
            ; read it enlarged, which is much more accurate
            if Grab(bigImg, 0, 0, width * zoom, height * zoom) {
                DllCall("SetStretchBltMode", "Ptr", bigImg.dc, "Int", 4)
                DllCall("StretchBlt", "Ptr", bigImg.dc, "Int", 0, "Int", 0, "Int", width * zoom, "Int", height * zoom
                    , "Ptr", textImg.dc, "Int", 0, "Int", 0, "Int", width, "Int", height, "UInt", 0x00CC0020)
                DllCall("GdiFlush")
                SaveBits(bigImg, readPath)
                text := RecogniseFile(readPath)
                reader.errors := 0
            }
        }
    } catch as problem {
        reader.errors += 1
        if (reader.errors >= 3)
            ReaderFailed(problem.Message)
    }
    reader.busy := false
    return text
}

; For thin grey-white text over coloured scenery. Grey and white pixels have all three
; colours high, scenery doesn't; shades are kept so the letters stay whole.
MakeSoft(img) {
    Loop img.w * img.h {
        offset := (A_Index - 1) * 4
        c := NumGet(img.bits, offset, "UInt")
        weakest := Min(c >> 16 & 255, c >> 8 & 255, c & 255)
        shade := 255 - Max(0, Min(255, (weakest - 80) * 255 // 110))
        NumPut("UInt", shade * 0x010101, img.bits, offset)
    }
}

; Bright pixels become black, everything else white
MakeInk(img) {
    Loop img.w * img.h {
        offset := (A_Index - 1) * 4
        c := NumGet(img.bits, offset, "UInt")
        bright := (c >> 16 & 255) >= 170 || (c >> 8 & 255) >= 170 || (c & 255) >= 170
        NumPut("UInt", bright ? 0 : 0xFFFFFF, img.bits, offset)
    }
}

SaveBits(img, path) {
    DllCall("LoadLibrary", "Str", "gdiplus", "Ptr")
    startup := Buffer(24, 0)
    NumPut("UInt", 1, startup)
    DllCall("gdiplus\GdiplusStartup", "Ptr*", &token := 0, "Ptr", startup, "Ptr", 0)
    ; 0x22009 = 32 bits per pixel, no transparency
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "Int", img.w, "Int", img.h, "Int", img.w * 4, "Int", 0x22009
        , "Ptr", img.bits, "Ptr*", &image := 0)
    pngId := Buffer(16)
    DllCall("ole32\CLSIDFromString", "WStr", "{557CF406-1A04-11D3-9A73-0000F81EF32E}", "Ptr", pngId)
    failed := DllCall("gdiplus\GdipSaveImageToFile", "Ptr", image, "WStr", path, "Ptr", pngId, "Ptr", 0)
    DllCall("gdiplus\GdipDisposeImage", "Ptr", image)
    DllCall("gdiplus\GdiplusShutdown", "Ptr", token)
    if failed
        throw Error("couldn't save a temporary picture")
}

WinRtClass(className, interfaceId) {
    DllCall("combase\WindowsCreateString", "WStr", className, "UInt", StrLen(className), "Ptr*", &name := 0, "HRESULT")
    id := Buffer(16)
    DllCall("ole32\CLSIDFromString", "WStr", interfaceId, "Ptr", id, "HRESULT")
    result := DllCall("combase\RoGetActivationFactory", "Ptr", name, "Ptr", id, "Ptr*", &pointer := 0, "Int")
    DllCall("combase\WindowsDeleteString", "Ptr", name)
    if (result || !pointer)
        throw Error("this version of Windows has no built-in text reader")
    return ComValue(13, pointer)
}

; Waits for one of Windows' background jobs and returns what it produced
AwaitResult(job) {
    status := ComObjQuery(job, "{00000036-0000-0000-C000-000000000046}")
    began := A_TickCount
    Loop {
        ComCall(7, status, "Int*", &state := 0)
        if (state = 1)
            break
        if (state != 0 || A_TickCount - began > 3000)
            throw Error("Windows couldn't read the picture")
        Sleep 5
    }
    ComCall(8, job, "Ptr*", &pointer := 0)
    return ComValue(13, pointer)
}

RecogniseFile(path) {
    id := Buffer(16)
    DllCall("ole32\CLSIDFromString", "WStr", "{905A0FE1-BC53-11DF-8C49-001E4FC686DA}", "Ptr", id, "HRESULT")
    DllCall("shcore\CreateRandomAccessStreamOnFile", "WStr", path, "UInt", 0, "Ptr", id, "Ptr*", &pointer := 0, "HRESULT")
    stream := ComValue(13, pointer)
    ComCall(14, reader.decoder, "Ptr", stream, "Ptr*", &pointer := 0)
    picture := AwaitResult(ComValue(13, pointer))
    source := ComObjQuery(picture, "{FE287C9A-420C-4963-87AD-691436E08383}")
    ComCall(6, source, "Ptr*", &pointer := 0)
    bitmap := AwaitResult(ComValue(13, pointer))
    ComCall(6, reader.engine, "Ptr", bitmap, "Ptr*", &pointer := 0)
    result := AwaitResult(ComValue(13, pointer))
    ComCall(6, result, "Ptr*", &pointer := 0)
    lines := ComValue(13, pointer)
    ComCall(7, lines, "UInt*", &count := 0)
    text := ""
    Loop count {
        ComCall(6, lines, "UInt", A_Index - 1, "Ptr*", &pointer := 0)
        line := ComValue(13, pointer)
        ComCall(7, line, "Ptr*", &handle := 0)
        chars := DllCall("combase\WindowsGetStringRawBuffer", "Ptr", handle, "UInt*", &length := 0, "Ptr")
        text .= StrGet(chars, length, "UTF-16") "`n"
        DllCall("combase\WindowsDeleteString", "Ptr", handle)
    }
    closer := ComObjQuery(stream, "{30D5A829-7FA4-4026-83BB-D75BAE4EA99E}")
    ComCall(6, closer)       ; let go of the picture file
    return text
}

; ---------- Making sense of what was read ----------
; Each "You just caught a NAME at 12.5kg" on screen
ParseCatches(text) {
    found := []
    record := false
    Loop Parse text, "`n", "`r" {
        ; the Bestiary line sits just above the fish it belongs to
        if HasRecordLine(A_LoopField) {
            record := true
            continue
        }
        if !RegExMatch(A_LoopField, "i)caught\s+(?:an?\s+)?(.+?)\s+at\s+([\d.,]+)\s*k", &part)
            continue
        weight := RegExReplace(part[2], ",(\d)$", ".$1")      ; a decimal point read as a comma
        weight := RTrim(StrReplace(weight, ","), ".")
        if IsNumber(weight) {
            found.Push({name: Trim(part[1]), kg: Number(weight), record: record, point: InStr(weight, ".") > 0})
            record := false
        }
    }
    return found
}

; How much bait is left, or -1 if it can't be read cleanly. Only a whole number
; between brackets counts, like [x2,840] or [x121], never a piece of one.
ParseBait(text) {
    mark := "([xX*" Chr(0xD7) "])?"
    pattern := "[\[\{\(]\s?" mark "\s?(\d{1,3}(?:[,.]\s?\d{3})+|\d{1,3})\s?[\]\}\)]"
    Loop Parse text, "`n", "`r" {
        if (!InStr(A_LoopField, "bait") || !RegExMatch(A_LoopField, pattern, &part))
            continue
        count := Number(RegExReplace(part[2], "\D"))
        if (count >= 1000 || part[1] != "")      ; a small number needs its x in front
            return count
    }
    return -1
}

ParseLevel(text) => RegExMatch(text, "i)level\s*(\d{1,5})", &part) ? Number(part[1]) : -1

ParseMoney(text) => RegExMatch(text, "i)(\d{1,3}(?:[.,]\d{3})*|\d+)\s*C\s*[\$S5]", &part)
    ? Number(RegExReplace(part[1], "\D")) : -1

; The fish named under "Return this to the Angler:", or ""
ParseQuest(text) {
    following := false
    Loop Parse text, "`n", "`r" {
        line := Trim(A_LoopField)
        if (line = "")
            continue
        if following {
            ; drop the little square in front, however it was read
            line := RegExReplace(line, "^[^A-Za-z]+")
            line := RegExReplace(line, "^[A-Za-z]\s+")
            return Trim(line, " .,;:|_-")
        }
        if (InStr(line, "to the angler") || InStr(line, "Angler:"))
            following := true
    }
    return ""
}

LettersOnly(text) => StrLower(RegExReplace(text, "[^A-Za-z]"))

; Is the fish name in there? Longer names may have one misread letter.
NameMatches(caughtName, wanted) {
    haystack := LettersOnly(caughtName)
    needle := LettersOnly(wanted)
    size := StrLen(needle)
    if (size < 3)
        return false
    if InStr(haystack, needle)
        return true
    if (size < 8)
        return false
    Loop StrLen(haystack) - size + 1 {
        start := A_Index
        wrong := 0
        Loop size {
            if (SubStr(haystack, start + A_Index - 1, 1) != SubStr(needle, A_Index, 1))
                wrong += 1
        }
        if (wrong <= 1)
            return true
    }
    return false
}

; ---------- What each reading is used for ----------
CatchReadingOn() => cfg.QuestAlert || (cfg.StopOnFish && Trim(cfg.StopFish) != "") || (cfg.Speak && cfg.HeavyKg > 0)
    || cfg.TopList || cfg.BestiaryAlert || cfg.BestiaryShot || (cfg.DiscordOn && cfg.DiscordCatches)

; Just after a catch, while the message is on screen
ReadCatches() {
    reader.catchPending := false
    if (!CatchReadingOn() || !WinActive(Game))
        return
    plain := ReadArea("catch")
    cleaned := ReadArea("catch", true)
    found := MergeCatches(ParseCatches(plain), ParseCatches(cleaned))
    for fish in found {
        NoteWeight(fish)
        HandleCatch(fish)
    }
    ; the Bestiary line was readable but the fish under it wasn't
    if (!found.Length && (HasRecordLine(plain) || HasRecordLine(cleaned))
        && A_TickCount - stats.bestAt > 60000) {
        stats.orphanAt := A_TickCount
        NewBest("", 0)
    }
}

; The message is read two ways. The same weight in both means it's the same fish,
; and either spelling of the name can then match.
MergeCatches(plain, cleaned) {
    list := []
    for fish in plain
        list.Push({name: fish.name, other: "", kg: fish.kg, record: fish.record, point: fish.point,
            sure: false, doubt: false})
    left := []
    for fish in cleaned {
        found := false
        for known in list {
            if (known.kg = fish.kg && !known.sure) {
                known.sure := true
                found := true
                JoinReading(known, fish)
                break
            }
        }
        if !found
            left.Push(fish)
    }
    ; same name but a different weight: one reading is wrong, so trust neither number
    for fish in left {
        found := false
        for known in list {
            if (!known.sure && !known.doubt
                && SubStr(LettersOnly(known.name), -5) = SubStr(LettersOnly(fish.name), -5)) {
                known.doubt := true
                found := true
                JoinReading(known, fish)
                break
            }
        }
        if !found
            list.Push({name: fish.name, other: "", kg: fish.kg, record: fish.record, point: fish.point,
                sure: false, doubt: false})
    }
    return list
}

JoinReading(known, fish) {
    known.other := fish.name
    if (StrLen(LettersOnly(fish.name)) > StrLen(LettersOnly(known.name))) {
        known.other := known.name
        known.name := fish.name
    }
    known.record := known.record || fish.record
}

; A weight is only recorded if both readings agree on it, or the single reading
; has its decimal point, so a missed point can't leave a silly number behind
Trusted(fish) => fish.sure || (!fish.doubt && fish.point)

NoteWeight(fish) {
    if (Trusted(fish) && fish.kg > stats.heaviest) {
        stats.heaviest := fish.kg
        stats.heaviestName := fish.name
        UpdateRecords()
    }
}

CatchIs(fish, wanted) => NameMatches(fish.name, wanted) || NameMatches(fish.other, wanted)

HandleCatch(fish) {
    global warning
    key := SubStr(LettersOnly(fish.name), -5) "|" fish.kg
    ; checked on its own, in case an earlier look missed the Bestiary line
    if (fish.record && !(stats.bestSeen.Has(key) && A_TickCount - stats.bestSeen[key] < 60000)) {
        stats.bestSeen[key] := A_TickCount
        if (A_TickCount - stats.orphanAt > 60000)      ; not already announced without its name
            NewBest(fish.name, fish.kg)
    }
    ; older messages stay on screen for a while, so don't count one twice
    if (stats.seen.Has(key) && A_TickCount - stats.seen[key] < 20000)
        return
    stats.seen[key] := A_TickCount
    live.last := fish.name ", " fish.kg " kg"
    if (cfg.TopList && Trusted(fish))
        AddTopCatch(fish.name, fish.kg)
    if (cfg.HeavyKg > 0 && fish.kg >= cfg.HeavyKg)
        Say("Big catch. " fish.name ", " Round(fish.kg) " kilos")
    if (cfg.QuestAlert && stats.quest != "" && !stats.questDone && CatchIs(fish, stats.quest)) {
        stats.questDone := true
        warning := "Quest fish caught: " fish.name ". Take it to the Angler."
        PlayTune("warn")
        Say("Quest fish caught")
        SaveShot("quest-fish")
        Notify("DiscordCatches", "Quest fish caught: " fish.name " (" fish.kg " kg)")
    }
    if cfg.StopOnFish {
        for wanted in StrSplit(cfg.StopFish, ",", " ") {
            if CatchIs(fish, wanted) {
                warning := "Caught your target fish: " fish.name " (" fish.kg " kg)"
                Say("Target fish caught")
                SaveShot("target-fish")
                Notify("DiscordCatches", "Target fish caught, so fishing stopped: " fish.name " (" fish.kg " kg)")
                EndSession("Target fish caught")
                return
            }
        }
    }
}

ReadWallet() {
    if !cfg.Wallet
        return
    plain := ReadArea("wallet")
    cleaned := ReadArea("wallet", true)
    level := Agreed("level", ParseLevel(plain), ParseLevel(cleaned))
    money := Agreed("money", ParseMoney(plain), ParseMoney(cleaned))
    ; a level can't go down or leap, so that would be a misreading
    if (level >= 0 && (stats.level < 0 || (level >= stats.level && level - stats.level <= 20))) {
        if (stats.levelStart < 0)
            stats.levelStart := level
        else if (level > stats.level)
            stats.levelMarks.Push({ms: SessionMs(), level: level})
        stats.level := level
    }
    if (money >= 0) {
        if (stats.moneyStart < 0)
            stats.moneyStart := money
        stats.money := money
    }
}

; Only believe a number if two readings give the same one
Agreed(name, first, second) {
    previous := reader.last.Has(name) ? reader.last[name] : -2
    best := first >= 0 ? first : second
    if (best >= 0)
        reader.last[name] := best
    if (first >= 0 && first = second)
        return first
    return (best >= 0 && best = previous) ? best : -1
}

ReadBait() {
    if !cfg.BaitWarn
        return
    BaitSeen(ParseBait(ReadArea("bait", false, 0, 3)), ParseBait(ReadArea("bait", 2, 0, 3)))
}

; first and second are the two readings, -1 if unreadable. A number that follows
; on from the last one is accepted. Anything else (a sudden jump, or the first
; reading) has to come up several casts in a row before it is believed.
BaitSeen(first, second) {
    global warning
    if (first < 0 && second < 0)
        return
    if (first >= 0 && second >= 0 && first != second) {
        reader.nextBait := 0          ; they disagree, so look again after the next cast
        return
    }
    count := Max(first, second)
    used := stats.casts - stats.baitCasts
    expected := stats.bait >= 0 && count <= stats.bait && stats.bait - count <= used + 3
    if !expected {
        if (stats.baitMaybe >= 0 && Abs(stats.baitMaybe - count) <= 3)
            stats.baitHits += 1
        else
            stats.baitHits := 1
        stats.baitMaybe := count
        if (count > cfg.BaitLow)
            needed := stats.bait < 0 ? 2 : 3
        else
            needed := first = second ? 3 : 5      ; be surer still before warning
        if (stats.baitHits < needed) {
            reader.nextBait := 0
            return
        }
    }
    stats.bait := count
    stats.baitCasts := stats.casts
    stats.baitMaybe := -1
    stats.baitHits := 0
    if (count > cfg.BaitLow) {
        stats.baitWarned := false
    } else if !stats.baitWarned {
        stats.baitWarned := true
        warning := "Bait is running low: " count " left."
        PlayTune("warn")
        Say("Bait is running low")
        Notify("DiscordBait", "Bait is running low: " count " left.")
    }
}

ReadQuest() {
    if !cfg.QuestAlert
        return
    wanted := ParseQuest(ReadArea("quest"))
    if (wanted = "")
        wanted := ParseQuest(ReadArea("quest", true))
    if (wanted != "" && LettersOnly(wanted) != LettersOnly(stats.quest)) {
        stats.quest := wanted
        stats.questDone := false
    }
}

; At the start of a session
FirstReadings() {
    if !Active()
        return
    now := A_TickCount
    reader.nextWallet := now + 60000
    reader.nextBait := now + 90000
    reader.nextQuest := now + 120000
    ReadWallet()
    ReadWallet()
    ReadBait()
    ReadQuest()
}

; Called just after casting, before the first SHAKE appears, so no time is lost.
; The last catch message, plus at most one other reading.
TimedReadings() {
    if !Active()
        return
    if reader.catchPending
        ReadCatches()
    if !Active()
        return
    now := A_TickCount
    if (cfg.Wallet && now >= reader.nextWallet) {
        reader.nextWallet := now + 60000
        ReadWallet()
    } else if (cfg.BaitWarn && now >= reader.nextBait) {
        reader.nextBait := now + 90000
        ReadBait()
    } else if (cfg.QuestAlert && now >= reader.nextQuest) {
        reader.nextQuest := now + 120000
        ReadQuest()
    }
}

; 1234567 -> 1,234,567
Commas(value) => RegExReplace(value, "\G\d+?(?=(\d{3})+(?!\d))", "$0,")

NextLevelText() {
    marks := stats.levelMarks
    if (marks.Length < 2 || marks[marks.Length].level <= marks[1].level)
        return "needs two level-ups to estimate"
    each := (marks[marks.Length].ms - marks[1].ms) / (marks[marks.Length].level - marks[1].level)
    left := each - (SessionMs() - marks[marks.Length].ms)
    return left < 60000 ? "any moment" : "about " Round(left / 60000) " min"
}

; ============================================================
;  Spoken alerts (the Windows voice)
; ============================================================
Voice() {
    static speaker := 0, failed := false
    if (!speaker && !failed) {
        try
            speaker := ComObject("SAPI.SpVoice")
        catch
            failed := true
    }
    return speaker
}

Say(text, volume := -1) {
    if (volume < 0) {
        if (!cfg.Sounds || !cfg.Speak)
            return
        volume := cfg.Volume
    }
    speaker := Voice()
    if !speaker
        return
    try {
        speaker.Volume := Max(0, Min(100, Round(volume)))
        speaker.Speak(text, 1)          ; 1 = carry on while it talks
    }
}

; ============================================================
;  Live graph of the progress bar while reeling
; ============================================================
GraphReset() {
    graph.values := []
    graph.every := 150
    graph.next := 0
    if graph.win {
        for bar in graph.bars
            bar.Value := 0
    }
}

GraphShow() {
    if (!cfg.ReelGraph || !GameRect(&cx, &cy, &w, &h))
        return
    if !graph.win {
        theme := CurrentTheme()
        window := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x08000020")
        window.BackColor := theme.bg
        window.SetFont("s9 norm c" theme.text, "Segoe UI")
        graph.label := window.AddText("x8 y3 w240 h21", "")
        graph.bars := []
        Loop 60
            graph.bars.Push(window.AddProgress("x" (8 + (A_Index - 1) * 4) " y26 w3 h54 Vertical Range0-100 c"
                . theme.good " Background" theme.bg, 0))
        graph.win := window
        for index, value in graph.values
            graph.bars[index].Value := value
    }
    ; just to the right of the reel bar, clear of everything the macro reads
    graph.win.Show("NoActivate x" (cx + Round(w * 1364 / 1919)) " y" (cy + Round(h * 868 / 1079)) " w256 h86")
    WinSetTransparent 225, graph.win
    DllCall("SetWindowDisplayAffinity", "Ptr", graph.win.Hwnd, "UInt", 0x11)
}

GraphUpdate(level, ms) {
    if (!cfg.ReelGraph || !graph.win || level < 0 || ms < graph.next)
        return
    graph.next := ms + graph.every
    if (graph.values.Length >= graph.bars.Length) {
        ; full: squeeze two samples into one and carry on at half the speed
        halved := []
        Loop graph.values.Length // 2
            halved.Push((graph.values[A_Index * 2 - 1] + graph.values[A_Index * 2]) // 2)
        graph.values := halved
        graph.every *= 2
        for index, bar in graph.bars
            bar.Value := index <= halved.Length ? halved[index] : 0
    }
    graph.values.Push(Round(level * 100))
    graph.bars[graph.values.Length].Value := Round(level * 100)
    graph.label.Value := "Progress " Round(level * 100) "%     " Format("{:.1f}", ms / 1000) " s"
}

GraphHide() {
    if graph.win
        graph.win.Hide()
}

GraphDestroy() {
    if graph.win {
        graph.win.Destroy()
        graph.win := 0
    }
}

; ============================================================
;  Personal bests and all-time records
; ============================================================
; Counts the fish caught in the last 60 minutes of fishing
NoteCatchTime() {
    now := SessionMs()
    stats.catchTimes.Push(now)
    while (now - stats.catchTimes[1] > 3600000)
        stats.catchTimes.RemoveAt(1)
    stats.bestHour := Max(stats.bestHour, stats.catchTimes.Length)
}

; The first time, fill in what can be worked out from the history file
SeedRecords() {
    if (IniRead(totalsPath, "Best", "Seeded", "") != "" || !FileExist(historyPath))
        return
    try {
        Loop Read historyPath {
            if (A_Index = 1)
                continue
            fields := []
            Loop Parse A_LoopReadLine, "CSV"
                fields.Push(A_LoopField)
            if (fields.Length < 6 || !IsNumber(fields[5]) || !IsNumber(fields[6]))
                continue
            for record in [["Catches", Number(fields[6])], ["Session", Round(fields[5] * 60)]] {
                old := IniRead(totalsPath, "Best", record[1], "0")
                if (record[2] > (IsNumber(old) ? Number(old) : 0)) {
                    IniWrite record[2], totalsPath, "Best", record[1]
                    day := StrReplace(fields[1], "-")
                    IniWrite RegExMatch(day, "^\d{8}$") ? FormatTime(day, "d MMM yyyy") : fields[1]
                        , totalsPath, "Best", record[1] "Date"
                }
            }
        }
    }
    IniWrite 1, totalsPath, "Best", "Seeded"
}

UpdateRecords() {
    today := FormatTime(, "d MMM yyyy")
    for record in [["Hour", stats.bestHour], ["Catches", stats.caught], ["Session", SessionMs() // 1000],
        ["Heaviest", stats.heaviest]] {
        old := IniRead(totalsPath, "Best", record[1], "0")
        if (record[2] > (IsNumber(old) ? Number(old) : 0)) {
            IniWrite record[2], totalsPath, "Best", record[1]
            IniWrite today, totalsPath, "Best", record[1] "Date"
            if (record[1] = "Heaviest")
                IniWrite stats.heaviestName, totalsPath, "Best", "HeaviestName"
        }
    }
}

BestLine(key) {
    value := IniRead(totalsPath, "Best", key, "")
    if (value = "")
        return "-"
    date := IniRead(totalsPath, "Best", key "Date", "")
    if (key = "Session" && IsNumber(value))
        value := Clock(Number(value) * 1000)
    if (key = "Heaviest")
        value .= " kg " IniRead(totalsPath, "Best", "HeaviestName", "")
    return value (date = "" ? "" : "  (" date ")")
}

RecordsText() {
    total := NowTotals()
    judged := total.Caught + total.Lost
    text := "PERSONAL BESTS"
        . "`nLongest catch streak:  " total.BestStreak
        . "`nMost fish in one hour:  " BestLine("Hour")
        . "`nMost fish in one session:  " BestLine("Catches")
        . "`nLongest session:  " BestLine("Session")
        . "`nHeaviest fish:  " BestLine("Heaviest")
        . "`n`nALL-TIME"
        . "`nSessions:  " total.Sessions
        . "`nTime fishing:  " Clock(total.Seconds * 1000)
        . "`nFish caught:  " Commas(total.Caught)
        . "`nFish lost:  " Commas(total.Lost)
        . "`nCatch rate:  " (judged ? Round(100 * total.Caught / judged) "%" : "-")
        . "`nCatches per hour:  " (total.Seconds >= 60 ? Round(total.Caught * 3600 / total.Seconds) : "-")
        . "`nRecasts:  " total.Recasts
        . "`nUnreadable reels:  " total.Unsure
    byRod := RodTotalsText()
    return byRod = "" ? text : text "`n`n" byRod
}

; ============================================================
;  Undoing auto-tune changes
; ============================================================
; Kept in the settings file as profile,setting,before,after;...
TuneLog() {
    entries := []
    for item in StrSplit(IniRead(iniPath, "Tune", "Log", ""), ";") {
        parts := StrSplit(item, ",")
        if (parts.Length = 4 && (parts[2] = "LeadMs" || parts[2] = "FishLeadMs" || parts[2] = "HoverPx")
            && IsNumber(parts[3]) && IsNumber(parts[4]))
            entries.Push(parts)
    }
    return entries
}

SaveTuneLog(entries) {
    while (entries.Length > 20)
        entries.RemoveAt(1)
    text := ""
    for parts in entries
        text .= (text = "" ? "" : ";") parts[1] "," parts[2] "," parts[3] "," parts[4]
    IniWrite text, iniPath, "Tune", "Log"
}

; Moves a profile's entries to its new name, or removes them if name is ""
RenameTuneLog(old, name) {
    kept := []
    for parts in TuneLog() {
        if (parts[1] = old) {
            if (name = "")
                continue
            parts[1] := name
        }
        kept.Push(parts)
    }
    SaveTuneLog(kept)
}

UndoTune(controls, before) {
    win := settingsWin
    win.Opt("+OwnDialogs")
    entries := TuneLog()
    found := 0
    for index, parts in entries {
        if (parts[1] = cfg.ActiveProfile)
            found := index
    }
    if !found {
        MsgBox "There are no auto-tune changes to undo for the '" cfg.ActiveProfile "' profile.", "Undo", "Iconi"
        return
    }
    name := entries[found][2]
    back := Number(entries[found][3])
    label := Map("LeadMs", "Reel lead", "FishLeadMs", "Fish prediction", "HoverPx", "Hover zone")[name]
    answer := MsgBox("Undo the last auto-tune change?`n`n" label " will go from " cfg.%name% " back to " back ".",
        "Undo auto-tune", "YesNo Icon? Default2")
    if (answer != "Yes" || settingsWin != win)
        return
    if !ApplySettings(controls, before)       ; keep any other changes made in this window
        return
    CloseSettings()
    ResetTuner()
    for index, item in tuneList {
        if (item[1] = name)       ; don't try the same change again straight away
            tune.dirs[index] := Number(entries[found][4]) > back ? -1 : 1
    }
    cfg.%name% := back
    SaveKey(name, back)
    id := cfg.ActiveProfile "|" name
    if stats.tuned.Has(id)
        stats.tuned[id].to := back
    entries.RemoveAt(found)
    SaveTuneLog(entries)
    UpdatePanel()
    OpenSettings()
}

; ============================================================
;  Matching the rod profile to the rod you're holding
; ============================================================
; Reads the name in the selected hotbar slot, both ways. spot is its centre, or -1
; to use the first slot of a full hotbar.
ReadSlot(spot) {
    if !GameRect(&cx, &cy, &w, &h)
        return ["", ""]
    middle := spot >= 0 ? spot * 1919 / w : 684
    area := [Round(middle - 32), 1012, 64, 64]      ; just inside the white outline
    return [CleanRodName(ReadArea("slot", false, area, 3)), CleanRodName(ReadArea("slot", true, area, 3))]
}

; "1 Clever Rod / Of The / Depths" becomes "Clever Rod Of The Depths"
CleanRodName(text) {
    name := Trim(RegExReplace(RegExReplace(text, "[^A-Za-z' -]+", " "), "\s+", " "), " '-")
    return RegExReplace(name, "^(?:[Iil]{1,3}\s+)+")     ; the slot's number 1 read as letters
}

LongerName(reads) => StrLen(LettersOnly(reads[1])) >= StrLen(LettersOnly(reads[2])) ? reads[1] : reads[2]

ProfileSection(name) => name = "Default" ? "Settings" : "Rod." name

BoundRods(name) => IniRead(iniPath, ProfileSection(name), "RodNames", "")

; Which profile suits this rod? Rods you've listed for a profile come before
; profile names. The longest match wins, and a tie keeps the current profile.
MatchProfile(reads) {
    best := ""
    bestScore := 0
    for entry in ProfileList() {
        score := 0
        for rod in StrSplit(BoundRods(entry), ",", " ") {
            if (NameMatches(reads[1], rod) || NameMatches(reads[2], rod))
                score := Max(score, 1000 + StrLen(LettersOnly(rod)))
        }
        if (entry != "Default" && (NameMatches(reads[1], entry) || NameMatches(reads[2], entry)))
            score := Max(score, StrLen(LettersOnly(entry)))
        if (score && (score > bestScore || (score = bestScore && entry = cfg.ActiveProfile))) {
            best := entry
            bestScore := score
        }
    }
    return best
}

; Done before the first cast after starting or resuming
CheckRodProfile() {
    global warning
    if (!reader.rodDue || !Active())
        return
    reader.rodDue := false
    ; nothing to choose between until there is a second profile,
    ; but the live view still shows the rod's name
    switching := cfg.AutoProfile && ProfileList().Length > 1
    if (!switching && !cfg.LiveView)
        return
    if !ReaderReady()
        return                  ; the panel already says why
    reads := ReadSlot(FindHighlight())
    if !Active() {
        reader.rodDue := true
        return
    }
    shown := LongerName(reads)
    if (StrLen(LettersOnly(shown)) >= 3)
        live.rod := shown
    if !switching
        return
    if (StrLen(LettersOnly(shown)) < 3) {
        warning := "Couldn't read your rod's name, so still using the '" cfg.ActiveProfile "' profile."
        return
    }
    match := MatchProfile(reads)
    if (match = "") {
        warning := "No profile for '" shown "', so still using '" cfg.ActiveProfile "'."
    } else if (match != cfg.ActiveProfile) {
        SwitchProfile(match)
        if (!stats.reelCount && !stats.recasts)
            stats.rods := Map()          ; nothing was fished with the old one
        stats.rods[match] := true
        warning := "Switched to the '" match "' profile."
    } else if (InStr(warning, "profile") && !InStr(warning, "Switched")) {
        warning := ""
    }
}

; The "Read my rod" button: adds the held rod to the box
ReadRodNow(box) {
    win := settingsWin
    if !LookAtGame(win, &spot := -1, &reads := ["", ""])
        return
    win.Opt("+OwnDialogs")
    name := LongerName(reads)
    if (spot < 0) {
        MsgBox "No hotbar slot looks selected. Equip your rod in Roblox, then try again.", "Read my rod", "Icon!"
    } else if (StrLen(LettersOnly(name)) < 3) {
        MsgBox((reader.failed != "" ? "Screen reading isn't working: " reader.failed
            : "Couldn't read the name. You can type it into the box instead."), "Read my rod", "Icon!")
    } else {
        box.Value := Trim(box.Value, " ,") = "" ? name : Trim(box.Value, " ,") ", " name
        MsgBox("Added '" name "'.`n`nDelete the enchant word if the profile should be used with any enchant, "
            . "then press Save.", "Read my rod", "Iconi")
    }
}

; Briefly switches to Roblox to read the held rod. False if the window was closed meanwhile.
LookAtGame(win, &spot, &reads) {
    if !WinExist(Game) {
        win.Opt("+OwnDialogs")
        MsgBox "Open Roblox first.", "Read my rod", "Icon!"
        return false
    }
    win.Hide()
    WinActivate Game
    if WinWaitActive(Game, , 2) {
        Sleep 800
        spot := FindHighlight()
        if (spot >= 0)
            reads := ReadSlot(spot)
    }
    if (settingsWin != win)
        return false
    win.Show()
    return true
}

BindingsText() {
    text := ""
    for entry in ProfileList() {
        rods := BoundRods(entry)
        if (rods != "")
            text .= "`n" entry ":  " rods
    }
    return text = "" ? "No rods listed yet." : "Listed now:" text
}

; ============================================================
;  Top 15 heaviest catches and Bestiary records
; ============================================================
; Kept in the totals file as [Top] 1=weight|name|date
TopCatches() {
    list := []
    Loop 15 {
        parts := StrSplit(IniRead(totalsPath, "Top", A_Index, ""), "|")
        if (parts.Length = 3 && IsNumber(parts[1]))
            list.Push({kg: Number(parts[1]), name: parts[2], date: parts[3]})
    }
    return list
}

AddTopCatch(name, kg) {
    list := TopCatches()
    today := FormatTime(, "d MMM yyyy")
    name := StrReplace(name, "|")
    position := list.Length + 1
    for index, item in list {
        ; the same message read twice
        if (item.kg = kg && item.date = today && SubStr(LettersOnly(item.name), -5) = SubStr(LettersOnly(name), -5))
            return
        if (kg > item.kg && position > index)
            position := index
    }
    if (position > 15)
        return
    list.InsertAt(position, {kg: kg, name: name, date: today})
    while (list.Length > 15)
        list.Pop()
    for index, item in list
        IniWrite item.kg "|" item.name "|" item.date, totalsPath, "Top", index
}

TopText() {
    text := ""
    for index, item in TopCatches()
        text .= "`n" index ".  " item.kg " kg  -  " item.name "  (" item.date ")"
    if (text = "")
        return "No catches recorded yet.`n`nThey're added as you fish, while 'Keep a top 15' is ticked "
            . "on the Catches tab."
    return SubStr(text, 2)
}

HasRecordLine(text) => RegExMatch(text, "i)highest\s*weight") ? true : false

; The game said "Bestiary: New Highest Weight!"
NewBest(name, kg) {
    global warning
    stats.bests += 1
    stats.bestAt := A_TickCount
    label := name = "" ? "your last catch" : name " (" kg " kg)"
    if cfg.BestiaryAlert {
        warning := "New highest weight: " label
        PlayTune("warn")
        Say("New highest weight. " name)
    }
    if cfg.BestiaryShot
        SaveCatchShot("new-highest-weight")
    Notify("DiscordCatches", "New highest weight: " label)
}

; ============================================================
;  Discord alerts (through your own channel's webhook link)
; ============================================================
; Only real Discord webhook links are accepted, so nothing can be sent anywhere else
ValidWebhook(url) => RegExMatch(Trim(url),
    "i)^https://((ptb|canary)\.)?discord(app)?\.com/api/(v\d+/)?webhooks/\d+/[\w-]+$") ? true : false

; kind is the setting that allows this alert
Notify(kind, message) {
    if (!cfg.DiscordOn || !cfg.%kind% || !ValidWebhook(cfg.DiscordUrl))
        return
    try {
        post := BuildPost(message, cfg.DiscordShot)
        if (outbox.Length >= 10)
            outbox.RemoveAt(1)
        outbox.Push(post)
        SetTimer DiscordPump, 500
    }
}

BuildPost(message, withShot) {
    text := "**Fisch macro:** " message
    if (stats.started != "")
        text .= "`nCaught " stats.caught ", lost " stats.lost ", time " Clock(SessionMs())
    ; "parse": [] means a fish name can never ping anyone
    json := '{"content":"' JsonSafe(text) '","allowed_mentions":{"parse":[]}}'
    picture := 0
    if (withShot && Snapshot(sendPath)) {
        picture := FileRead(sendPath, "RAW")
        try FileDelete sendPath
    }
    boundary := "fischboundary" A_TickCount
    head := "--" boundary "`r`nContent-Disposition: form-data; name=`"payload_json`"`r`n"
        . "Content-Type: application/json`r`n`r`n" json "`r`n"
    if picture
        head .= "--" boundary "`r`nContent-Disposition: form-data; name=`"files[0]`"; filename=`"fisch.png`"`r`n"
            . "Content-Type: image/png`r`n`r`n"
    tail := (picture ? "`r`n" : "") "--" boundary "--`r`n"
    return {body: JoinBytes(head, picture, tail), type: "multipart/form-data; boundary=" boundary,
        request: 0, began: 0, next: 0, tries: 0, pictured: picture ? true : false}
}

JsonSafe(text) {
    text := StrReplace(text, "\", "\\")
    text := StrReplace(text, '"', '\"')
    text := StrReplace(text, "`r", "")
    text := StrReplace(text, "`n", "\n")
    return StrReplace(text, "`t", " ")
}

; Text, then the picture's bytes, then more text, as the kind of list Windows can send
JoinBytes(head, picture, tail) {
    first := Buffer(StrPut(head, "UTF-8"))
    StrPut(head, first, "UTF-8")
    last := Buffer(StrPut(tail, "UTF-8"))
    StrPut(tail, last, "UTF-8")
    headSize := first.Size - 1          ; leave off the end-of-text marker
    pictureSize := picture ? picture.Size : 0
    tailSize := last.Size - 1
    bytes := ComObjArray(0x11, headSize + pictureSize + tailSize)
    DllCall("oleaut32\SafeArrayAccessData", "Ptr", ComObjValue(bytes), "Ptr*", &data := 0, "HRESULT")
    DllCall("RtlMoveMemory", "Ptr", data, "Ptr", first, "UPtr", headSize)
    if pictureSize
        DllCall("RtlMoveMemory", "Ptr", data + headSize, "Ptr", picture, "UPtr", pictureSize)
    DllCall("RtlMoveMemory", "Ptr", data + headSize + pictureSize, "Ptr", last, "UPtr", tailSize)
    DllCall("oleaut32\SafeArrayUnaccessData", "Ptr", ComObjValue(bytes), "HRESULT")
    return bytes
}

StartPost(post, background) {
    request := ComObject("WinHttp.WinHttpRequest.5.1")
    request.Open("POST", Trim(cfg.DiscordUrl) "?wait=true", background)
    request.SetTimeouts(5000, 5000, 15000, 15000)
    request.SetRequestHeader("Content-Type", post.type)
    request.Send(post.body)
    return request
}

; Sends waiting alerts one at a time without holding up fishing.
; If the internet is down (a disconnect, say) it keeps trying for about 10 minutes.
DiscordPump() {
    global warning
    if (running && !paused && reel.open)
        return                      ; never interrupt a reel
    if !outbox.Length {
        SetTimer DiscordPump, 0
        return
    }
    post := outbox[1]
    if !post.request {
        if (A_TickCount < post.next)
            return
        if !ValidWebhook(cfg.DiscordUrl) {
            outbox.RemoveAt(1)
            return
        }
        try {
            post.request := StartPost(post, true)
            post.began := A_TickCount
        } catch {
            RetryLater(post)
        }
        return
    }
    status := 0
    try {
        if !post.request.WaitForResponse(0) {
            if (A_TickCount - post.began > 60000) {
                post.request.Abort()
                RetryLater(post)
            }
            return
        }
        status := post.request.Status
    } catch {
        RetryLater(post)
        return
    }
    if (status >= 200 && status < 300) {
        outbox.RemoveAt(1)
        if InStr(warning, "Discord")
            warning := ""
    } else if (status = 429 || status >= 500) {
        RetryLater(post)            ; Discord is busy
    } else {
        outbox.RemoveAt(1)
        warning := "Discord refused the alert (code " status "). Check the webhook link."
    }
}

RetryLater(post) {
    global warning
    post.request := 0
    post.tries += 1
    post.next := A_TickCount + 30000
    if (post.tries < 20)
        return
    if (outbox.Length && outbox[1] = post)
        outbox.RemoveAt(1)
    warning := "A Discord alert couldn't be sent."
}

; The "Send test message" button
TestDiscord(controls, before) {
    win := settingsWin
    win.Opt("+OwnDialogs")
    if !ValidWebhook(controls["DiscordUrl"].Value) {
        MsgBox("Paste your webhook link into the box first. It starts with https://discord.com/api/webhooks/",
            "Discord test", "Icon!")
        return
    }
    if !ApplySettings(controls, before)
        return
    ; show Roblox for a moment so the test includes a screenshot, like a real alert
    switched := false
    if (cfg.DiscordShot && WinExist(Game)) {
        win.Hide()
        switched := true
        WinActivate Game
        if WinWaitActive(Game, , 2)
            Sleep 800
    }
    result := ""
    pictured := false
    try {
        post := BuildPost("Test message. Alerts are working.", cfg.DiscordShot)
        pictured := post.pictured
        if (switched && settingsWin = win)
            win.Show()
        status := StartPost(post, false).Status
        if (status < 200 || status >= 300)
            result := "Discord refused it (code " status "). Copy the webhook link again."
    } catch as problem {
        result := "It couldn't be sent: " problem.Message
    }
    if (settingsWin != win)
        return
    win.Show()
    win.Opt("+OwnDialogs")
    if (result != "")
        MsgBox result, "Discord test", "Icon!"
    else
        MsgBox("Sent. Check your Discord channel."
            . (cfg.DiscordShot && !pictured ? "`n`nNo screenshot was attached because Roblox wasn't open." : ""),
            "Discord test", "Iconi")
}

; ============================================================
;  Failure screenshots
; ============================================================
SaveShot(reason) {
    if !cfg.SaveFailShots
        return
    try {
        DirCreate shotFolder
        Snapshot(shotFolder "\" FormatTime(, "yyyyMMdd-HHmmss") "-" reason ".png")
        TrimShots(shotFolder, 20)
    }
}

; Catch screenshots have their own folder, so failure ones can't push them out
SaveCatchShot(reason) {
    try {
        DirCreate catchFolder
        Snapshot(catchFolder "\" FormatTime(, "yyyyMMdd-HHmmss") "-" reason ".png")
        TrimShots(catchFolder, 50)
    }
}

; Saves a picture of the game window, and only while the game is in front
Snapshot(path) {
    if !WinActive(Game)
        return false
    try {
        WinGetClientPos &cx, &cy, &w, &h, Game
        picture := {w: 0, h: 0, dc: 0, bmp: 0, bits: 0}
        if !Grab(picture, cx, cy, w, h)
            return false
        DllCall("DeleteDC", "Ptr", picture.dc)     ; release the bitmap before saving it
        SavePng(picture.bmp, path)
        DllCall("DeleteObject", "Ptr", picture.bmp)
        return FileExist(path) ? true : false
    }
    return false
}

SavePng(bitmap, path) {
    DllCall("LoadLibrary", "Str", "gdiplus", "Ptr")
    startup := Buffer(24, 0)
    NumPut("UInt", 1, startup)
    token := 0
    DllCall("gdiplus\GdiplusStartup", "Ptr*", &token, "Ptr", startup, "Ptr", 0)
    image := 0
    DllCall("gdiplus\GdipCreateBitmapFromHBITMAP", "Ptr", bitmap, "Ptr", 0, "Ptr*", &image)
    pngId := Buffer(16)
    DllCall("ole32\CLSIDFromString", "WStr", "{557CF406-1A04-11D3-9A73-0000F81EF32E}", "Ptr", pngId)
    DllCall("gdiplus\GdipSaveImageToFile", "Ptr", image, "WStr", path, "Ptr", pngId, "Ptr", 0)
    DllCall("gdiplus\GdipDisposeImage", "Ptr", image)
    DllCall("gdiplus\GdiplusShutdown", "Ptr", token)
}

; Delete the oldest screenshots (names start with the date, so they sort by age)
TrimShots(folder, keep) {
    names := ""
    Loop Files folder "\*.png"
        names .= A_LoopFileName "`n"
    list := StrSplit(Sort(RTrim(names, "`n")), "`n")
    Loop Max(0, list.Length - keep)
        FileDelete folder "\" list[A_Index]
}

; ---------- Screen pictures ----------
; Copies part of the screen into memory (img remembers the bitmap for reuse)
Grab(img, screenX, screenY, width, height) {
    if (width != img.w || height != img.h) {
        if img.dc {
            DllCall("DeleteDC", "Ptr", img.dc)
            DllCall("DeleteObject", "Ptr", img.bmp)
        }
        info := Buffer(40, 0)
        NumPut("UInt", 40, info, 0)
        NumPut("Int", width, info, 4)
        NumPut("Int", -height, info, 8)    ; negative = top row first
        NumPut("UShort", 1, info, 12)
        NumPut("UShort", 32, info, 14)
        bits := 0
        img.dc := DllCall("CreateCompatibleDC", "Ptr", screenDC, "Ptr")
        img.bmp := DllCall("CreateDIBSection", "Ptr", img.dc, "Ptr", info, "UInt", 0, "Ptr*", &bits, "Ptr", 0, "UInt", 0, "Ptr")
        DllCall("SelectObject", "Ptr", img.dc, "Ptr", img.bmp, "Ptr")
        img.bits := bits
        img.w := width
        img.h := height
    }
    ok := DllCall("BitBlt", "Ptr", img.dc, "Int", 0, "Int", 0, "Int", width, "Int", height
        , "Ptr", screenDC, "Int", screenX, "Int", screenY, "UInt", 0x00CC0020)
    DllCall("GdiFlush")
    return ok && img.bits
}

; Where the game window is. Remembered for half a second to save time.
GameRect(&x, &y, &w, &h) {
    static when := 0, sx := 0, sy := 0, sw := 0, sh := 0
    if (A_TickCount - when > 500) {
        if !WinExist(Game)
            return false
        WinGetClientPos &sx, &sy, &sw, &sh, Game
        when := A_TickCount
    }
    x := sx
    y := sy
    w := sw
    h := sh
    return w > 0 && h > 0
}

; ---------- SHAKE button ----------
; Looks for the button's blue ring, even if part of it is covered
FindShake(&bx, &by) {
    if !GameRect(&cx, &cy, &w, &h)
        return false
    top := Round(h * 0.03)
    if !Grab(shot, cx, cy + top, w, Round(h * 0.90))
        return false
    radius := 66.5 * h / 1079
    tries := 0
    y := 0
    while (y < shot.h) {
        ; collect the middle of each short blue run on this row
        runs := []
        rowStart := shot.bits + y * shot.w * 4
        x := 0
        while (x < shot.w) {
            ; quick test of the blue value first, as most pixels fail it
            if (NumGet(rowStart, x * 4, "UChar") < 190 || !Ring(x, y)) {
                x += 4
                continue
            }
            a := x
            while (Ring(a - 1, y) && x - a < 90)
                a -= 1
            b := x
            while (Ring(b + 1, y) && b - a < 90)
                b += 1
            if (b - a < 90)
                runs.Push((a + b) / 2)
            while Ring(b + 1, y)
                b += 1
            x := b + 2
        }
        ; two runs could be the two sides of the circle
        for i, leftSide in runs {
            j := i + 1
            while (j <= runs.Length) {
                rightSide := runs[j]
                j += 1
                half := (rightSide - leftSide) / 2
                if (half > radius + 2)
                    break
                if (half < 22)
                    continue
                tries += 1
                if (tries > 400)
                    return false
                rise := Sqrt(Max(radius * radius - half * half, 0))
                mx := (leftSide + rightSide) / 2
                for centre in [y - rise, y + rise] {
                    for nudge in [0, -3, 3] {
                        if IsButton(mx, centre + nudge, radius) {
                            bx := Round(mx)
                            by := Round(centre + nudge) + top
                            return true
                        }
                    }
                }
            }
        }
        y += 14
    }
    return false
}

; Is this pixel the blue of the button's ring (allowing for some dimming)?
Ring(x, y) {
    if (x < 0 || y < 0 || x >= shot.w || y >= shot.h)
        return false
    c := NumGet(shot.bits, (y * shot.w + x) * 4, "UInt")
    red := c >> 16 & 255
    green := c >> 8 & 255
    blue := c & 255
    return blue >= 190 && blue - red >= 75 && green - red >= 40
}

; Is there a hollow blue circle here? Up to 9 of 24 points may be covered.
IsButton(mx, my, radius) {
    hits := 0
    Loop 24 {
        angle := (A_Index - 1) * 0.2617994
        co := Cos(angle)
        si := Sin(angle)
        x := Round(mx + radius * co)
        y := Round(my + radius * si)
        dx := Round(2 * co)
        dy := Round(2 * si)
        if (Ring(x, y) || Ring(x + dx, y + dy) || Ring(x - dx, y - dy))
            hits += 1
        else if (A_Index - 1 - hits >= 10)
            return false
    }
    if (hits < 15)
        return false
    inside := 0
    outside := 0
    Loop 12 {
        angle := (A_Index - 1) * 0.5235988
        if Ring(Round(mx + (radius - 17) * Cos(angle)), Round(my + (radius - 17) * Sin(angle)))
            inside += 1
        if Ring(Round(mx + (radius + 10) * Cos(angle)), Round(my + (radius + 10) * Sin(angle)))
            outside += 1
    }
    return inside <= 2 && outside <= 6
}

; ---------- Reel bar ----------
; True only if both the fish line and the bar are on screen
ReelShowing() {
    return Look(&bar, &fish, &size, &inside) && bar != ""
}

; True if the fish line is on screen. bar is "" if the bar can't be seen.
Look(&bar, &fish, &size, &inside) {
    bar := ""
    size := 0
    inside := false
    if !GameRect(&cx, &cy, &w, &h)
        return false
    left := Round(w * TrackLeft)
    top := Round(h * AboveY)
    ; the picture reaches down far enough to include the progress bar
    if !Grab(frame, cx + left, cy + top, Round(w * TrackRight) - left + 1, Round(h * (ProgY + 12 / 1079)) - top + 1)
        return false
    frame.screenW := w
    frame.screenH := h
    mid := Round(h * RowY) - top
    if !FindLine(mid, &f)
        return false
    fish := f + w * 4.5 / 1919
    ; white bar (fish inside) first, then brown bar (fish outside)
    if FindSpan(mid, IsWhite, &l, &r) {
        inside := true
        bar := (l + r) / 2
        size := r - l
    } else if FindSpan(mid, IsBrown, &l, &r) {
        bar := (l + r) / 2
        size := r - l
    }
    return true
}

; How full the progress bar is (0 to 1), or -1 if it can't be read.
; Searches a few pixels around the expected spot rather than relying on exact ones.
Progress() {
    left := Round(frame.screenW * TrackLeft)
    top := Round(frame.screenH * AboveY)
    middle := Round(frame.screenH * ProgY) - top
    first := Round(frame.screenW * ProgLeft) - left + 1     ; where the fill starts
    last := Round(frame.screenW * ProgRight) - left         ; where it ends when full
    longest := 0
    Loop 11 {                       ; rows from 5 above to 5 below
        row := middle + A_Index - 6
        if (row < 0 || row >= frame.h)
            continue
        x := first - 4
        while (x <= first + 4 && !IsFill(Pix(x, row)))
            x += 1
        if (x > first + 4)
            continue                ; no white starting near the left end
        start := x
        while (x < last + 3 && IsFill(Pix(x, row)))
            x += 1
        longest := Max(longest, x - start)
    }
    if longest
        return Min(1.0, longest / (last - first))
    ; no white at all: it's an empty bar only if its left end is dark
    ; and the bar itself is really there (dark scenery isn't an empty bar)
    Loop 8 {
        if !IsDark(Pix(first + 2 + A_Index, middle))
            return -1
    }
    return ProgressFrame() ? 0 : -1
}

; Is the progress bar on screen, going by its shape? Checks 16 places along it.
ProgressFrame() {
    if !frame.bits
        return false
    left := Round(frame.screenW * TrackLeft)
    middle := Round(frame.screenH * ProgY) - Round(frame.screenH * AboveY)
    if (middle < 7 || middle + 8 >= frame.h)
        return false
    good := 0
    Loop 16 {
        x := Round(frame.screenW * (762 + (A_Index - 1) * 26) / 1919) - left
        if BarColumn(x, middle)
            good += 1
    }
    return good >= 12
}

BarColumn(x, middle) {
    centre := Light(x, middle)
    if (centre >= 235)          ; filled part: a thin white band
        return Light(x, middle - 7) < 200 && Light(x, middle + 8) < 200
    ; empty part: dark, with a thin lighter rim above and below
    return HasRim(x, middle, centre, -6, -2, -1) && HasRim(x, middle, centre, 2, 7, 1)
}

HasRim(x, middle, centre, first, last, outward) {
    offset := first
    while (offset <= last) {
        rim := Light(x, middle + offset)
        if (rim - centre >= 25 && rim - Light(x, middle + offset + outward) >= 12)
            return true
        offset += 1
    }
    return false
}

Light(x, y) {
    c := Pix(x, y)
    return ((c >> 16 & 255) + (c >> 8 & 255) + (c & 255)) // 3
}

; The fish line can be missed for a moment; the reel isn't over while its progress bar shows.
; Only for 5 seconds after the line was last seen, so it can never carry on forever.
FrameShowing() => Millis() - reel.lineAt < 5000 && ProgressFrame()

IsFill(c) => (c >> 16 & 255) >= 235 && (c >> 8 & 255) >= 235 && (c & 255) >= 235

IsDark(c) => (c >> 16 & 255) <= 70 && (c >> 8 & 255) <= 70 && (c & 255) <= 70

; If the progress bar can't be read, note down what's there so it can be fixed
ProgressReport() {
    static written := false
    if written
        return
    written := true
    try {
        top := Round(frame.screenH * AboveY)
        left := Round(frame.screenW * TrackLeft)
        text := "Window " frame.screenW "x" frame.screenH "`n"
        for screenX in [748, 750, 752, 756, 770, 900, 1100, 1165, 1168, 1169, 1170] {
            x := Round(frame.screenW * screenX / 1919) - left
            text .= "x" screenX ":"
            row := Round(frame.screenH * 968 / 1079) - top
            while (row < frame.h) {
                text .= " " (row + top) "=" Format("{:06X}", Pix(x, row) & 0xFFFFFF)
                row += 1
            }
            text .= "`n"
        }
        path := A_ScriptDir "\fisch_progress_report.txt"
        if FileExist(path)
            FileDelete path
        FileAppend text, path
    }
}

Pix(x, y) => NumGet(frame.bits, (y * frame.w + x) * 4, "UInt")

Near(c, target) {
    return Abs((c >> 16 & 255) - (target >> 16 & 255)) <= cfg.Tolerance
        && Abs((c >> 8 & 255) - (target >> 8 & 255)) <= cfg.Tolerance
        && Abs((c & 255) - (target & 255)) <= cfg.Tolerance
}

IsFish(x, y) => x >= 0 && x < frame.w && Near(Pix(x, y), FishColor)

IsWhite(c) => Near(c, 0xF1F1F1)

; The brown bar is see-through, so match its reddish tint, not one exact shade
IsBrown(c) {
    red := c >> 16 & 255
    redOverGreen := red - (c >> 8 & 255)
    redOverBlue := red - (c & 255)
    return red >= 62 && red <= 140 && redOverGreen >= 14 && redOverGreen <= 48
        && redOverBlue >= 18 && redOverBlue <= 65
}

; The fish line is one colour above, inside and below the bar.
; Look near where it was last time first, as that is much quicker.
FindLine(mid, &f) {
    if (frame.lastLine >= 0 && ScanLine(mid, frame.lastLine - 60, frame.lastLine + 60, &f)) {
        frame.lastLine := f
        return true
    }
    if ScanLine(mid, 0, frame.w - 1, &f) {
        frame.lastLine := f
        return true
    }
    frame.lastLine := -1
    return false
}

ScanLine(mid, from, to, &f) {
    x := Max(0, from)
    end := Min(frame.w - 1, to)
    while (x <= end) {
        if IsFish(x, mid) {
            start := x
            while IsFish(start - 1, mid)
                start -= 1
            stop := x
            while IsFish(stop + 1, mid)
                stop += 1
            width := stop - start + 1
            below := Round(frame.screenH * BelowY) - Round(frame.screenH * AboveY)
            ; the real line is thin and straight; rocks and water of the same colour aren't
            if (width >= frame.screenW * 6 / 1919 && width <= frame.screenW * 11 / 1919
                && NearLine(start, 0) && NearLine(start, below) && StraightLine(start, stop)) {
                f := start
                return true
            }
            x := stop + 1
        }
        x += 4
    }
    return false
}

; Are both edges of the line in the same place on at least 4 of 5 other rows?
StraightLine(start, stop) {
    good := 0
    for screenY in [906, 920, 930, 940, 946] {
        row := Round(frame.screenH * screenY / 1079) - Round(frame.screenH * AboveY)
        if (IsFish((start + stop) // 2, row) && HasEdge(start, row, -1) && HasEdge(stop, row, 1))
            good += 1
    }
    return good >= 4
}

; Does the line's colour end within 2 pixels of x, going the way of side (-1 left, 1 right)?
HasEdge(x, row, side) {
    Loop 5 {
        at := x + A_Index - 3
        if (IsFish(at, row) && !IsFish(at + side, row))
            return true
    }
    return false
}

NearLine(x, row) {
    Loop 7 {
        if IsFish(x + A_Index - 1, row)
            return true
    }
    return false
}

; Finds the widest solid stretch of the bar's colour, ignoring stray pixels.
; Gaps up to 48 pixels are bridged (the arrows and the fish line).
FindSpan(mid, test, &l, &r) {
    gap := frame.screenW * 48 / 1919
    best := 0
    first := -1
    last := -1
    count := 0
    x := 0
    while (x < frame.w + gap + 2) {
        if (x < frame.w && test(Pix(x, mid))) {
            if (first < 0 || x - last > gap) {
                first := x
                count := 0
            }
            last := x
            count += 1
            if (last - first > best && count * 2 >= (last - first) * 0.6) {
                best := last - first
                l := first
                r := last
            }
        }
        x += 2
    }
    if (best < frame.screenW * 0.05)
        return false
    ; tighten the edges to the exact pixel
    if (l > 0 && test(Pix(l - 1, mid)))
        l -= 1
    if (r < frame.w - 1 && test(Pix(r + 1, mid)))
        r += 1
    return true
}

; Precise clock in milliseconds
Millis() {
    static freq := 0
    if !freq
        DllCall("QueryPerformanceFrequency", "Int64*", &freq)
    count := 0
    DllCall("QueryPerformanceCounter", "Int64*", &count)
    return count * 1000 / freq
}

; Hold = bar moves right, release = bar moves left
Reel1() {
    lastBar := ""            ; where the bar was last seen
    lastTime := Millis()     ; and when
    refBar := ""             ; older positions, for measuring speed
    refFish := 0
    refTime := 0
    barSpeed := 0
    fishSpeed := 0
    lastSeen := Millis()
    barSeen := Millis()
    missing := false         ; the fish line is being missed at the moment
    started := Millis()
    while Active() && Millis() - lastSeen < cfg.ReelEndMs && Millis() - barSeen < 5000 {
        if Look(&bar, &fish, &size, &inside) {
            now := Millis()
            lastSeen := now
            reel.lineAt := now
            missing := false
            NoteProgress(Progress(), now)
            live.at := A_TickCount
            live.fish := fish / frame.w
            live.bar := bar = "" ? -1 : bar / frame.w
            live.inside := inside
            reel.frames += 1
            if (reel.frames = 15 && reel.progress < 0)
                ProgressReport()
            if inside
                reel.inside += 1
            if (bar != "") {
                barSeen := now
                if (refBar = "") {
                    refBar := bar
                    refFish := fish
                    refTime := now
                } else if (now - refTime >= 25) {
                    barSpeed := (bar - refBar) / (now - refTime)
                    ; smooth the fish speed and cap it, as some fish jump about
                    jump := Max(-1.0, Min(1.0, (fish - refFish) / (now - refTime)))
                    fishSpeed := (fishSpeed + jump) / 2
                    refBar := bar
                    refFish := fish
                    refTime := now
                }
                reach := size / 2 * cfg.EdgePercent / 100
                aim := (fish - bar) + fishSpeed * cfg.FishLeadMs - barSpeed * cfg.LeadMs
                if (fish < reach)
                    Hold(false)                  ; fish hugging the left end
                else if (fish > frame.w - reach)
                    Hold(true)                   ; fish hugging the right end
                else if (Abs(aim) <= cfg.HoverPx)
                    Hold(!holding)               ; tap to stay put
                else
                    Hold(aim > 0)
                lastBar := bar
                lastTime := now
            } else if (lastBar != "") {
                ; Bar not visible, so the fish is outside it. Head towards the fish,
                ; and if that doesn't find it, sweep back and forth.
                lost := now - lastTime
                if (lost > 800 && !reel.shot) {
                    reel.shot := true          ; once per reel
                    SaveShot("bar-not-seen")
                }
                towards := fish > lastBar
                Hold((lost < 600 || Mod(lost - 600, 1600) >= 800) ? towards : !towards)
            }
        } else if FrameShowing() {
            now := Millis()
            lastSeen := now
            if !missing {
                missing := true
                reel.gaps += 1
            }
            NoteProgress(Progress(), now)
            Hold(!holding)       ; keep the bar about where it is until the line is back
        }
        fought := reel.ms + Millis() - started
        GraphUpdate(reel.progress, fought)
        if (!reel.strong && cfg.StrongSeconds > 0 && fought >= cfg.StrongSeconds * 1000
            && Millis() - lastSeen < 100) {
            reel.strong := true          ; a long fight means a strong fish
            stats.strong += 1
            SetState("Reeling - strong fish", "warn")
            Say("Strong fish on the line")
        }
        Sleep 1
    }
    Hold(false)
}
