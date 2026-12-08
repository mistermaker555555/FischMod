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
;    fisch_read_log.txt     - what was read when a catch message couldn't be made out
;    fisch_weather\         - pictures of weather icons waiting for you to name them
;    fisch_failures\        - screenshots when something goes wrong
;    fisch_catches\         - screenshots of new highest weights and rare catches
; ============================================================
version := "3.18 (8 December 2026)"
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
    ["DiscordCatches", 1], ["DiscordBait", 1], ["LiveView", 1], ["BaitStop", 0], ["BaitStopAt", 0],
    ["DiscordEvery", 0], ["EarnPanel", 1], ["EarnMoney", 1], ["EarnGained", 1],
    ["EarnLevel", 1], ["EarnLevelHour", 1], ["EarnNext", 1],
    ["RareOn", 1], ["RareOdds", 100], ["RareShot", 1], ["WxNew", 1],
    ["XpTrack", 1], ["EarnXp", 1], ["EarnXpHour", 1],
    ["KeyStart", "F6"], ["KeyPause", "h"], ["KeyHelp", "F1"], ["KeySettings", "F7"], ["KeyQuit", "F8"]]
; What the status panel can show: id, label, shown on the one-line panel by default
statList := [["Caught", "Caught", 1], ["Lost", "Lost", 1], ["Rate", "Catch rate", 1], ["Last20", "Last 20 rate", 0],
    ["Recasts", "Recasts", 1], ["Streak", "Streak", 1], ["PerHour", "Catches per hour", 1], ["Time", "Time", 1],
    ["ReelTime", "Average reel time", 0], ["BiteWait", "Average bite wait", 0], ["Profile", "Rod, cast and lead", 0],
    ["Keys", "Key list", 1]]
for item in statList {
    otherDefaults.Push(["Full" item[1], 1])
    otherDefaults.Push(["Mini" item[1], item[3]])
}
for item in WeatherList()
    otherDefaults.Push(["Wx" item[1], 0])      ; which weathers send a Discord message

cfg := {}
for pair in rodDefaults
    ReadSetting(pair[1], pair[2])
for pair in otherDefaults
    ReadSetting(pair[1], pair[2])
cfg.PanelX := IniRead(iniPath, "Settings", "PanelX", "")
cfg.PanelY := IniRead(iniPath, "Settings", "PanelY", "")
cfg.LiveX := IniRead(iniPath, "Settings", "LiveX", "")
cfg.LiveY := IniRead(iniPath, "Settings", "LiveY", "")
cfg.EarnX := IniRead(iniPath, "Settings", "EarnX", "")
cfg.EarnY := IniRead(iniPath, "Settings", "EarnY", "")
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
baitImg := {w: 0, h: 0, dc: 0, bmp: 0, bits: 0}   ; the bait count
wxImg := {w: 0, h: 0, dc: 0, bmp: 0, bits: 0}     ; the weather icons
wxShapes := 0         ; icon shapes the macro knows, loaded when first needed
weatherWin := 0
rareWin := 0
weatherFolder := A_ScriptDir "\fisch_weather"
; Pictures of the XP bar and "+xp" figure at five moments after a catch: as the reel
; ends, after the pause, after the cast, once the bobber has landed, and while waiting.
; The sixth is a spare.
xpShots := []
Loop 6
    xpShots.Push({w: 0, h: 0, dc: 0, bmp: 0, bits: 0})
xpText := {w: 0, h: 0, dc: 0, bmp: 0, bits: 0}     ; the "+xp" figure, ready to be read
; the catch message: as the reel ends, after the pause, after the cast, and a spare
catchShots := []
Loop 4
    catchShots.Push({w: 0, h: 0, dc: 0, bmp: 0, bits: 0})
reader := {ready: false, failed: "", busy: false, errors: 0, engine: 0, decoder: 0, last: Map(),
    nextWallet: 0, nextQuest: 0, catchPending: false, retryAt: 0, unread: 0, rodDue: false,
    oddsRow: 0, rodRead: false, rodShown: "", xpDue: false, xpRetryAt: 0, xpRetries: 0,
    xpEarly: 0, xpHave: [false, false, false, false, false], xpValue: [0, 0, 0, 0, 0], baitRetryAt: 0,
    catchHave: [false, false, false], catchEarly: 0, catchOwed: false, baitTop: 946}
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
; the earnings box: C$, levels, and how fast levels are going up
earn := {win: 0, rows: [], width: 0, height: 0}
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
A_TrayMenu.Add("Earnings box on/off", (*) => ToggleEarn())
A_TrayMenu.Add("Rare catches this session", (*) => ShowRare(true))

OnExit Cleanup
OnMessage 0x0201, PanelMouseDown    ; dragging the panel and live view
OnMessage 0x0231, DragStarted
OnMessage 0x0232, PanelMoved
RetireOldXp()
SeedRecords()
SetupHotkeys()
HotIf CanChat
Hotkey "~/", ChatOpened       ; the ~ lets the key still reach Roblox
HotIf
stateText := "Ready - press " PrettyKey(cfg.KeyStart)
BuildPanel()
BuildLive()
BuildEarn()
SetTimer UpdatePanel, 500
SetTimer UpdateLive, 250
SetTimer UpdateEarn, 500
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
        casts: 0, baitCasts: 0, baitMaybe: -1, baitHits: 0, baitMisses: 0, baitShot: false,
        unreadShot: false, baitFrom: -1, baitFromMs: 0, baitAt: 0,
        levelFromMs: 0, levelAt: 0, updateAt: 0, rare: [], rareSeen: [], oddsUnread: 0,
        wxOn: Map(), wxHits: Map(), wxMisses: Map(), wxUnknown: [], wxSent: Map(),
        expRod: "", expName: "", expProfile: "", expLevel: -1, expMs: 0, expFish: 0,
        xp: 0, xpCatches: 0, xpLast: 0, xpBig: 0, xpMissRow: 0, xpShot: false, xpWantShot: false,
        barFrac: -1, barLevel: -1, barPos: -1, barMs: 0, barFirst: -1, barFirstMs: 0}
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
    answer := MsgBox("Reset all-time totals, personal bests, the top 15, Exp efficiency and the totals for each rod?`n`nThis can't be undone. "
        . "Your history file and settings are kept.", "Reset totals", "YesNo Icon! Default2")
    if (answer != "Yes" || settingsWin != win)
        return
    if FileExist(totalsPath)
        FileDelete totalsPath
    IniWrite 1, totalsPath, "Best", "Seeded"      ; don't bring old bests back from the history file
    IniWrite 1, totalsPath, "XpFix", "Done"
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
    reader.retryAt := 0
    reader.unread := 0
    reader.oddsRow := 0
    reader.rodRead := false
    reader.rodDue := true
    reader.xpDue := false
    reader.xpRetryAt := 0
    reader.xpEarly := 0
    reader.baitRetryAt := 0
    reader.catchHave := [false, false, false]
    reader.catchEarly := 0
    reader.catchOwed := false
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
    ; if this interrupted the self-test while it was reading, let that finish first,
    ; or it would stay frozen (and reading stay blocked) until fishing ended
    if (reader.busy && A_TickCount - reader.busy < 5000) {
        SetTimer Run1, -60
        return
    }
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
        if (!reel.open && BaitStopDue()) {
            StopForBait()
            break
        }
        if (!reel.open && cfg.DiscordEvery > 0 && SessionMs() - stats.updateAt >= cfg.DiscordEvery * 60000) {
            stats.updateAt := SessionMs()
            Notify("DiscordEvery", ProgressText())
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
            ReadCatches(true)
        ReadWallet()
        ReadWallet()          ; twice, so a last level-up is counted
    }
    ReadXp(true)              ; the last catch's XP, from the pictures taken at the time
    ExpTick()                 ; the rod's time and catches since the last level reading
    SaveTotals()
    WriteHistory(stopReason = "" ? "Finished" : stopReason)
    if (alarm || stopReason = "Roblox closed")
        Notify("DiscordProblems", "Fishing stopped: " stopReason)
    UpdatePanel()
    PlayTune(alarm ? "alarm" : "stop")
    if alarm
        SetTimer Say.Bind("Fishing stopped. " stopReason), -1500     ; after the alarm beeps
    ShowSummary()
    if stats.rare.Length
        ShowRare()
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
        if reader.rodRead {
            reader.rodRead := false
            SetExpRod(reader.rodShown)
        }
        SetState("Casting")
        began := A_TickCount
        Cast()
        if reader.xpDue
            SnapXp(3)
        if reader.catchPending
            SnapCatch(3)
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
    XpEarly()            ; the "+xp" figure doesn't stay long, so picture it straight away
    CatchEarly()         ; and the catch message the same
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
        StartCatch()
        stats.expFish += 1
        StartXp()                        ; picture the XP figure now, read it later
        if (cfg.SpeakEvery > 0 && Mod(stats.caught, cfg.SpeakEvery) = 0)
            Say(stats.caught " fish caught")
    } else {
        stats.lost += 1
        stats.streak := 0
        reader.xpDue := false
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
    ; stay within the usual range, stretched to include a value you've set outside it
    lowest := Min(item[3], tune.kept)
    highest := Max(item[4], tune.kept)
    trial := tune.kept + tune.dirs[tune.index] * item[2]
    if (trial < lowest || trial > highest) {
        tune.dirs[tune.index] := -tune.dirs[tune.index]
        trial := tune.kept + tune.dirs[tune.index] * item[2]
    }
    cfg.%name% := Max(lowest, Min(highest, trial))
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
        if (reader.retryAt && A_TickCount >= reader.retryAt) {
            reader.retryAt := 0
            ReadCatches(true)
            if !Active()
                break
        }
        if (reader.xpRetryAt && A_TickCount >= reader.xpRetryAt) {
            reader.xpRetryAt := 0
            reader.xpRetries += 1
            ReadXp(reader.xpRetries >= 2)
            if !Active()
                break
        }
        if (reader.baitRetryAt && A_TickCount >= reader.baitRetryAt) {
            reader.baitRetryAt := 0
            ReadBait(true)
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
    BuildEarn()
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
    for window in [panel, live.win, earn.win] {
        if window
            WinSetExStyle((running && !paused) ? "+0x20" : "-0x20", window)
    }
}

PanelMouseDown(wParam, lParam, msg, hwnd) {
    for window in [panel, live.win, earn.win] {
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
    if (earn.win && hwnd = earn.win.Hwnd) {
        WinGetPos &x, &y, , , earn.win
        cfg.EarnX := x
        cfg.EarnY := y
        IniWrite x, iniPath, "Settings", "EarnX"
        IniWrite y, iniPath, "Settings", "EarnY"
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
        Loop 12 {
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

; The eleven lines of the live view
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
    if (stats.bait < 0)
        bait := stats.baitMisses >= 4 ? "can't read it" : "-"
    else
        bait := Commas(stats.bait) (stats.baitMisses >= 4 ? "  (not seen lately)" : "")
    wallet := !WalletOn() ? "Level and C$:  off" : "Level:  " (stats.level < 0 ? "-" : stats.level)
        . "     C$:  " (stats.money < 0 ? "-" : Commas(stats.money))
    quest := !cfg.QuestAlert ? "off" : stats.quest = "" ? "-" : stats.quest . (stats.questDone ? " (caught)" : "")
    last := !CatchReadingOn() ? "off" : reader.failed != "" ? "screen reading is off"
        : live.last = "" ? "-" : live.last
    lasts := BaitLasts()
    if (lasts = "")
        lasts := stats.bait < 0 || !running ? "-" : "working it out"
    return [position, gauge, shake, "Bait left:  " bait, "Bait lasts:  " lasts, wallet, "Quest fish:  " quest,
        "Held rod:  " (live.rod = "" ? "-" : live.rod), "Profile:  " cfg.ActiveProfile, "Last catch:  " last,
        "Weather:  " WeatherLine(), "XP:  " XpLine()]
}

XpLine() {
    if !cfg.XpTrack
        return "off"
    stale := stats.xpMissRow >= 4
    if !stats.xpCatches
        return stale ? "can't read it" : "-"
    if stale
        return "session +" Commas(Round(stats.xp)) "  (not read lately)"
    return "last +" XpShow(stats.xpLast) ",  session +" Commas(Round(stats.xp))
}

; 5100 -> "5,100", 253.125 -> "253.125"
XpShow(value) {
    if (value = Round(value))
        return Commas(Round(value))
    return Commas(RTrim(RTrim(Format("{:.6f}", value), "0"), "."))
}

ToggleLive() {
    cfg.LiveView := cfg.LiveView ? 0 : 1
    IniWrite cfg.LiveView, iniPath, "Settings", "LiveView"
    BuildLive()
}

; ============================================================
;  Earnings box: C$, levels, and how fast levels are going up
; ============================================================
; id and label of each line you can show
EarnList() => [["Money", "C$ you have"], ["Gained", "C$ gained"],
    ["Level", "Level"], ["LevelHour", "Levels per hour"], ["Next", "Time to next level"],
    ["Xp", "XP gained"], ["XpHour", "XP per hour"]]

BuildEarn() {
    wasCritical := A_IsCritical
    Critical
    if earn.win {
        earn.win.Destroy()
        earn.win := 0
    }
    earn.rows := []
    if cfg.EarnPanel {
        theme := CurrentTheme()
        window := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x08000000")
        window.BackColor := theme.bg
        window.SetFont(FontSize(10) " bold c" theme.good, "Segoe UI")
        window.AddText("x10 y6 w" Sized(230), "Earnings")
        window.SetFont(FontSize(9) " norm c" theme.text, "Segoe UI")
        y := 8 + Sized(20)
        for item in EarnList() {
            key := "Earn" item[1]
            if !cfg.%key%
                continue
            earn.rows.Push({id: item[1], control: window.AddText("x10 y" y " w" Sized(230) " h" Sized(18), "")})
            y += Sized(18)
        }
        window.SetFont(FontSize(8) " norm c" theme.muted, "Segoe UI")
        window.AddText("x10 y" (y + 2) " w" Sized(230) " h" Sized(17), "C$ goes up when you sell fish.")
        earn.win := window
        earn.width := Sized(230) + 20
        earn.height := y + Sized(17) + 8
        ShowEarn()
        SetClickThrough()
        UpdateEarn()
    }
    Critical wasCritical
}

EarnWanted() => cfg.EarnPanel && !testWin
    && (!cfg.HideAway || WinActive(Game) || WinActive("ahk_pid " myPid)) ? true : false

ShowEarn() {
    if !earn.win
        return
    if !EarnWanted() {
        earn.win.Hide()
        return
    }
    left := 0
    top := 0
    wide := A_ScreenWidth
    tall := A_ScreenHeight
    if WinExist(Game) {
        WinGetClientPos &cx, &cy, &cw, &ch, Game
        if (cw > 400 && ch > 300) {
            left := cx
            top := cy
            wide := cw
            tall := ch
        }
    }
    ; usual spot: against the right side, a third of the way down
    x := left + wide - Round(earn.width * A_ScreenDPI / 96) - 10
    y := top + Round(tall * 360 / 1079)
    if (IsNumber(cfg.EarnX) && IsNumber(cfg.EarnY)) {
        minX := SysGet(76)
        minY := SysGet(77)
        if (cfg.EarnX > minX - 200 && cfg.EarnX < minX + SysGet(78) - 60
            && cfg.EarnY > minY - 20 && cfg.EarnY < minY + SysGet(79) - 30) {
            x := cfg.EarnX
            y := cfg.EarnY
        }
    }
    earn.win.Show("NoActivate x" x " y" y " w" earn.width " h" earn.height)
    WinSetTransparent Round(255 * Max(30, Min(100, cfg.PanelOpacity)) / 100), earn.win
    ; kept out of screen captures, so the macro and its screenshots can't see it
    DllCall("SetWindowDisplayAffinity", "Ptr", earn.win.Hwnd, "UInt", 0x11)
}

UpdateEarn() {
    if (!earn.win || BeingDragged())
        return
    wasCritical := A_IsCritical
    Critical
    if (EarnWanted() != (DllCall("IsWindowVisible", "Ptr", earn.win.Hwnd) ? true : false))
        ShowEarn()
    if EarnWanted() {
        for row in earn.rows
            SetText(row.control, EarnText(row.id))
    }
    Critical wasCritical
}

EarnText(id) {
    switch id {
        case "Money": return "C$:  " (stats.money < 0 ? "-" : Commas(stats.money))
        case "Gained": return "Gained:  " (stats.money < 0 ? "-" : Signed(stats.money - stats.moneyStart))
        case "Level":
            if (stats.level < 0)
                return "Level:  -"
            part := LevelPercent()
            return "Level:  " stats.level "  (+" (stats.level - stats.levelStart) ")" (part = "" ? "" : ",  " part)
        case "LevelHour": return "Levels per hour:  " LevelRate()
        case "Xp": return "XP gained:  " (stats.xpCatches ? "+" Commas(Round(stats.xp)) : "-")
        case "XpHour":
            speed := XpPerHour()
            return "XP per hour:  " (speed = "" ? "-" : Commas(speed))
    }
    next := stats.level < 0 ? "-" : NextLevelText()
    return "Next level:  " (InStr(next, "needs") ? "needs 2 level-ups" : next)
}

ToggleEarn() {
    cfg.EarnPanel := cfg.EarnPanel ? 0 : 1
    IniWrite cfg.EarnPanel, iniPath, "Settings", "EarnPanel"
    BuildEarn()
}

; Per hour between the first reading and the latest one, or "" in the first 2 minutes
Hourly(gain, fromMs, toMs) => (toMs - fromMs >= 120000) ? gain * 3600000 / (toMs - fromMs) : ""

Signed(value) => (value < 0 ? "-" : "+") Commas(Abs(value))

; Levels per hour worked out from the XP bar, which moves with every catch. "" until
; it has moved enough over long enough to say.
LevelsFromBar() {
    if (stats.barFirst < 0 || stats.barPos - stats.barFirst < 0.02 || stats.barMs - stats.barFirstMs < 180000)
        return ""
    return (stats.barPos - stats.barFirst) * 3600000 / (stats.barMs - stats.barFirstMs)
}

LevelRate() {
    if (stats.level < 0)
        return "-"
    speed := LevelsFromBar()
    if (speed != "")
        return Format("{:.2f}", speed)
    speed := Hourly(stats.level - stats.levelStart, stats.levelFromMs, stats.levelAt)
    return speed = "" ? "after 2 min" : Format("{:.1f}", speed)
}

LevelPercent() => (stats.barFrac >= 0 && stats.barLevel = stats.level) ? Floor(stats.barFrac * 100) "%" : ""

; XP for the session. The figures per hour use the average catch, so a catch
; whose figure couldn't be read doesn't lower them.
XpPerCatch() => stats.xpCatches ? Round(stats.xp / stats.xpCatches) : 0

XpPerHour() {
    ms := SessionMs()
    if (!stats.xpCatches || ms < 120000)
        return ""
    return Round(stats.xp / stats.xpCatches * stats.caught * 3600000 / ms)
}

; C$ and level readings are needed by the summary, the earnings box and Discord updates
WalletOn() => cfg.Wallet || cfg.EarnPanel || (cfg.DiscordOn && cfg.DiscordEvery > 0)

; ============================================================
;  Bait: how long it will last, stopping for it, and progress updates
; ============================================================
; How long the bait should last at the rate it has been going down, or "" if too soon to say
BaitLasts() {
    if (stats.bait < 0 || stats.baitFrom < 0)
        return ""
    used := stats.baitFrom - stats.bait
    span := stats.baitAt - stats.baitFromMs
    if (used < 3 || span < 120000)
        return ""
    return "about " Duration(stats.bait * span / used)
}

Duration(ms) {
    minutes := Round(ms / 60000)
    if (minutes < 60)
        return minutes " min"
    return minutes // 60 " h " Mod(minutes, 60) " min"
}

; The bait line goes unreadable after the very last one has been used
BaitRanOut() => stats.bait >= 0 && stats.bait <= 3 && stats.baitMisses >= 3

BaitStopDue() => cfg.BaitStop && stats.bait >= 0 && (stats.bait <= cfg.BaitStopAt || BaitRanOut())

StopForBait() {
    global warning
    message := BaitRanOut() || stats.bait = 0 ? "Bait has run out." : "Bait is down to " stats.bait "."
    warning := "Stopped: " message
    Say("Fishing stopped. " (stats.bait = 0 || BaitRanOut() ? "Bait has run out" : "Bait is low"))
    Notify("DiscordBait", "Fishing stopped: " message)
    EndSession("Bait limit reached")
}

; What a regular Discord update says. Caught, lost and time are added to every message.
ProgressText() {
    text := "Progress update.`nCatch rate " Rate() ", " PerHour() " per hour"
    if (stats.bait >= 0) {
        lasts := BaitLasts()
        text .= "`nBait left " Commas(stats.bait) (lasts = "" ? "" : " (" lasts ")")
    }
    if (stats.money >= 0) {
        text .= "`nC$ " Commas(stats.money) " (" Signed(stats.money - stats.moneyStart) ")"
    }
    if (stats.level >= 0)
        text .= "`nLevel " stats.level " (+" (stats.level - stats.levelStart) ")"
            . (stats.level >= 0 && LevelsFromBar() != "" ? ", next " NextLevelText() : "")
    if stats.xpCatches {
        speed := XpPerHour()
        text .= "`nXP +" Commas(Round(stats.xp)) (speed = "" ? "" : " (about " Commas(speed) " per hour)")
    }
    if stats.heaviest
        text .= "`nHeaviest " stats.heaviest " kg " stats.heaviestName
    return text
}

; ============================================================
;  Weather: the small icons above your level, bottom right.
;  From the right they are season, day or night, weather, then any extra event.
; ============================================================
; id, name and luck multiplier (1 = no luck bonus)
; Every weather and sky event: id, name, luck, the menu column, and what it does where
; that isn't simply its luck. Hunts, pools, visitors and admin events are not weather.
WeatherList() => [
    ["FrostMoon", "Frost Moon", 9, "luck"],
    ["TropicalSun", "Tropical Sun", 9, "luck"],
    ["JackOMoon", "Jack-o-Moon", 9, "luck"],
    ["Rainbow", "Rainbow", 8, "luck"],
    ["Reckoning", "Sovereign Reckoning", 8, "luck"],
    ["Aurora", "Aurora Borealis", 7, "luck"],
    ["RagingSquall", "Raging Squall", 4, "luck"],
    ["SovStorm", "Sovereign Storm", 4, "luck"],
    ["TropicalSquall", "Tropical Squall", 2, "luck"],
    ["SovSurge", "Sovereign Surge", 2, "luck"],
    ["DustStorm", "Dust Storm", 2, "luck", "2x luck, Drylands"],
    ["Celestial", "Celestial Congregation", 1, "luck", "+25% luck"],
    ["Luminous", "Night of the Luminous", 1, "other", "+10% Sparkling chance"],
    ["ShinySurge", "Shiny Surge", 1, "other", "+3% Shiny chance"],
    ["MutationSurge", "Mutation Surge", 1, "other", "+15% mutation chance"],
    ["Fireflies", "Night of the Fireflies", 1, "other", "2x night fish"],
    ["Mirage", "Moonlit Mirage", 1, "other", "weight and value bonus"],
    ["Starfall", "Starfall", 1, "other", "+10% progress speed"],
    ["Eclipse", "Eclipse", 1, "other", "Solarblaze chance"],
    ["Stormy", "Stormy", 1, "other", "+20% lure speed"],
    ["Blizzard", "Blizzard", 1, "other", "Blighted chance"],
    ["BlueMoon", "Blue Moon", 1, "other", "Snowcap fishing spot"],
    ["CursedStorm", "Cursed Storm", 1, "other", "2x XP in its pool"],
    ["Abyssal", "Abyssal Alignment", 1, "other", "+25% weight"],
    ["Evershifting", "Evershifting Eclipse", 1, "other", "+25% XP"],
    ["LunarEclipse", "Lunar Eclipse", 1, "other", "4 mutation chances"],
    ["Meteoric", "Meteoric Outburst", 1, "other", "better meteors"],
    ["Torrential", "Torrential Rain", 1, "other", "floods the Claypans"],
    ["Tornado", "Tornado", 1, "other", "+20% lure speed"],
    ["Rain", "Rain", 1, "plain"],
    ["Foggy", "Foggy", 1, "plain"],
    ["Windy", "Windy", 1, "plain"],
    ["Clear", "Clear", 1, "plain"]]

WeatherName(id) {
    for item in WeatherList() {
        if (item[1] = id)
            return item[2]
    }
    return id
}

; what a weather does: its own wording if it has one, otherwise its luck
EffectText(item) => item.Length >= 5 ? item[5] : item[3] > 1 ? item[3] "x luck" : "no luck bonus"

; An icon is a 38 x 36 picture in black and white, written as 342 hex digits
IconShape(group, id, hex) {
    points := []
    Loop Parse hex {
        value := Integer("0x" A_LoopField)
        first := (A_Index - 1) * 4
        Loop 4 {
            if (value & (16 >> A_Index))
                points.Push(first + A_Index - 1)
        }
    }
    return {group: group, id: id, points: points}
}

; The icons that come with the macro, plus the ones you have named
KnownIcons() {
    global wxShapes
    if wxShapes
        return wxShapes
    built := []
    data := [
        ["weather", "Rain",
            "000000000000000000000000000000000000000000000000000000000000000000070E0C1C001C3C3870007870E1E000E1E1C38003C3870F00070E0E1C001E1C383800387070E000F0E1C3C001C3C3870007870E1E000E1C1C38003C3870F00070E0E1C001C1C387800387070E000E0E1C1C001C387870007070E1E000E1C183800383060E0000000000000000000000000000000000000000000000000000000000000000000000000000"],
        ["weather", "Windy",
            "00000000000000000000000000000000003800000003F80000001FF000000071C000000383800000000E000000003800000001C001FFFFFF000FFFFFF8003FFFFF800000000000000000000007FFFFFF003FFFFFFE007FFFFFFC000000003800000000603FFFE00180FFFFC00601FFFF803800000601E000001C0700001C601000007B80000000FE00000001E0000000000000000000000000000000000000000000000000000000000000"],
        ["weather", "Foggy",
            "00000000000000000000000FF00000007FE000000381C000001C03800000E00700001F000C0000FC0038000700006000380001F001C00007E006000003C018000003806000000E0180000018060000006018000001807000000600E000003801C00001C003FFFFFF0007FFFFF00007FFFF000000000000000000000003FFFC40001FFFF380001FFF800000000000000000000000063FFE000018FFF8000000000000000000000000000000"],
        ["weather", "Clear",
            "000000000000000000000000000001000000000E000000003C03F80000781FFC0000F07FF80001E000F00003C001E00007800380000F000700003E001C0001FC0030001FF000C000FCF003800F01C00F003803803F01E007007E07000E003C1C001C007070003800E1C0007003870000E00E1C0001C03838000380E0F000070301F8007E0003FFFFFC0003FFFFF8000000007000000000E000000001C00000000000000000000000000000"],
        ["clock", "sun",
            "0000180000000060000000018000000006000000000000000700000E001E00007800300000C000007E00000003FC0000003FFC000001E07800000700E000003801C00001C003800007000E001E1C003878787000E1E1E1C003878007000E00001C003800003801C00000700E000001F0F8000003FFC0000003FC00000007E00000300000C001E00007800700000E0000000000000006000000001800000000600000000180000000000000"],
        ["clock", "moon",
            "000000000000000000000001FF0000003FFF000001F0F800001F01C00000F00E000007807000001C01C00000E00E000007003000001C00C000006007000003801800000C006000003001800000C006000003001800000C006000003001800000E0060000038018000006006000001C00C000007003000000E00E000003C01C000007807000000F00E000001F01C000001F0F8000003FFF0000001FF0000000000000000000000000000000"],
        ["clock", "spring",
            "00000000000000000000000000000000000000000000000000007000000001C000000007000000001C000000000000000E00001800380000E000600003000001FC0000001FFC000001FFFC00000F007800003800E00001C001C0000F0007800038000E0000FFFFF80003FFFFE0001FFFFFC00000000000000000000000000000000000000007FFFFFFF01FFFFFFFC000000000000000000000000000000000000000000000000000000000"],
        ["clock", "autumn",
            "000000000000000000000000000000000000000000000000000000000000003FF000001FFFE00003FFFF80001FC00E0001F80038000F0000E0007800038003C0000E000E00003800700000E001C00003800600000E003800003800E00800E003804003000E02000C00381800700060C001C001C700070007180038000EE001C0003F800700007C00380000F003C00001F03E000003FFF0000003FF00000000000000000000000000000000"],
        ["extra", "Luminous",
            "0000000000000000000000000000000004000000001000000000E000000003800000001F000000007C00000001F00000000EE00000003180000003C780001FFE0FFF003FF83FF8007C0007C000F0001E0001E000F00003C007800007803C00000E00E000003803800000C0060000030E1800000CFC6000003FFF800001FC7F000007C07C00001E00F00000E000E00002000080000000000000000000000000000000000000000000000000"],
        ["extra", "ignore",
            "00000000000000000000000000000000000000000000004000000007000000003C00030003E0003E001E0001FC00F0001F780F8000F0F078000781E3C0001803FC00004007E00000000F00000000100000000000000000000000003800000001F00000000FE00000007BC000000183800FF0000D007FC0000E07000000003C00000079E0000000FF00000001F0000000018000000000000000000000000000000000000000000000000000"]
    ]
    for item in data
        built.Push(IconShape(item[1], item[2], item[3]))
    for entry in IconList("Learned")
        built.Push(IconShape("learned", entry[1], entry[2]))
    wxShapes := built
    return built
}

; "Learned" holds id and shape pairs, "New" holds picture name and shape pairs
IconList(key) {
    list := []
    for entry in StrSplit(IniRead(iniPath, "WeatherIcons", key, ""), ",") {
        pair := StrSplit(entry, "|")
        if (pair.Length = 2 && StrLen(pair[2]) = 342)
            list.Push(pair)
    }
    return list
}

SaveIconList(key, list) {
    text := ""
    for pair in list
        text .= (A_Index = 1 ? "" : ",") pair[1] "|" pair[2]
    IniWrite text, iniPath, "WeatherIcons", key
}

; Takes the picture of the icon row. Returns its white (or vivid) pixels and running totals.
GrabIcons() {
    if !GameRect(&cx, &cy, &w, &h)
        return 0
    left := cx + Round(w * 1545 / 1919)
    top := cy + Round(h * 945 / 1079)
    wide := Round(w * 362 / 1919)
    tall := Round(h * 40 / 1079)
    if !Grab(wxImg, left, top, 362, 40)
        return 0
    if (wide != 362 || tall != 40) {
        DllCall("SetStretchBltMode", "Ptr", wxImg.dc, "Int", 4)
        DllCall("StretchBlt", "Ptr", wxImg.dc, "Int", 0, "Int", 0, "Int", 362, "Int", 40
            , "Ptr", screenDC, "Int", left, "Int", top, "Int", wide, "Int", tall, "UInt", 0x00CC0020)
        DllCall("GdiFlush")
    }
    ink := Buffer(362 * 40, 0)
    sums := Buffer(363 * 41 * 4, 0)        ; sums(x, y) = ink pixels above and left of x, y
    Loop 40 {
        y := A_Index - 1
        row := 0
        Loop 362 {
            x := A_Index - 1
            c := NumGet(wxImg.bits, (y * 362 + x) * 4, "UInt")
            r := c >> 16 & 255, g := c >> 8 & 255, b := c & 255
            high := Max(r, g, b)
            low := Min(r, g, b)
            on := (low >= 170 || (high >= 200 && high - low >= 90)
                || (g >= 175 && g - r >= 50 && g - b >= 25 && b - r >= 8)) ? 1 : 0        ; pale green, as by day
            row += on
            NumPut("UChar", on, ink, y * 362 + x)
            NumPut("Int", NumGet(sums, (y * 363 + x + 1) * 4, "Int") + row, sums, ((y + 1) * 363 + x + 1) * 4)
        }
    }
    return {ink: ink, sums: sums}
}

InkCount(view, x, y, w, h) => (NumGet(view.sums, ((y + h) * 363 + x + w) * 4, "Int")
    - NumGet(view.sums, (y * 363 + x + w) * 4, "Int") - NumGet(view.sums, ((y + h) * 363 + x) * 4, "Int")
    + NumGet(view.sums, (y * 363 + x) * 4, "Int"))

; How alike the icon at this place and a known shape are: 0 to 1
Likeness(view, middle, shape) {
    best := 0
    Loop 5 {
        top := A_Index - 1              ; allow for being up to 2 pixels out
        Loop 5 {
            left := middle - 21 + A_Index - 1
            inside := InkCount(view, left, top, 38, 36)
            if (inside < 30)
                continue
            shared := 0
            for point in shape.points
                shared += NumGet(view.ink, (top + point // 38) * 362 + left + Mod(point, 38), "UChar")
            best := Max(best, shared / (inside + shape.points.Length - shared))
        }
    }
    return best
}

BestIcon(view, middle, groups) {
    best := {id: "", score: 0}
    for shape in KnownIcons() {
        if !InStr(groups, shape.group)
            continue
        score := Likeness(view, middle, shape)
        if (score > best.score)
            best := {id: shape.id, score: score}
    }
    return best
}

IconHex(view, middle) {
    hex := ""
    left := middle - 19
    Loop 342 {
        first := (A_Index - 1) * 4
        value := 0
        Loop 4 {
            point := first + A_Index - 1
            value := value * 2 + NumGet(view.ink, (2 + point // 38) * 362 + left + Mod(point, 38), "UChar")
        }
        hex .= Format("{:X}", value)
    }
    return hex
}

; Is the icon at this place drawn in green?
GreenAt(middle) {
    count := 0
    Loop 36 {
        y := A_Index + 1
        Loop 38 {
            c := NumGet(wxImg.bits, (y * 362 + middle - 20 + A_Index) * 4, "UInt")
            r := c >> 16 & 255, g := c >> 8 & 255, b := c & 255
            if (g >= 150 && g - r >= 40 && b > r)
                count += 1
        }
    }
    return count >= 60
}

; Pixels of full-strength icon colour in one place of the last picture taken
BrightPixels(middle) {
    count := 0
    Loop 36 {
        y := A_Index + 1
        Loop 38 {
            c := NumGet(wxImg.bits, (y * 362 + middle - 20 + A_Index) * 4, "UInt")
            r := c >> 16 & 255, g := c >> 8 & 255, b := c & 255
            high := Max(r, g, b)
            low := Min(r, g, b)
            if (low >= 215 || (high >= 220 && high - low >= 90) || (g >= 200 && g - r >= 50 && g - b >= 25 && b - r >= 8))
                count += 1
        }
    }
    return count
}

; How alike two saved icons are: 0 to 1
SameIcon(first, second) {
    a := IconShape("", "", first)
    b := IconShape("", "", second)
    marks := Map()
    for point in a.points
        marks[point] := true
    shared := 0
    for point in b.points
        shared += marks.Has(point)
    all := a.points.Length + b.points.Length - shared
    return all ? shared / all : 0
}

; What each icon place shows: an id, "?" for an icon it doesn't know, or "" for nothing.
; Returns 0 if the icon row can't be seen at all.
LookAtWeather() {
    view := GrabIcons()
    if !view
        return 0
    ; the day/night or season icon shows the row is there and clearly visible
    clear := BestIcon(view, 301, "clock").score >= 0.7 || BestIcon(view, 341, "clock").score >= 0.7
    results := []
    ; places: weather, then six spots to its left where events appear
    for middle in [261, 221, 181, 141, 101, 61, 21] {
        found := BestIcon(view, middle, middle = 261 ? "weather learned" : "extra learned")
        result := {id: "", hex: "", middle: middle}
        if (found.score >= 0.62) {
            ; Night of the Luminous is the green star. A yellow one is something else.
            result.id := (found.id = "Luminous" && !GreenAt(middle)) ? "ignore" : found.id
        } else if (clear && found.score < 0.55) {
            size := InkCount(view, middle - 19, 2, 38, 36)
            edge := size - InkCount(view, middle - 18, 3, 36, 34)
            ; and it has to be drawn as brightly as the game draws its icons
            if (size >= 60 && size <= 600 && edge <= 6 && BrightPixels(middle) >= 40) {
                result.id := "?"
                result.hex := IconHex(view, middle)
            }
        }
        results.Push(result)
    }
    return {clear: clear, places: results}
}

; Called on every cast. A weather has to be seen twice in a row, a new icon three times.
; Events slide along the row when others start or end, so each is followed by what it
; is rather than where it is.
ReadWeather() {
    if !WinActive(Game)
        return
    sight := LookAtWeather()
    if !sight
        return
    found := Map()
    unknown := []
    for index, result in sight.places {
        if (result.id = "?")
            unknown.Push(result)
        else if (result.id != "")
            found[result.id] := index = 1       ; true for the weather itself
    }
    for id, main in found {
        stats.wxHits[id] := (stats.wxHits.Has(id) ? stats.wxHits[id] : 0) + 1
        stats.wxMisses[id] := 0
        if (stats.wxHits[id] < 2 || stats.wxOn.Has(id))
            continue
        if main {                                ; one weather at a time
            others := []
            for old, wasMain in stats.wxOn {
                if wasMain
                    others.Push(old)
            }
            for old in others
                stats.wxOn.Delete(old)
        }
        stats.wxOn[id] := main
        WeatherStarted(id)
    }
    ; something not found: forget it after three clear looks without it
    gone := []
    for id in stats.wxHits {
        if (found.Has(id) || !sight.clear)
            continue
        stats.wxMisses[id] := (stats.wxMisses.Has(id) ? stats.wxMisses[id] : 0) + 1
        if !stats.wxOn.Has(id)
            gone.Push(id)                        ; never confirmed, so start counting again
        else if (stats.wxMisses[id] >= 3)
            gone.Push(id)
    }
    for id in gone {
        stats.wxHits.Delete(id)
        if stats.wxOn.Has(id)
            stats.wxOn.Delete(id)
    }
    waiting := []
    for result in unknown {
        hits := 1
        for old in stats.wxUnknown {
            if (SameIcon(result.hex, old.hex) >= 0.85)
                hits := old.hits + 1
        }
        waiting.Push({hex: result.hex, hits: hits})
        if (hits = 3)
            NewIcon(result.hex, result.middle)
    }
    if (sight.clear || unknown.Length)
        stats.wxUnknown := waiting
}

WeatherStarted(id) {
    global warning
    if (id = "ignore" || (stats.wxSent.Has(id) && A_TickCount - stats.wxSent[id] < 600000))
        return
    stats.wxSent[id] := A_TickCount
    key := "Wx" id
    if !(cfg.HasOwnProp(key) && cfg.%key%)
        return
    for item in WeatherList() {
        if (item[1] = id) {
            warning := item[2] " has started (" EffectText(item) ")."
            Say(item[2] " has started")
            Notify(key, "Weather alert: " item[2] " (" EffectText(item) ") has started.")
        }
    }
}

; Remembers an icon nobody has named yet, with a picture of it
NewIcon(hex, middle) {
    global warning
    waiting := IconList("New")
    for pair in waiting {
        if (SameIcon(pair[2], hex) >= 0.8)
            return
    }
    if (waiting.Length >= 5)
        return
    name := "icon-" FormatTime(, "yyyyMMdd-HHmmss") "-" middle ".png"
    try {
        DirCreate weatherFolder
        picture := {w: 0, h: 0, dc: 0, bmp: 0, bits: 0}
        if (GameRect(&cx, &cy, &w, &h) && Grab(picture, cx + Round(w * (1545 + middle - 19) / 1919)
            , cy + Round(h * 947 / 1079), Round(w * 38 / 1919), Round(h * 36 / 1079))) {
            DllCall("DeleteDC", "Ptr", picture.dc)
            SavePng(picture.bmp, weatherFolder "\" name)
            DllCall("DeleteObject", "Ptr", picture.bmp)
        }
    }
    waiting.Push([name, hex])
    SaveIconList("New", waiting)
    if cfg.WxNew {
        warning := "New weather icon. Name it under Settings, Discord, Weather alerts."
        Notify("WxNew", "A weather icon the macro doesn't know yet has appeared. "
            . "Name it under Settings, Discord, Weather alerts.")
    }
}

; For the live view
WeatherLine() {
    text := ""
    ; the weather first, then any events
    for wanted in [true, false] {
        for id, main in stats.wxOn {
            if (main = wanted && id != "ignore")
                text .= (text = "" ? "" : " + ") WeatherName(id)
        }
    }
    for item in stats.wxUnknown {
        if (item.hits >= 3) {
            text .= (text = "" ? "" : " + ") "new icon"
            break
        }
    }
    return text = "" ? "-" : text
}

; For the self-test: what is on screen at this moment
WeatherNow() {
    sight := LookAtWeather()
    if !sight
        return "can't see the icons"
    text := ""
    for result in sight.places {
        if (result.id != "" && result.id != "ignore")
            text .= (text = "" ? "" : " + ") (result.id = "?" ? "an icon it doesn't know" : WeatherName(result.id))
    }
    return text = "" ? "not recognised" : text
}

; ---------- The Weather alerts window ----------
OpenWeather() {
    global weatherWin
    CloseWeather()
    weatherWin := Gui("+AlwaysOnTop +ToolWindow +Owner" settingsWin.Hwnd, "Weather alerts")
    weatherWin.SetFont("s9", "Segoe UI")
    weatherWin.AddText("xm w690", "Tick the weathers you want a Discord message about. Discord alerts must also "
        . "be on. Weather is only checked while the macro is fishing.")
    known := Map()
    for shape in KnownIcons()
        known[shape.id] := true
    ticks := Map()
    ; three columns. The longest is added last, so what follows sits just under it.
    ; Each entry: column, heading, how far across, how wide.
    for column in [["luck", "Luck boosts", 0, 250], ["plain", "Everyday weather", 550, 140],
        ["other", "Other bonuses", 260, 280]] {
        weatherWin.SetFont("s9 bold")
        weatherWin.AddText((A_Index = 1 ? "xm y+12 Section" : "xs+" column[3] " ys") " w" column[4], column[2])
        weatherWin.SetFont("s9 norm")
        for item in WeatherList() {
            if (item[4] != column[1])
                continue
            key := "Wx" item[1]
            ; everyday weather needs no note, they give no bonus
            label := item[2] (column[1] = "plain" ? "" : " - " EffectText(item)) (known.Has(item[1]) ? "" : "  *")
            ticks[key] := weatherWin.AddCheckbox("xs+" column[3] " y+6 w" column[4]
                . " Checked" (cfg.%key% ? 1 : 0), label)
        }
    }
    weatherWin.AddText("xm y+14 w690 c606060", "* The macro hasn't learned this icon yet. The first time it appears "
        . "you'll be asked to name it here, and it is recognised from then on.")
    ticks["WxNew"] := weatherWin.AddCheckbox("xm y+10 Checked" (cfg.WxNew ? 1 : 0),
        "Tell me when an icon it doesn't know appears")
    waiting := IconList("New")
    if waiting.Length {
        weatherWin.AddText("xm y+12 w430", "New icon to name (" waiting.Length " waiting):")
        path := weatherFolder "\" waiting[1][1]
        if FileExist(path)
            weatherWin.AddPicture("xm y+6 w57 h54", path)
        else
            weatherWin.AddText("xm y+6 w57 h54", "(no picture)")
        ; listed in alphabetical order, which a Map keeps for us
        byName := Map()
        for item in WeatherList()
            byName[item[2]] := item[1]
        names := []
        for name in byName
            names.Push(name)
        names.Push("Not a weather - ignore it")
        picker := weatherWin.AddDropDownList("x+10 yp+14 w200", names)
        weatherWin.AddButton("x+8 yp-1 w120", "Save this name").OnEvent("Click", (*) => NameIcon(picker.Text, ticks))
    }
    save := weatherWin.AddButton("xm y+24 w80 Default", "Save")
    save.OnEvent("Click", (*) => SaveWeather(ticks))
    weatherWin.AddButton("x+8 yp w80", "Cancel").OnEvent("Click", (*) => CloseWeather())
    weatherWin.AddButton("x+8 yp w170", "Forget icons I named").OnEvent("Click", (*) => ForgetIcons(ticks))
    weatherWin.OnEvent("Close", (*) => CloseWeather())
    weatherWin.OnEvent("Escape", (*) => CloseWeather())
    weatherWin.Show()
}

CloseWeather() {
    global weatherWin
    if weatherWin {
        weatherWin.Destroy()
        weatherWin := 0
    }
}

KeepTicks(ticks) {
    for key, box in ticks {
        cfg.%key% := box.Value
        IniWrite box.Value, iniPath, "Settings", key
    }
}

SaveWeather(ticks) {
    KeepTicks(ticks)
    CloseWeather()
}

NameIcon(choice, ticks) {
    global wxShapes
    waiting := IconList("New")
    if (choice = "" || !waiting.Length)
        return
    KeepTicks(ticks)
    id := "ignore"
    for item in WeatherList() {
        if (item[2] = choice)
            id := item[1]
    }
    learned := IconList("Learned")
    learned.Push([id, waiting[1][2]])
    SaveIconList("Learned", learned)
    try FileDelete weatherFolder "\" waiting[1][1]
    waiting.RemoveAt(1)
    SaveIconList("New", waiting)
    wxShapes := 0
    OpenWeather()
}

ForgetIcons(ticks) {
    global wxShapes
    win := weatherWin
    win.Opt("+OwnDialogs")
    if (MsgBox("Forget every icon you have named? The ones that come with the macro stay.",
        "Weather icons", "YesNo Icon? Default2") != "Yes" || weatherWin != win)
        return
    KeepTicks(ticks)
    SaveIconList("Learned", [])
    wxShapes := 0
    OpenWeather()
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
    CloseRare()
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
    if stats.xpCatches {
        speed := XpPerHour()
        text .= "`nXP gained:  +" Commas(Round(stats.xp)) "  (read on " stats.xpCatches " of " stats.caught " catches)"
            . "`nXP per catch:  " Commas(XpPerCatch()) " average,  " XpShow(stats.xpBig) " best"
        if (speed != "")
            text .= "`nXP per hour:  about " Commas(speed)
    } else if (cfg.XpTrack && stats.caught >= 3) {
        text .= "`nXP:  the +xp figure couldn't be read"
    }
    if stats.reequips
        text .= "`nRod put back on:  " stats.reequips " times"
    if stats.bests
        text .= "`nNew highest weights:  " stats.bests
    if stats.strong
        text .= "`nLong fights (strong fish):  " stats.strong
    if stats.heaviest
        text .= "`nHeaviest fish:  " stats.heaviest " kg " stats.heaviestName
    if (stats.bait >= 0) {
        lasts := BaitLasts()
        text .= "`nBait left:  " Commas(stats.bait) (lasts = "" ? "" : "  (" lasts " at this rate)")
    }
    if WalletOn() {
        if (stats.level >= 0)
            text .= "`nLevel:  " stats.levelStart " -> " stats.level " (+" (stats.level - stats.levelStart) ")"
                . (LevelPercent() = "" ? "" : ",  " LevelPercent() " through")
                . "`nNext level:  " NextLevelText()
        if (stats.level >= 0 && LevelRate() != "after 2 min")
            text .= "`nLevels per hour:  " LevelRate()
        if (stats.money >= 0) {
            text .= "`nC$:  " Commas(stats.money) " (" Signed(stats.money - stats.moneyStart) ")"
        }
        if (stats.level < 0 && stats.money < 0 && stats.started != "")
            text .= "`nLevel and C$:  couldn't be read"
    }
    if (RareLimit() || stats.rare.Length)
        text .= "`nRare catches:  " stats.rare.Length (RareLimit() ? "  (1/" Commas(RareLimit()) " or rarer)" : "")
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
    view.names := [summaryWin.AddButton("xm w96", "This session"), summaryWin.AddButton("x+5 yp w96", "Records"),
        summaryWin.AddButton("x+5 yp w96", "Top 15"), summaryWin.AddButton("x+5 yp w96", "Exp efficiency")]
    summaryWin.SetFont("s12 bold c" theme.good)
    view.heading := summaryWin.AddText("xm w400", "")
    summaryWin.SetFont("s10 norm c" theme.text)
    view.titles := [heading, "Personal bests and all-time stats", "Heaviest catches", "Exp efficiency by rod"]
    view.texts := [stats.started = "" ? "Press " PrettyKey(cfg.KeyStart) " in Roblox to start one."
        : SummaryText(), RecordsText(), TopText(), ExpText()]
    ; the pages sit in the same place, and the buttons go below the tallest one
    first := summaryWin.AddText("xm y+8 w400", view.texts[1])
    first.GetPos(&left, &top, , &tallest)
    view.bodies := [first]
    Loop 3 {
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
    view.names[4].OnEvent("Click", (*) => ShowPage(view, 4))
    ShowPage(view, page)
    summaryWin.OnEvent("Close", (*) => DismissSummary())
    summaryWin.Show(options)
}

ShowPage(view, page) {
    view.page := page
    view.heading.Value := view.titles[page]
    view.copy.Text := "Copy"
    Loop 4 {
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
        . "Drag the status panel, live view or earnings box while stopped or paused to move them.`n"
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
    testReads := {bait: -1, wallet: "", quest: "", message: "", rod: "", matched: "", weather: "", xp: "",
        step: 0, done: 0, ms: 0}
    testWin := ThemedWindow("Self-test", "+AlwaysOnTop +ToolWindow +E0x08000000")
    testText := testWin.AddText("xm w380 h470", "Starting...")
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
    reads.step := Mod(reads.step, 7) + 1
    began := Millis()
    switch reads.step {
        case 1: reads.bait := BaitCount()
        case 2: reads.wallet := ReadArea("wallet")
        case 3: reads.quest := ReadArea("quest")
        case 4: reads.message := ReadArea("catch")
        case 6: reads.weather := WeatherNow()
        case 7: reads.xp := XpNow()
        case 5:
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
    if (reads.done < 7)
        return "SCREEN TEXT: reading..."
    level := ParseLevel(reads.wallet)
    money := ParseMoney(reads.wallet)
    wanted := ParseQuest(reads.quest)
    caught := ParseCatches(reads.message)
    return "SCREEN TEXT (last read took " Round(reads.ms) " ms)"
        . "`nBait left: " (reads.bait < 0 ? "not readable" : reads.bait)
        . "`nWeather: " reads.weather
        . "`nXP figure: " reads.xp
        . "`nLevel: " (level < 0 ? "not found" : level) "     C$: " (money < 0 ? "not found" : money)
        . "`nQuest fish: " (wanted = "" ? "none found" : wanted)
        . "`nHeld rod: " (reads.rod = "" ? "not found" : reads.rod)
        . "`nProfile it matches: " (reads.matched = "" ? "none" : reads.matched)
        . "`nCatch message: " (caught.Length ? caught[1].name ", " caught[1].kg " kg" : "none on screen")
        . "`n`nRaw level/C$: " ShortLine(reads.wallet)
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
    settingsWin.AddText("xm y+6 w700 c606060", "Settings marked * are saved per rod profile (switching saves "
        . "your changes). You can click a slider's number to type your own.")

    tabs := settingsWin.AddTab3("xm y+8 w700", ["Reeling", "Casting", "Stops", "Display", "Sounds", "Voice",
        "Extras", "Catches", "Rods", "Discord", "Keys", "Advanced", "Data", "Earnings"])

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
    AddCheckRow(controls, "BaitStop", "Stop when bait gets low", "")
    AddSliderRow(controls, false, "BaitStopAt", "Stop at this much bait", 0, 100,
        "Ends the session when this many or fewer are left. 0 = fish until it runs out.")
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
        "Shows them in the summary and live view.")
    AddCheckRow(controls, "XpTrack", "Track XP gained",
        "Reads the +xp figure and the XP bar at the top of the screen after each catch.")
    AddCheckRow(controls, "BaitWarn", "Warn when bait is low", "Checks the 'Current Bait' count on every cast.")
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
    AddCheckRow(controls, "RareOn", "Track rare catches", "")
    settingsWin.AddText("xs y+8", "Rare means  1/")
    controls["RareOdds"] := settingsWin.AddEdit("x+2 yp-3 w150 Number Limit18", cfg.RareOdds)
    settingsWin.AddText("x+6 yp+3", "or rarer")
    settingsWin.AddText("xs y+6 w450 c606060", "Warns you, sends Discord if 'Special catches' is ticked, and lists "
        . "them when the session ends. The list isn't saved to a file.")
    AddCheckRow(controls, "RareShot", "Screenshot each rare catch", "Saved in the fisch_catches folder.")
    settingsWin.AddButton("xs y+6 w220", "View this session's rare catches").OnEvent("Click", (*) => ShowRare(true))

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
    AddCheckRow(controls, "DiscordCatches", "Special catches", "New highest weight, rare catches, and your quest or target fish.")
    AddCheckRow(controls, "DiscordBait", "Low bait", "The low bait warning (Extras tab) and stopping for bait (Stops tab).")
    AddSliderRow(controls, false, "DiscordEvery", "Progress update (minutes)", 0, 120,
        "Sends your catches, bait and C$ this often while fishing. 0 turns it off.")
    settingsWin.AddButton("xs y+12 w170", "Weather alerts").OnEvent("Click", (*) => OpenWeather())
    settingsWin.AddText("x+8 yp+4 w270 c606060", "Choose which weathers send a message.")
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
    settingsWin.AddButton("x+8 yp w170", "Exp efficiency").OnEvent("Click", (*) => ShowRecords(4))
    AddCheckRow(controls, "SaveFailShots", "Save failure screenshots", "Keeps the newest 20 in the fisch_failures folder.")

    tabs.UseTab(14)
    controls["EarnPanel"] := settingsWin.AddCheckbox("Section Checked" (cfg.EarnPanel ? 1 : 0), "Show earnings box")
    settingsWin.AddText("xs y+3 w450 c606060", "A separate box for C$ and levels. Drag it while stopped or paused. "
        . "Its colours, solidness and text size follow the Display tab.")
    settingsWin.AddText("xs y+14 w450", "What the box shows")
    for item in EarnList() {
        key := "Earn" item[1]
        controls[key] := settingsWin.AddCheckbox("xs y+8 Checked" (cfg.%key% ? 1 : 0), item[2])
    }
    settingsWin.AddText("xs y+14 w450 c606060", "C$ and level are read about once a minute, XP after each catch. "
        . "Per hour figures need a few minutes. C$ only goes up when you sell fish.")

    tabs.UseTab()
    ; remember what each control started with, so Save only writes real changes
    before := Map()
    for name, control in controls
        before[name] := control.Value
    settingsWin.AddButton("xm y+12 w80 Default", "Save").OnEvent("Click", (*) => SavePressed(controls, before))
    settingsWin.AddButton("x+8 yp w80", "Cancel").OnEvent("Click", (*) => CloseSettings())
    settingsWin.AddButton("x+8 yp w130", "Save and self-test").OnEvent("Click", (*) => SaveAndTest(controls, before))
    settingsWin.AddButton("x+8 yp w130", "Reset to defaults").OnEvent("Click", (*) => ResetDefaults())
    settingsWin.OnEvent("Close", (*) => CloseSettings())
    settingsWin.OnEvent("Escape", (*) => CloseSettings())
    settingsWin.Show()
}

; A labelled slider, its number (which can be typed over) and a plain explanation underneath
AddSliderRow(controls, first, name, label, low, high, explain) {
    settingsWin.AddText(first ? "Section w170" : "xs y+12 w170", label)
    most := TypedLimit(name)
    start := Max(low, Min(most, Round(cfg.%name%)))
    slider := settingsWin.AddSlider("x+6 yp-2 w220 h24 AltSubmit Range" low "-" high, Min(high, start))
    box := settingsWin.AddEdit("x+6 yp+1 w62 h21 Number Limit7", start)
    row := NumberRow(slider, box, low, high, most, start)
    slider.OnEvent("Change", (*) => row.Slid())
    box.OnEvent("Change", (*) => row.Typed())
    box.OnEvent("Focus", (*) => PostMessage(0xB1, 0, -1, , "ahk_id " box.Hwnd))    ; select it all
    box.OnEvent("LoseFocus", (*) => row.Settle())
    if (explain != "")
        settingsWin.AddText("xs y+3 w450 c606060", explain)
    controls[name] := row
}

; The largest number that can be typed. A slider stops sooner than most of these.
; Where a larger number would mean nothing, or would stall the macro, it is limited.
TypedLimit(name) {
    static limits := Map("RodKey", 9, "Volume", 100, "PanelOpacity", 100, "TextSize", 160,
        "Tolerance", 255, "ZoomOutSteps", 100, "ReelEndMs", 5000, "ShakeGapMs", 5000,
        "CastHoldMs", 60000, "LongCastMs", 60000, "RecastDelayMs", 60000, "SinkWaitMs", 60000,
        "EnterGiveUpMs", 60000, "ShakeRepeatMs", 60000, "FirstShakeMs", 600000, "NoShakeMs", 600000)
    return limits.Has(name) ? limits[name] : 9999999
}

; Keeps a slider and its number box in step. The number is the real value: when it is
; beyond the slider's range, the slider just rests at that end.
class NumberRow {
    __New(slider, box, low, high, most, start) {
        this.slider := slider
        this.box := box
        this.low := low
        this.high := high
        this.most := most
        this.last := start
        this.spot := slider.Value
    }
    Value {
        get {
            boxText := Trim(this.box.Value)
            if !IsInteger(boxText)
                return this.last          ; an empty box keeps what was there
            return Max(this.low, Min(this.most, Integer(boxText)))
        }
    }
    Slid() {
        if (this.slider.Value = this.spot)
            return                        ; clicked but not moved, so keep a typed number
        this.spot := this.slider.Value
        this.last := this.spot
        this.box.Value := this.spot
    }
    Typed() {
        if IsInteger(Trim(this.box.Value))
            this.Place()
    }
    Place() {
        this.spot := Max(this.low, Min(this.high, this.Value))
        this.slider.Value := this.spot
    }
    ; finished typing: show the number as it will be saved
    Settle() {
        try {                             ; the window may be closing under it
            finalNumber := this.Value
            this.last := finalNumber
            if (this.box.Value != String(finalNumber))
                this.box.Value := finalNumber
            this.Place()
        }
    }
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
        value := control.Value
        if (name = "RareOdds" && !IsInteger(value))
            value := 0           ; an empty box turns tracking off
        cfg.%name% := value
        SaveKey(name, value)
        if (name = "ZoomOutSteps")
            cameraSet := false     ; apply the new zoom on the next start
        if (name = "Theme" || name = "CompactPanel" || name = "ShowStatus" || name = "HideAway"
            || name = "PanelOpacity" || name = "TextSize" || name = "LiveView" || SubStr(name, 1, 4) = "Earn"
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

; Enter also presses Save. While typing a number it should only finish the number.
SavePressed(controls, before) {
    focused := settingsWin.FocusedCtrl
    if focused {
        for name, control in controls {
            if (control is NumberRow && control.box.Hwnd = focused.Hwnd) {
                control.Settle()
                control.slider.Focus()
                return
            }
        }
    }
    SaveAndClose(controls, before)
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
    cfg.EarnX := ""
    cfg.EarnY := ""
    IniDelete iniPath, "Settings", "EarnX"
    IniDelete iniPath, "Settings", "EarnY"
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
    CloseWeather()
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
ReadArea(name, clean := false, area := 0, zoom := 2, source := 0) {
    if ((reader.busy && A_TickCount - reader.busy < 5000) || !ReaderReady() || !GameRect(&cx, &cy, &w, &h))
        return ""
    reader.busy := A_TickCount
    text := ""
    try {
        if !area
            area := TextArea(name)
        width := Round(w * area[3] / 1919)
        height := Round(h * area[4] / 1079)
        if Grab(textImg, cx + Round(w * area[1] / 1919), cy + Round(h * area[2] / 1079), width, height) {
            ; or read from a picture taken earlier: source is that picture and where in it to look
            if source {
                DllCall("BitBlt", "Ptr", textImg.dc, "Int", 0, "Int", 0, "Int", width, "Int", height
                    , "Ptr", source.img.dc, "Int", Round(w * source.x / 1919), "Int", Round(h * source.y / 1079)
                    , "UInt", 0x00CC0020)
                DllCall("GdiFlush")
            }
            if (clean = 3)
                MakeWhite(textImg)
            else if (clean = 2)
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

; Pale pixels become black, everything else white: for the cream "+xp" lettering
MakeWhite(img) {
    Loop img.w * img.h {
        offset := (A_Index - 1) * 4
        c := NumGet(img.bits, offset, "UInt")
        pale := Min(c >> 16 & 255, c >> 8 & 255, c & 255) >= 185
        NumPut("UInt", pale ? 0 : 0xFFFFFF, img.bits, offset)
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
        ; spaces are often lost, and on busy scenery so is the name
        if !RegExMatch(A_LoopField, "i)caught\s*(?:an?(?![a-z]))?\s*(.*?)\s*at\s*(\d[\d.,]*)\s*k", &part)
            continue
        name := RegExReplace(part[1], "^[^A-Za-z]+|[^A-Za-z)]+$")
        if (StrLen(LettersOnly(name)) < 3)
            name := ""
        weight := RegExReplace(part[2], ",(\d)$", ".$1")      ; a decimal point read as a comma
        weight := RTrim(StrReplace(weight, ","), ".")
        if IsNumber(weight) {
            found.Push({name: name, kg: Number(weight), record: record, point: InStr(weight, ".") > 0})
            record := false
        }
    }
    return found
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
CatchReadingOn() => RareLimit() > 0 || cfg.QuestAlert || (cfg.StopOnFish && Trim(cfg.StopFish) != "") || (cfg.Speak && cfg.HeavyKg > 0)
    || cfg.TopList || cfg.BestiaryAlert || cfg.BestiaryShot || (cfg.DiscordOn && cfg.DiscordCatches)

; Just after a catch, while the message is on screen. If nothing can be made out,
; it is looked at once more a moment later (retrying), and then noted down.
CatchPicture(picture) {
    if (!WinActive(Game) || !GameRect(&cx, &cy, &w, &h))
        return false
    area := TextArea("catch")
    return Grab(picture, cx + Round(w * area[1] / 1919), cy + Round(h * area[2] / 1079)
        , Round(w * area[3] / 1919), Round(h * area[4] / 1079))
}

SnapCatch(slot) {
    if (CatchReadingOn() && CatchPicture(catchShots[slot]))
        reader.catchHave[slot] := true
}

; The reel has just ended
CatchEarly() {
    if (!CatchReadingOn() || !CatchPicture(catchShots[4]))
        return
    spare := catchShots[4]
    ; the fish bit again before the second look at the last message could happen
    if (reader.catchOwed && !CatchFromPictures())
        CatchUnread("", "", "")
    reader.catchOwed := false
    catchShots[4] := catchShots[1]
    catchShots[1] := spare
    reader.catchHave := [false, false, false]
    reader.catchEarly := A_TickCount
}

; A fish has just been landed
StartCatch() {
    fresh := reader.catchEarly && A_TickCount - reader.catchEarly <= cfg.RecastDelayMs + 1500
    reader.catchEarly := 0
    reader.catchHave := [fresh ? true : false, false, false]
    SnapCatch(2)
}

; The message wasn't on screen when looked for, so read the pictures taken at the time
CatchFromPictures() {
    if (reader.failed != "" || reader.unread >= 5)   ; don't keep spending time on it
        return false
    limit := RareLimit()
    for slot in [3, 2, 1] {
        if !reader.catchHave[slot]
            continue
        source := {img: catchShots[slot], x: 0, y: 0}
        plain := ReadArea("catch", false, 0, 2, source)
        cleaned := ReadArea("catch", true, 0, 2, source)
        found := MergeCatches(ParseCatches(plain), ParseCatches(cleaned))
        if !found.Length
            continue
        if limit {
            chances := []
            AddOdds(chances, plain)
            AddOdds(chances, cleaned)
            for entry in chances {
                if (Voted(entry) >= limit)
                    HandleRare(entry, Voted(entry))
            }
        }
        reader.unread := 0
        for fish in found {
            fish.named := fish.name != ""
            if !fish.named
                fish.name := "Unnamed fish"
            NoteWeight(fish)
            HandleCatch(fish)
        }
        return true
    }
    return false
}

ReadCatches(retrying := false) {
    reader.catchPending := false
    reader.catchOwed := false
    reader.retryAt := 0
    if (!CatchReadingOn() || !WinActive(Game))
        return
    plain := ReadArea("catch")
    cleaned := ReadArea("catch", true)
    found := MergeCatches(ParseCatches(plain), ParseCatches(cleaned))
    ; the "(1/N)" figure on each message, as each reading saw it
    limit := RareLimit()
    chances := []
    if limit {
        AddOdds(chances, plain)
        AddOdds(chances, cleaned)
    }
    ; a third way of reading it, which copes better with bright scenery.
    ; Also used to check a figure that looks rare, or to find a missing one.
    soft := ""
    if (Unsettled(found) || (limit && (chances.Length < Max(1, found.Length) || AnyRare(chances, limit)))) {
        soft := ReadArea("catch", 2)
        AddThirdReading(found, ParseCatches(soft))
        if limit
            AddOdds(chances, soft)
    }
    for entry in chances {
        if (Voted(entry) >= limit)
            HandleRare(entry, Voted(entry))
    }
    if (limit && found.Length) {
        if chances.Length {
            reader.oddsRow := 0
        } else if (!retrying && reader.oddsRow < 3) {
            reader.retryAt := A_TickCount + 700      ; look once more for the figure
        } else {
            reader.oddsRow += 1
            stats.oddsUnread += 1
        }
    }
    for fish in found {
        fish.named := fish.name != ""
        if !fish.named
            fish.name := "Unnamed fish"
        NoteWeight(fish)
        HandleCatch(fish)
    }
    if found.Length {
        reader.unread := 0
        return
    }
    ; the Bestiary line was readable but the fish under it wasn't
    if ((HasRecordLine(plain) || HasRecordLine(cleaned)) && A_TickCount - stats.bestAt > 60000) {
        stats.orphanAt := A_TickCount
        NewBest("", 0)
    }
    if (reader.failed != "")
        return
    ; after three in a row, stop spending time on second looks until one is read again
    if (!retrying && reader.unread < 3) {
        reader.retryAt := A_TickCount + 700
        reader.catchOwed := true
    } else if !CatchFromPictures() {
        CatchUnread(plain, cleaned, soft)
    }
}

; Is anything missing or unconfirmed?
Unsettled(found) {
    for fish in found {
        if (!fish.sure || fish.name = "")
            return true
    }
    return !found.Length
}

; The third reading confirms weights and fills in missing names. It only adds
; fish of its own when the other two found none.
AddThirdReading(list, extra) {
    alone := !list.Length
    for fish in extra {
        if alone {
            list.Push({name: fish.name, other: "", kg: fish.kg, record: fish.record, point: fish.point,
                sure: false, doubt: false})
            continue
        }
        for known in list {
            if (known.kg = fish.kg) {
                known.sure := true
                known.doubt := false
                known.record := known.record || fish.record
                if (known.name = "")
                    known.name := fish.name
                break
            }
        }
    }
}

; Keeps what was actually read, so a reading problem can be looked into
CatchUnread(plain, cleaned, soft) {
    reader.unread += 1
    live.last := "couldn't read the message"
    path := A_ScriptDir "\fisch_read_log.txt"
    try {
        if (FileExist(path) && FileGetSize(path) > 60000)
            FileDelete path
        entry := FormatTime(, "yyyy-MM-dd HH:mm:ss") "  catch message not read"
        for text in [plain, cleaned, soft]
            entry .= "`r`n    " A_Index ": " StrReplace(StrReplace(text, "`r"), "`n", " / ")
        FileAppend entry "`r`n", path, "UTF-8"
    }
    if !stats.unreadShot {
        stats.unreadShot := true
        SaveShot("catch-unread")
        if cfg.SaveFailShots {      ; and what the message spot looked like at the time
            try {
                DirCreate shotFolder
                stamp := FormatTime(, "yyyyMMdd-HHmmss")
                Loop 3 {
                    if reader.catchHave[A_Index]
                        SaveBits(catchShots[A_Index], shotFolder "\" stamp "-catch-unread-" A_Index ".png")
                }
                TrimShots(shotFolder, 20)
            }
        }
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
    if (cfg.TopList && fish.named && Trusted(fish))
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

; ---------- Rare catches ----------
; The number you chose, as in "1/500 or rarer", or 0 when tracking is off
RareLimit() => (cfg.RareOn && IsInteger(cfg.RareOdds) && cfg.RareOdds > 0) ? Integer(cfg.RareOdds) : 0

; The N of "(1/N)" on one line, or 0. Only a complete bracketed figure counts.
ParseOdds(line) {
    if !RegExMatch(line, "[\(\[\{]\s*[1Il|]\s*/\s*(\d{1,3}(?:[,. ]\d{3})+|\d+(?:[.,]\d+)?)\s*([KkMmBb])?\s*[\)\]\}]", &part)
        return 0
    raw := part[1]
    if (part[2] != "") {            ; shortened, like 2.5M
        value := StrReplace(StrReplace(raw, " "), ",", ".")
        if !IsNumber(value)
            return 0
        return Round(value * (part[2] = "K" ? 1000 : part[2] = "M" ? 1000000 : 1000000000))
    }
    if !RegExMatch(raw, "^(?:\d+|\d{1,3}(?:[,. ]\d{3})+)$")
        return 0
    digits := RegExReplace(raw, "\D")
    return StrLen(digits) <= 18 ? Integer(digits) : 0
}

; Collects the fish and figure from each "caught" line, grouping what is the same fish
AddOdds(list, text) {
    Loop Parse text, "`n", "`r" {
        line := A_LoopField
        if !InStr(line, "aught")
            continue
        chance := ParseOdds(line)
        if !chance
            continue
        name := ""
        kg := ""
        if RegExMatch(line, "i)caught\s*(?:an?(?![a-z]))?\s*(.*?)\s*at\s*(\d[\d.,]*)\s*k", &part) {
            name := part[1]
            kg := RTrim(StrReplace(RegExReplace(part[2], ",(\d)$", ".$1"), ","), ".")
        } else if RegExMatch(line, "i)caught\s*(?:an?(?![a-z]))?\s*([^\(\[\{]*)", &part) {
            name := part[1]
        }
        name := RegExReplace(name, "^[^A-Za-z]+|[^A-Za-z)]+$")
        if (StrLen(LettersOnly(name)) < 3)
            name := ""
        found := 0
        for entry in list {
            sameName := name != "" && SubStr(LettersOnly(entry.name), -5) = SubStr(LettersOnly(name), -5)
            if ((kg != "" && entry.kg = kg) || (sameName && (kg = "" || entry.kg = "" || entry.votes.Has(chance)))
                || ((kg = "" || entry.kg = "") && entry.votes.Has(chance))) {
                found := entry
                break
            }
        }
        if !found {
            found := {name: "", kg: "", votes: Map()}
            list.Push(found)
        }
        found.votes[chance] := found.votes.Has(chance) ? found.votes[chance] + 1 : 1
        if (StrLen(name) > StrLen(found.name))
            found.name := name
        if (found.kg = "")
            found.kg := kg
    }
}

; The figure most readings agree on. A tie goes to the smaller one, so that
; one bad reading doesn't raise a false alarm.
Voted(entry) {
    best := 0
    most := 0
    for chance, count in entry.votes {       ; smallest first
        if (count > most) {
            most := count
            best := chance
        }
    }
    return best
}

AnyRare(list, limit) {
    for entry in list {
        for chance in entry.votes {
            if (chance >= limit)
                return true
        }
    }
    return false
}

HandleRare(entry, chance) {
    global warning
    if SeenRare(entry, chance)       ; the same message can still be on screen at the next look
        return
    name := entry.name != "" ? entry.name : "Unnamed fish"
    stats.rare.Push({time: FormatTime(, "HH:mm"), name: name, kg: entry.kg, chance: chance})
    label := name (entry.kg = "" ? "" : ", " entry.kg " kg") " (1/" Commas(chance) ")"
    warning := "Rare catch: " label
    PlayTune("warn")
    Say("Rare catch. " name ". 1 in " chance)
    if cfg.RareShot
        SaveCatchShot("rare-1-in-" chance)
    Notify("DiscordCatches", "Rare catch: " label)
}

; Was this one already counted in the last 45 seconds? Two looks at one message can
; differ: one may miss the weight, or misread the figure, so the weight is compared
; first and the figure and name only when a weight is missing.
SeenRare(entry, chance) {
    tail := SubStr(LettersOnly(entry.name), -5)
    for old in stats.rareSeen {
        if (A_TickCount - old.at >= 45000)
            continue
        if (old.kg != "" && entry.kg != "")
            same := old.kg = entry.kg
        else
            same := old.chance = chance && (old.tail = tail || old.tail = "" || tail = "")
        if same {
            old.at := A_TickCount
            if (old.kg = "")
                old.kg := entry.kg
            return true
        }
    }
    stats.rareSeen.Push({chance: chance, kg: entry.kg, tail: tail, at: A_TickCount})
    return false
}

; The list shown when a session ends, rarest first. Kept only until the next session.
ShowRare(fromMenu := false) {
    global rareWin
    if fromMenu
        SetPaused(true)
    CloseRare()
    theme := CurrentTheme()
    rareWin := ThemedWindow("Rare catches")
    rareWin.SetFont("s12 bold c" theme.good)
    rareWin.AddText("xm w450", "Rare catches this session: " stats.rare.Length)
    rareWin.SetFont("s10 norm c" theme.text)
    if stats.rare.Length {
        sorted := []
        for item in stats.rare {
            place := 1
            while (place <= sorted.Length && sorted[place].chance >= item.chance)
                place += 1
            sorted.InsertAt(place, item)
        }
        table := rareWin.AddListView("xm y+8 w450 r" Max(4, Min(15, sorted.Length))
            . " -Multi Background" theme.bg " c" theme.text, ["Time", "Fish", "Weight", "Chance"])
        for item in sorted
            table.Add(, item.time, item.name, item.kg = "" ? "-" : item.kg " kg", "1/" Commas(item.chance))
        table.ModifyCol(1, 55)
        table.ModifyCol(2, 210)
        table.ModifyCol(3, 80)
        table.ModifyCol(4, 80)
    } else {
        rareWin.AddText("xm y+8 w450", RareLimit() ? "None yet at 1/" Commas(RareLimit()) " or rarer."
            : "Tracking is off. Turn it on under Settings, Catches.")
    }
    if stats.oddsUnread
        rareWin.AddText("xm y+8 w450 c" theme.muted, "The figure couldn't be read on " stats.oddsUnread
            . " catch messages, so those aren't checked.")
    rareWin.AddButton("xm y+10 w100", "Close").OnEvent("Click", (*) => CloseRare())
    rareWin.OnEvent("Close", (*) => CloseRare())
    rareWin.OnEvent("Escape", (*) => CloseRare())
    ; beside the session summary, if that is open
    place := ""
    if summaryWin {
        try {
            WinGetPos &sx, &sy, &sw, , summaryWin
            wide := Round(480 * A_ScreenDPI / 96)
            place := " x" (sx + sw + wide < A_ScreenWidth ? sx + sw + 8 : Max(0, sx - wide - 8)) " y" sy
        }
    }
    rareWin.Show((fromMenu ? "" : "NoActivate") place)
}

CloseRare() {
    global rareWin
    if rareWin {
        rareWin.Destroy()
        rareWin := 0
    }
}

; ---------- XP: the "+405xp" figure and the bar beside it ----------
; Pictures are cheap to take, so several are taken after a fish is landed, in case
; the figure is slow to appear or quick to fade. They are read after the next cast.
XpPicture(picture) {
    if (!WinActive(Game) || !GameRect(&cx, &cy, &w, &h))
        return false
    ; the whole of the bar and room to its right for a figure in the tens of thousands or more
    return Grab(picture, cx + Round(w * 820 / 1919), cy + Round(h * 180 / 1079)
        , Round(w * 570 / 1919), Round(h * 40 / 1079))
}

SnapXp(slot) {
    if (cfg.XpTrack && XpPicture(xpShots[slot])) {
        reader.xpHave[slot] := true
        reader.xpValue[slot] := 0      ; not looked at yet
    }
}

; The reel has just ended
XpEarly() {
    if (!cfg.XpTrack || !XpPicture(xpShots[6]))
        return
    spare := xpShots[6]
    if reader.xpDue
        ReadXp(true, false)          ; settle the one before from its own pictures
    xpShots[6] := xpShots[1]
    xpShots[1] := spare
    reader.xpHave := [false, false, false, false, false]
    reader.xpEarly := A_TickCount
}

; A fish has just been landed
StartXp() {
    if reader.xpDue
        ReadXp(true, false)
    if !cfg.XpTrack
        return
    ; keep the picture from the end of the reel if it was taken just now
    fresh := reader.xpEarly && A_TickCount - reader.xpEarly <= cfg.RecastDelayMs + 1500
    reader.xpEarly := 0
    reader.xpHave := [fresh ? true : false, false, false, false, false]
    reader.xpValue := [0, 0, 0, 0, 0]
    SnapXp(2)
    reader.xpDue := true
    if stats.xpWantShot {            ; the figure keeps being missed, so keep the whole screen once
        stats.xpWantShot := false
        SaveShot("xp-unread-screen")
    }
}

; The macro's own reading of every picture. Two pictures that agree settle it; one
; reading on its own is taken if no other picture says something different.
XpVote(&from) {
    from := 0
    counts := Map()
    newest := Map()
    amounts := Map()
    for slot in [5, 4, 3, 2, 1] {
        if !reader.xpHave[slot]
            continue
        if !reader.xpValue[slot]
            reader.xpValue[slot] := XpShapes(xpShots[slot])
        value := reader.xpValue[slot]
        if (value <= 0)
            continue
        key := Format("{:.6f}", value)
        if !counts.Has(key) {
            counts[key] := 0
            newest[key] := slot
            amounts[key] := value
        }
        counts[key] += 1
        if (counts[key] >= 2) {
            from := newest[key]
            return amounts[key]
        }
    }
    if (counts.Count = 1) {
        for key in counts {
            from := newest[key]
            return amounts[key]
        }
    }
    return -1
}

; final: don't ask for another look if this one finds nothing
; useScreen: picture the screen as it is now as well
ReadXp(final := false, useScreen := true) {
    if !reader.xpDue
        return
    if useScreen
        SnapXp(5)
    value := XpVote(&slot)
    if (value > 0) {
        reader.xpDue := false
        reader.xpRetryAt := 0
        XpSeen(value)
        part := BarFraction(xpShots[slot])
        if (part >= 0)
            NoteBar(part)
        return
    }
    if !final {
        reader.xpRetryAt := A_TickCount + 600
        return
    }
    reader.xpDue := false
    XpMissed()
}

; After several in a row, the pictures are kept to show what it was looking at
XpMissed() {
    stats.xpMissRow += 1
    if (stats.xpMissRow < 4 || stats.xpShot || !cfg.SaveFailShots)
        return
    stats.xpShot := true
    stats.xpWantShot := true
    try {
        DirCreate shotFolder
        stamp := FormatTime(, "yyyyMMdd-HHmmss")
        Loop 5 {
            if reader.xpHave[A_Index]
                SaveBits(xpShots[A_Index], shotFolder "\" stamp "-xp-unread-" A_Index ".png")
        }
        TrimShots(shotFolder, 20)
    }
}

XpSeen(value) {
    stats.xpMissRow := 0
    stats.xp += value
    stats.xpCatches += 1
    stats.xpLast := value
    stats.xpBig := Max(stats.xpBig, value)
    if (stats.expRod != "")
        AddToRod([["XpRead", Round(value)], ["XpCatches", 1]])
}

; How far along the XP bar is, 0 to 1, or -1 if the bar isn't in this picture.
; In the picture the bar runs from x 15 to 265, on row 18.
BarFraction(picture) {
    sx := picture.w / 570
    sy := picture.h / 40
    if !BarFill(picture, Round(17 * sx), Round(18 * sy))
        return -1
    ; it is a thin strip: nothing the same colour just above or below
    if (BarFill(picture, Round(17 * sx), Round(11 * sy)) || BarFill(picture, Round(17 * sx), Round(25 * sy)))
        return -1
    last := 17
    while (last < 264 && BarFill(picture, Round((last + 1) * sx), Round(18 * sy)))
        last += 1
    ; the unfilled part is dark all the way to the end
    x := last + 9
    while (x <= 262) {
        c := NumGet(picture.bits, (Round(18 * sy) * picture.w + Round(x * sx)) * 4, "UInt")
        if (Max(c >> 16 & 255, c >> 8 & 255, c & 255) > 100)
            return -1
        x += 6
    }
    return Min(1, (last - 14) / 250)
}

BarFill(picture, x, y) {
    c := NumGet(picture.bits, (y * picture.w + x) * 4, "UInt")
    return (c >> 16 & 255) >= 140 && (c >> 8 & 255) >= 135 && (c & 255) >= 100
}

; Keeps level + how far through it, from which the speed of levelling is worked out
NoteBar(part) {
    if (stats.level < 0)
        return
    dropped := stats.barFrac >= 0 && part < stats.barFrac - 0.015
    if ((dropped || stats.barFirst < 0) && WinActive(Game)) {
        ReadWallet()                 ; make sure the level number is up to date
        ReadWallet()
    }
    ; the bar went back but the level hasn't been seen to rise: wait until it has
    if (dropped && stats.level <= stats.barLevel)
        return
    now := SessionMs()
    pos := stats.level + part
    if (stats.barFirst < 0 || pos < stats.barPos - 0.02 || pos > stats.barPos + 3) {
        stats.barFirst := pos        ; the first look, or a jump that fishing doesn't explain
        stats.barFirstMs := now
    }
    stats.barFrac := part
    stats.barLevel := stats.level
    stats.barPos := pos
    stats.barMs := now
}

; For the self-test: the figure is only on screen for a moment after a catch
XpNow() {
    static picture := {w: 0, h: 0, dc: 0, bmp: 0, bits: 0}
    if !XpPicture(picture)
        return "can't see the screen"
    value := XpShapes(picture)
    if (value < 0)
        return "none on screen (it shows just after a catch)"
    part := BarFraction(picture)
    return "+" XpShow(value) (part < 0 ? ", bar not seen" : ", bar " Floor(part * 100) "%")
}

; ---------- Exp efficiency ----------
; Before 3.18 a figure such as 253.125 could be saved as 253125, so the XP saved for
; each rod can't be trusted. Once only, it is set aside (not deleted) and starts again.
; Time, catches and levels are unaffected.
RetireOldXp() {
    try {
        if (IniRead(totalsPath, "XpFix", "Done", "") != "")
            return
        if FileExist(totalsPath) {
            for section in StrSplit(IniRead(totalsPath), "`n", "`r") {
                if (SubStr(section, 1, 3) != "Xp.")
                    continue
                for key in ["XpRead", "XpCatches"] {
                    old := IniRead(totalsPath, section, key, "")
                    if (old = "")
                        continue
                    IniWrite old, totalsPath, section, "Old" key
                    IniWrite 0, totalsPath, section, key
                }
            }
        }
        IniWrite 1, totalsPath, "XpFix", "Done"
    }
}

; For each rod: time fished, catches and levels, plus the XP read from the screen.
; Called at every level reading, so the figures are saved as you go.
ExpTick() {
    now := SessionMs()
    if (stats.expRod != "") {
        spent := now - stats.expMs
        gained := (stats.level >= 0 && stats.expLevel >= 0) ? stats.level - stats.expLevel : 0
        if (gained < 0 || gained > 5)      ; a bigger jump isn't from fishing
            gained := 0
        if (spent > 0 || stats.expFish)
            AddToRod([["Ms", Max(0, spent)], ["Fish", stats.expFish], ["Levels", gained]])
    }
    stats.expLevel := stats.level
    stats.expMs := now
    stats.expFish := 0
}

AddToRod(pairs) {
    section := "Xp." stats.expRod
    try {
        IniWrite stats.expName, totalsPath, section, "Name"
        for pair in pairs {
            old := IniRead(totalsPath, section, pair[1], "0")
            IniWrite (IsInteger(old) ? Integer(old) : 0) + pair[2], totalsPath, section, pair[1]
        }
        used := IniRead(totalsPath, section, "Profiles", "")
        if !InStr(", " used ",", ", " stats.expProfile ",")
            IniWrite (used = "" ? "" : used ", ") stats.expProfile, totalsPath, section, "Profiles"
    }
}

; Called after the rod's name has been read, at the start and after a pause
SetExpRod(name) {
    if (StrLen(LettersOnly(name)) < 3) {
        if (stats.expRod != "")
            return
        name := "Unknown rod"
    }
    key := ExpKey(name)
    if (key = stats.expRod && cfg.ActiveProfile = stats.expProfile)
        return
    if (stats.expRod != "") {        ; close off the old rod's share first
        ReadXp(true)
        ReadWallet()
        ReadWallet()
    }
    stats.expRod := key
    stats.expName := name
    stats.expProfile := cfg.ActiveProfile
    stats.expLevel := stats.level
    stats.expMs := SessionMs()
    stats.expFish := 0
}

; The name used to file a rod, allowing for a letter or two being misread
ExpKey(name) {
    key := LettersOnly(name)
    sections := ""
    try sections := IniRead(totalsPath)
    Loop Parse sections, "`n", "`r" {
        if (SubStr(A_LoopField, 1, 3) = "Xp." && SameRodKey(SubStr(A_LoopField, 4), key))
            return SubStr(A_LoopField, 4)
    }
    return key
}

SameRodKey(first, second) {
    if (first = second)
        return true
    long := StrLen(first) >= StrLen(second) ? first : second
    short := long = first ? second : first
    if (StrLen(short) < 10 || StrLen(long) - StrLen(short) > 1)
        return false
    if (StrLen(long) = StrLen(short)) {
        wrong := 0
        Loop StrLen(long) {
            if (SubStr(long, A_Index, 1) != SubStr(short, A_Index, 1))
                wrong += 1
        }
        return wrong <= 2
    }
    Loop StrLen(long) {
        if (SubStr(long, 1, A_Index - 1) SubStr(long, A_Index + 1) = short)
            return true
    }
    return false
}

ExpText() {
    rows := []
    sections := ""
    try sections := IniRead(totalsPath)
    Loop Parse sections, "`n", "`r" {
        if (SubStr(A_LoopField, 1, 3) != "Xp.")
            continue
        row := {name: IniRead(totalsPath, A_LoopField, "Name", SubStr(A_LoopField, 4)),
            profiles: IniRead(totalsPath, A_LoopField, "Profiles", "-")}
        for key in ["Ms", "Fish", "Levels", "XpRead", "XpCatches"] {
            raw := IniRead(totalsPath, A_LoopField, key, "0")
            row.%key% := IsInteger(raw) ? Integer(raw) : 0
        }
        row.each := row.XpCatches ? row.XpRead / row.XpCatches : 0
        ; the average catch times the number of catches, so missed readings don't count against a rod
        row.total := Round(row.each * Max(row.Fish, row.XpCatches))
        ; a rate needs at least 10 minutes and 5 readings with the rod
        row.hourly := (row.Ms >= 600000 && row.XpCatches >= 5) ? Round(row.total * 3600000 / row.Ms) : -1
        place := 1
        while (place <= rows.Length && rows[place].hourly >= row.hourly)
            place += 1
        rows.InsertAt(place, row)
    }
    if !rows.Length
        return "Nothing yet. Fish for a few minutes and your rod appears here."
    text := ""
    for row in rows {
        if (A_Index > 7) {
            text .= "(" rows.Length - 7 " more rods not shown)`n`n"
            break
        }
        text .= row.name "   (profile: " row.profiles ")"
            . "`n    Time " Clock(row.Ms) ",  catches " Commas(row.Fish) ",  levels +" row.Levels
            . "`n    " (row.XpCatches ? "XP about " Commas(row.total) ",  " Commas(Round(row.each)) " per catch"
            : "XP: none read yet")
            . "`n    " (row.hourly < 0 ? "XP per hour: needs 10 minutes and 5 catches"
            : "XP per hour: about " Commas(row.hourly)) "`n`n"
    }
    return text "XP comes from the +xp figure after each catch. Totals use the average catch, "
        . "so a missed reading doesn't count against a rod."
}

ReadWallet() {
    plain := ReadArea("wallet")
    cleaned := ReadArea("wallet", true)
    level := Agreed("level", ParseLevel(plain), ParseLevel(cleaned))
    money := Agreed("money", ParseMoney(plain), ParseMoney(cleaned))
    ; a level can't go down or leap, so that would be a misreading
    if (level >= 0 && (stats.level < 0 || (level >= stats.level && level - stats.level <= 20))) {
        if (stats.levelStart < 0) {
            stats.levelStart := level
            stats.levelFromMs := SessionMs()
        } else if (level > stats.level) {
            stats.levelMarks.Push({ms: SessionMs(), level: level})
        }
        stats.level := level
        stats.levelAt := SessionMs()
    }
    if (money >= 0) {
        if (stats.moneyStart < 0)
            stats.moneyStart := money
        stats.money := money
    }
    ExpTick()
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

; again: a second try during the same cast, which doesn't count as another miss
ReadBait(again := false) {
    count := BaitCount()
    if (count < 0) {
        if again
            return
        reader.baitRetryAt := A_TickCount + 600
        stats.baitMisses += 1
        if (stats.baitMisses >= 4 && !stats.baitShot) {
            stats.baitShot := true
            SaveShot("bait-unread")
        }
        return
    }
    stats.baitMisses := 0
    BaitSeen(count)
}

; A number that follows on from the last one is accepted. Anything else (a sudden
; jump, or the first reading) has to be seen more than once before it is believed.
BaitSeen(count) {
    global warning
    used := stats.casts - stats.baitCasts
    expected := stats.bait >= 0 && count <= stats.bait && stats.bait - count <= used + 3
    if !expected {
        if (stats.baitMaybe >= 0 && Abs(stats.baitMaybe - count) <= 3)
            stats.baitHits += 1
        else
            stats.baitHits := 1
        stats.baitMaybe := count
        ; be surer still before warning
        needed := count > cfg.BaitLow && stats.bait < 0 ? 2 : 3
        if (stats.baitHits < needed)
            return
    }
    if !expected {        ; first reading, more bought, or a different bait: time it afresh
        stats.baitFrom := count
        stats.baitFromMs := SessionMs()
    }
    stats.baitAt := SessionMs()
    stats.bait := count
    stats.baitCasts := stats.casts
    stats.baitMaybe := -1
    stats.baitHits := 0
    if (count > cfg.BaitLow) {
        stats.baitWarned := false
    } else if (cfg.BaitWarn && !stats.baitWarned) {
        stats.baitWarned := true
        warning := "Bait is running low: " count " left."
        PlayTune("warn")
        Say("Bait is running low")
        Notify("DiscordBait", "Bait is running low: " count " left.")
    }
}

; ---------- Reading the bait count ----------
; The number in "Current Bait: ... [x2,840]" is small and always drawn the same way,
; so the macro matches the shapes of the digits itself instead of using the Windows
; reader. If any digit isn't a clear match, it gives no number rather than a guess.

; The count on screen right now, or -1
; The bait line moves up when the rod's enchant adds a line of text under it, so look
; where it was last found first, then everywhere else it can be.
BaitCount() {
    places := [reader.baitTop, 966, 946, 926, 906, 886, 956, 936, 916, 896]
    ; no bait line for a long while: only search everywhere now and then
    if (stats.baitMisses >= 8 && Mod(stats.baitMisses, 5))
        places := [reader.baitTop, 966, 946]
    tried := Map()
    for place in places {
        if tried.Has(place)
            continue
        tried[place] := true
        count := BaitAt(place)
        if (count >= 0) {
            reader.baitTop := place
            return count
        }
    }
    return -1
}

; Is "Current Bait:" on the same line, in front of the number? Each pair is a spot
; that is white lettering and a spot beside it that is not. Most must agree.
BaitLabel(weak, first) {
    static pairs := [
        [1271, 2471], [4271, 5471], [3641, 4843], [5441, 5443], [7211, 7209], [7882, 9082],
        [6622, 6619], [5422, 4220], [5493, 5495], [3693, 2491], [3033, 3035], [7844, 9044],
        [7255, 7252], [3055, 3053], [3625, 2423], [3096, 3098], [5466, 5468], [6666, 6664],
        [4236, 4234], [1206, 2408], [7877, 9077], [4877, 4879], [3647, 2447], [7817, 9017],
        [6617, 6620], [5488, 5485], [6688, 6685], [7828, 7830], [7899, 6699], [1269, 1266],
        [3039, 3042], [1809, 609], [7850, 9050], [3050, 3053], [3631, 2429], [4201, 4203],
        [7201, 7204], [7872, 7874], [4872, 4874], [4812, 4810], [7812, 7809], [6683, 6686],
        [3683, 2481], [5483, 6685], [4223, 4221], [3094, 3091], [8494, 7294], [1804, 604],
        [5445, 5443], [6645, 5443], [7815, 9017], [4856, 4853], [6056, 6054], [7856, 7859],
        [3656, 4858], [3026, 3028], [2467, 3669], [4267, 4265], [1267, 2469], [8467, 7267],
        [3637, 3635], [7807, 7809], [4278, 4280], [3618, 2418], [4818, 4820], [3689, 2489],
        [1289, 2489], [5429, 4227], [6629, 5427], [3700, 3698], [3081, 3078], [3651, 3653],
        [6051, 6054], [4851, 4853], [7802, 9002], [6073, 7275], [1873, 3075], [3673, 3675],
        [8413, 7213], [4284, 4281], [7865, 9067], [6635, 6637], [5435, 6637], [8405, 7205],
        [4246, 4244], [3046, 4248], [7887, 9087], [3057, 3054], [8457, 7257], [1857, 1859],
        [8498, 7296], [8438, 7238], [1208, 2410], [3679, 4879], [8479, 8476], [4230, 4228]]
    allowed := pairs.Length * 22 // 100
    for lift in [-2, -1, -3] {
        top := first.y + lift
        if (top < 0 || top > 18)
            continue
        x := Max(0, first.x - 340)
        while (x <= first.x - 120) {
            at := top * 600 + x
            missed := 0
            for pair in pairs {
                if (NumGet(weak, at + pair[1], "UChar") - NumGet(weak, at + pair[2], "UChar") < 40
                    && ++missed > allowed)
                    break
            }
            if (missed <= allowed)
                return true
            x += 1
        }
    }
    return false
}

; The count in one strip of the screen, or -1
BaitAt(place) {
    if !GameRect(&cx, &cy, &w, &h)
        return -1
    left := cx + Round(w * 660 / 1919)
    top := cy + Round(h * place / 1079)
    wide := Round(w * 600 / 1919)
    tall := Round(h * 36 / 1079)
    if !Grab(baitImg, left, top, 600, 36)
        return -1
    if (wide != 600 || tall != 36) {       ; not 1920x1080, so resize it to match
        DllCall("SetStretchBltMode", "Ptr", baitImg.dc, "Int", 4)
        DllCall("StretchBlt", "Ptr", baitImg.dc, "Int", 0, "Int", 0, "Int", 600, "Int", 36
            , "Ptr", screenDC, "Int", left, "Int", top, "Int", wide, "Int", tall, "UInt", 0x00CC0020)
        DllCall("GdiFlush")
    }
    ; the text is white, so go by the weakest of the three colours in each pixel
    weak := Buffer(600 * 36)
    shades := Buffer(600 * 36)
    Loop 600 * 36 {
        c := NumGet(baitImg.bits, (A_Index - 1) * 4, "UInt")
        value := Min(c >> 16 & 255, c >> 8 & 255, c & 255)
        NumPut("UChar", value, weak, A_Index - 1)
        NumPut("UChar", Max(0, Min(9, (value - 90) * 9 // 110)), shades, A_Index - 1)
    }
    for level in [150, 135] {
        digits := CountDigits(Pieces(weak, level))
        text := ""
        for piece in digits {
            digit := MatchDigit(shades, piece, DigitShapes(), 600, 9, 13, 140, 24)
            if (digit = "") {
                text := ""
                break
            }
            text .= digit
        }
        if (text != "" && BaitLabel(weak, digits[1]))
            return Number(text)
    }
    return -1
}

; The separate bright shapes in the picture, listed from left to right
Pieces(weak, level, wide := 600) {
    mask := Buffer(wide * 36)
    Loop wide * 36
        NumPut("UChar", NumGet(weak, A_Index - 1, "UChar") >= level, mask, A_Index - 1)
    found := []
    Loop wide {
        x := A_Index - 1
        Loop 36 {
            at := (A_Index - 1) * wide + x
            if !NumGet(mask, at, "UChar")
                continue
            NumPut("UChar", 0, mask, at)
            waiting := [at]
            x1 := wide - 1, x2 := 0, y1 := 35, y2 := 0, size := 0
            while waiting.Length {
                spot := waiting.Pop()
                px := Mod(spot, wide)
                py := spot // wide
                size += 1
                x1 := Min(x1, px), x2 := Max(x2, px)
                y1 := Min(y1, py), y2 := Max(y2, py)
                Loop 3 {
                    ny := py + A_Index - 2
                    if (ny < 0 || ny > 35)
                        continue
                    Loop 3 {
                        nx := px + A_Index - 2
                        if (nx < 0 || nx > wide - 1 || !NumGet(mask, ny * wide + nx, "UChar"))
                            continue
                        NumPut("UChar", 0, mask, ny * wide + nx)
                        waiting.Push(ny * wide + nx)
                    }
                }
            }
            if (size < 3)
                continue
            piece := {x: x1, y: y1, w: x2 - x1 + 1, h: y2 - y1 + 1, cross: false}
            ; is it shaped like a small x: filled in the middle, open at the sides?
            if (piece.w >= 5 && piece.w <= 8 && piece.h >= 5 && piece.h <= 8) {
                mx := x1 + (x2 - x1) // 2
                my := y1 + (y2 - y1) // 2
                middle := NumGet(weak, my * wide + mx, "UChar") >= level
                    || NumGet(weak, my * wide + mx + 1, "UChar") >= level
                    || NumGet(weak, (my + 1) * wide + mx, "UChar") >= level
                    || NumGet(weak, (my + 1) * wide + mx + 1, "UChar") >= level
                sides := (NumGet(weak, y1 * wide + mx, "UChar") >= level)
                    + (NumGet(weak, y2 * wide + mx, "UChar") >= level)
                    + (NumGet(weak, my * wide + x1, "UChar") >= level)
                    + (NumGet(weak, my * wide + x2, "UChar") >= level)
                piece.cross := middle && sides <= 1
            }
            found.Push(piece)
        }
    }
    return found
}

; Picks out the digits of "[x2,840]": they follow the small x, sit level with each
; other, and are closed by a bracket. Returns an empty list if it doesn't add up.
CountDigits(shapesSeen) {
    Loop shapesSeen.Length {
        times := shapesSeen[shapesSeen.Length - A_Index + 1]       ; try from the right
        if !times.cross
            continue
        digits := []
        breaks := []
        right := times.x + times.w
        top := -1
        while (digits.Length <= 7) {
            following := 0
            for piece in shapesSeen {
                if (piece.h < 12 || piece.h > 14 || piece.w < 3 || piece.w > 10)
                    continue
                if (piece.y < 1 || piece.y + piece.h > 35)    ; cut off by the edge of the strip
                    continue
                gap := piece.x - right
                if (top < 0) {
                    if (gap >= -1 && gap <= 5 && times.y - piece.y >= 2 && times.y - piece.y <= 4) {
                        following := piece
                        break
                    }
                } else if (Abs(piece.y - top) <= 1) {
                    ; a 1 or a 7 leaves more room beside it, and more again across a comma
                    if (gap >= 2 && gap <= 11 && CommaBetween(shapesSeen, right, piece.x, top)) {
                        following := piece
                        breaks.Push(digits.Length)
                        break
                    }
                    if (gap >= -1 && gap <= 6) {
                        following := piece
                        break
                    }
                }
            }
            if !following
                break
            digits.Push(following)
            top := following.y
            right := following.x + following.w
        }
        if (digits.Length < 1 || digits.Length > 7)
            continue
        ; the closing bracket is thin (a little wider if drawn tall) and starts higher up
        edge := -1
        for piece in shapesSeen {
            if (piece.x - right >= -3 && piece.x - right <= 7 && piece.y <= top - 1
                && (piece.w <= 6 || (piece.w <= 8 && piece.h >= 15)))
                edge := Max(edge, piece.x + piece.w)
        }
        if (edge < 0)
            continue
        more := false
        for piece in shapesSeen {
            if (piece.x >= edge + 1 && piece.x <= edge + 12 && piece.h >= 10)
                more := true
        }
        if more
            continue
        ; commas must split it into threes
        breaks.Push(digits.Length)
        tidy := true
        before := 0
        for mark in breaks {
            group := mark - before
            if (A_Index = 1 ? (group < 1 || group > 3) : group != 3)
                tidy := false
            before := mark
        }
        if tidy
            return digits
    }
    return []
}

CommaBetween(shapesSeen, from, to, top) {
    for piece in shapesSeen {
        if (piece.w <= 4 && piece.h <= 6 && piece.x >= from - 2 && piece.x <= to && piece.y >= top + 9)
            return true
    }
    return false
}

; Which digit this shape is, or "" if none matches well and clearly
MatchDigit(shades, piece, shapes, wide, across, down, limit, lead) {
    ; limit is the total difference allowed, lead how far ahead of the next digit it must be
    nearest := Map()
    for shape in shapes {
        least := nearest.Has(shape.digit) ? nearest[shape.digit] : limit + lead + 1
        for dy in [0, -1, 1] {
            for dx in [0, -1, 1] {        ; allow for being a pixel out
                total := 0
                Loop down {
                    row := A_Index - 1
                    y := piece.y + dy + row
                    Loop across {
                        x := piece.x + dx + A_Index - 1
                        seen := (x >= 0 && x < wide && y >= 0 && y < 36) ? NumGet(shades, y * wide + x, "UChar") : 0
                        total += Abs(seen - NumGet(shape.cells, row * across + A_Index - 1, "UChar"))
                    }
                } until (total >= least)
                least := Min(least, total)
            }
        }
        nearest[shape.digit] := least
    }
    best := ""
    first := limit + lead + 1
    second := first
    for digit, total in nearest {
        if (total < first) {
            second := first
            first := total
            best := digit
        } else if (total < second) {
            second := total
        }
    }
    return (first <= limit && second - first >= lead) ? best : ""
}

; Digit shapes in the game's lettering, 9 across by 13 down: some taken from the
; screen, the rest drawn from the same font so that every digit is covered.
DigitShapes() {
    static shapes := 0
    if !shapes
        shapes := BuildShapes([
        "0000498000008602900067000640090000270560000190910000280900000560900000920900000900900004700900009000680093000059800000",
        "0000069700000930590009300090039000073092000064090000074190000091370000090470000290370000830090002900095029000007960000",
        "0000289200006800910029000280091000090190000090650000090910000090900000560900000910900000900920009200190086000029930000",
        "0000697000009305900093000900290000630920000540900000730900000910700000900600002900700008300900029000950290000079600000",
        "0000189500003910860009000090076000090090000090290000090660000090840000290930000750830000900570007700092069000019960000",
        "0000056000002944910009000490085000090090000090580000090940000090910000390900000750900000900910005800670029000099891000",
        "0000036400000883880007700091019000075076000056090000066190000084390000091570000090570000580390000900090008600049797000",
        "1000039200001999000000009000000049000000076000000092000000090000000090000000390000000660000000930000000930000999999600",
        "1000059000005999000000048000000084000000091000000090000000190000000480000000750000000910000000900000003900000999999200",
        "1000018600000999300000009000000009000000029000000066000000093000000090000000090000000290000000560000000950000899999900",
        "1000799200000049000000029000000068000000095000000091000000090000000290000000680000000940000000910000999999800000000000",
        "1000179000008896000000093000000090000000090000000490000000760000000930000000900000001900000004900000669966000222222000",
        "1000499800000009500000009200000009000000029000000058000000085000000091000000090000000290000000680000599999900000000000",
        "2000069840000930196000000019000000009000000019000000083000000580000003900000049000000590000007800000099000000899999990",
        "2000389700008700590000000094000000075000000092000000190000000920000009500000095000000940000019200000495000000999999920",
        "2100069940101940297000000029010011009111111029111110094111110590211104900121059003000690033007800002099200000899999990",
        "2000999920009100490000000092000000092000000090000000770000004900000049000000590000006900000087000000993333300666666600",
        "2000046400002953790000000077000000049000000067000000091000000770000006800000078000000870000009600000196000000999999960",
        "2000599970005600096000000039000000039000000076000000090000000940000009500000095000000940000039200000597333320666666640",
        "2003999800018000880000000190000000090000000580000000900000009500000096000000950000009300000391000000996666600222222200",
        "2400599960005600094000000059000000048000000084000000290000000910000009200000192000003900000069000000897666640222222200",
        "3000389810006800490000000086000000066000000091000000860000999000000005900000000590000000190400000780791008900028994000",
        "3000699500009301980000000090000000090000000490000004900001996000000019600000000910000000930100000900950049600069970000",
        "3000046610002963595000000059000000029000000078000000690000699500000005920000000290000000091000000090960000980089789700",
        "3002999930006100490000000093000000091000000690000359700000799000000002900000000760000000760700000910794369500015640000",
        "3000156300009833990000000092000000092000000090000003930000999000000028800000000940000000670000000940930007900099997000",
        "4000000095000000992000008290000065090000380290000900550009000920091000900599999996000004900000005600000008300000009000",
        "4000000291000000990000009290000091280000740640004700910028000900090000900999999992000007600000009200000009000000009000",
        "4000000790000005990000038470000190740000900910009100900093002900770006800999999990000009100000009000000019000000001000",
        "4000000064000000795000005692000039090000190090000900480009100750083000920697777985222226931000004800000007500000009200",
        "4000000890000007690000066290000480560002900930009000900090000900996668961222228820000009300000009000000009000000000000",
        "4000002980000009750000090910000920900008401900075004800570007400976669860222249420000019000000048000000075000000000000",
        "4000000694000004791000029090000090190000900570009200840084000900696667974222226920000005700000008400000009100000000000",
        "5000999999000900000001900000005400000009000000009799300004001950000000290000000090000000290400000940681019700028982000",
        "5000666661004822220008200000009000000019000000059999400010004900000000950000000850000000930300002900950049100069960000",
        "5000277777000762222000900000000900000004700000008899700006201890000000092000000093000000091000000390590003920049999100",
        "5000966663003700000008300000009000000009798200005005920000000780000000490000000580100000930940008800089995000000000000",
        "5001999993005600000009100000009000000029020000069789700000000920000000950000000850000000920600005900883389000026620000",
        "5000986666000900000003800000007400000009566100009536950000000490000000090000000090000000490940001910099799200001210000",
        "5002966661006400000009000000009000000039464000068349900000000950000000770000000760000000920900007800598797000002200000",
        "6000079800005920290029000000090000000290000000740795000984007800910000900900000900900000900930004800091049000008960000",
        "6000049960000980075008600000039000000093000000090265000398637900590000760660000480560000570290000910097008700007994000",
        "6000059940000950091009300000077000000090000000390364000789438900980000930920000740920000930670000900094029300008981000",
        "6000289800006920390049000000090000000580000000920562000978359500940003900900000900900000900900005800880039002089990000",
        "6000036500000973690009300000086000000090000000660020000959779400980002900900000900900000900910002900590009200069993000",
        "6000199970003920070009000000085000000090000000480798000898105900960000930910000740930000920580003900098369000004640000",
        "6000005630000695396005900000009000000086000000090022000294979900494000870670000390660000290490000760091002900039889100",
        "6000089990000940044009400000058000000091000000090699300498203920690000670650000380570000660190000900079349400003650000",
        "7699999990000001940000007500110057000110090000100830000102900100108401111009001111058011110094011100090011004390011019",
        "7599999990000000930000007400000047000000090000000820000000900000008300000009000000048000000093000004090000006190000000",
        "7999999980000002900000009000000073000000280000000900000004600000009000000019000000083000000090000000190000000680000000",
        "7666666600222229900000019000000090000000830000003800000009000000049000000092000000190000000670000000930000000600000000",
        "7666666650222225920000008400000067000000190000000910000004800000009100000039000000084000000090000000390000009440000006",
        "7666666600222239600000057000000290000000900000007500000009000000085000008090000046480000083930000067900000009600000000",
        "7666666620222227900000009000000093000000570000000900000008400000009000002066000009090000009290000009770000007610000000",
        "7666669900000009200000084000000580000000900000008400000009000000076000000090000000390000000860000000920000049000000000",
        "7999999940000006900000019000000090000000750000001900000009200000029000000085000000090000000390000080860000039200000000",
        "7777777700222239700000048000000090000000910005005700009009000009067000019090000029390000029850000009910000008900000000",
        "8000069810000920091007400037009100026006500071000930340004579500081001900270000390640000090470000390094003900006995000",
        "8000389600007700690009000090019000090009000090004800800008499000080007800900000910900000840900000910590008600038972000",
        "8000599400009500860038000090055000090029000350008600700027599000560009500900000900800000900900000900870019300049970000",
        "8000046400002953890009200093009000064009000090004900640003999200083008800640000930900000570910000750690004900069998000",
        "8000699950006800092009000066009000055009400090000940800008379200090003900820000670900000390940000760394007900018995000",
        "8000036500000973690007600067009100028008400064000900270001998500066006900280000670730000190750000390291001920039999200",
        "8000266200008944960029000190056000090048000090009300800007978000090059000900003900800000900900000900920006901498798000",
        "8001999900009200780056000090055000090019000730007916300065298000820008700900000900700000900900004900794379000026630000",
        "8000499970003900095009200038009200036005800090000980700008249500090000930650000290840000190580000770098338900003652000",
        "9000499400008700860029000090092000090090000082092000091049000890006996190000000370000000900000006700850088000069830000",
        "9002896000049006900090000920470000550740000460560000750090006930039980900000000900000007500000039000800690000599400000",
        "9100599500108800970039000090094022092091022083093020092059000890006997290200000480112100920000007801860288001079840011",
        "9001898100029304900091000680290000190480000090390000590096007990008980660000000920000002900000009300700097000799940000",
        "9000799920008700390029000085075000047084000048068000097009736895000562091000000090000000860000004900680069000059950000",
        "9000365000009836900077000680090000090090000090090000090096002990009995490000000850000000900000008600800078000599950000",
        "9002999600029100950092000290090000090090000090090000690079449790003640570000000920000003900000009100963692000056400000",
        "9000562000039539700090000910570000750830000660850000860490007940079991910000000900000006600000019000400292000999910000",
        "9005999300069001910090000670380000290470000290290000890098359870004630930000000900000007700000049000943790000056300000"
        ], 117)
    return shapes
}

; Each line is the digit it stands for, then its brightness steps (0 = dark, 9 = white)
BuildShapes(data, size) {
    built := []
    for line in data {
        cells := Buffer(size)
        Loop size
            NumPut("UChar", Integer(SubStr(line, A_Index + 1, 1)), cells, A_Index - 1)
        built.Push({digit: SubStr(line, 1, 1), cells: cells})
    }
    return built
}

; ---------- Reading the "+405xp" figure ----------
; Done the same way as the bait count: the macro matches the digit shapes itself.

; The figure in one XP picture, or -1
XpShapes(picture) {
    if !picture.bits
        return -1
    Grab(xpText, 0, 0, 300, 36)      ; makes sure the canvas exists; it is painted over next
    if !xpText.bits
        return -1
    sx := picture.w / 570
    sy := picture.h / 40
    wide := Round(300 * sx)
    tall := Round(36 * sy)
    if (wide = 300 && tall = 36) {
        DllCall("BitBlt", "Ptr", xpText.dc, "Int", 0, "Int", 0, "Int", 300, "Int", 36
            , "Ptr", picture.dc, "Int", Round(270 * sx), "Int", Round(2 * sy), "UInt", 0x00CC0020)
    } else {                         ; not 1920x1080, so resize it to match
        DllCall("SetStretchBltMode", "Ptr", xpText.dc, "Int", 4)
        DllCall("StretchBlt", "Ptr", xpText.dc, "Int", 0, "Int", 0, "Int", 300, "Int", 36
            , "Ptr", picture.dc, "Int", Round(270 * sx), "Int", Round(2 * sy), "Int", wide, "Int", tall
            , "UInt", 0x00CC0020)
    }
    DllCall("GdiFlush")
    weak := Buffer(300 * 36)
    shades := Buffer(300 * 36)
    Loop 300 * 36 {
        c := NumGet(xpText.bits, (A_Index - 1) * 4, "UInt")
        value := Min(c >> 16 & 255, c >> 8 & 255, c & 255)
        NumPut("UChar", value, weak, A_Index - 1)
        NumPut("UChar", Max(0, Min(9, (value - 90) * 9 // 110)), shades, A_Index - 1)
    }
    for level in [150, 170, 195] {
        found := XpDigits(Pieces(weak, level, 300), &dotted)
        value := XpNumber(shades, found, dotted)
        if (value > 0)
            return value
    }
    return -1
}

; Picks out the digits of "+12740.625xp": a plus sign, digits level with each other,
; then x and p. "dotted" says, for each neighbouring pair, whether a point sits between.
XpDigits(shapesSeen, &dotted) {
    dotted := []
    for plus in shapesSeen {
        if (plus.w < 7 || plus.w > 11 || plus.h < 8 || plus.h > 12)
            continue
        if (plus.x < 4 || plus.x > 18)   ; the figure always starts at the same spot
            continue
        ; the plus sign starts the line, so nothing sits just to its left
        alone := true
        for piece in shapesSeen {
            edge := piece.x + piece.w
            if (piece.h >= 5 && piece.x < plus.x && edge >= plus.x - 7 && edge <= plus.x + 1)
                alone := false
        }
        if !alone
            continue
        digits := []
        dots := []
        right := plus.x + plus.w
        top := -1
        foot := 0                    ; bottom of the last digit
        letter := 0                  ; the x after the last digit
        while (digits.Length <= 13) {
            following := 0
            for piece in shapesSeen {
                gap := piece.x - right
                if (gap < -2 || gap > 13)
                    continue
                upright := piece.h >= 14 && piece.h <= 18 && piece.w >= 4 && piece.w <= 12
                if (top < 0) {
                    if (upright && gap <= 7 && plus.y - piece.y >= 2 && plus.y - piece.y <= 5) {
                        following := piece
                        break
                    }
                } else {
                    if (upright && Abs(piece.y - top) <= 1) {
                        following := piece
                        dots.Push(XpPoint(shapesSeen, right, piece.x, top, foot))
                        break
                    }
                    if (piece.h >= 10 && piece.h <= 13 && piece.w >= 7 && piece.w <= 12 && gap <= 7
                        && piece.y - top >= 3 && piece.y - top <= 5)
                        letter := piece
                }
            }
            if !following
                break
            digits.Push(following)
            top := following.y
            foot := following.y + following.h
            right := following.x + following.w
            letter := 0
        }
        if (digits.Length < 1 || digits.Length > 13 || !letter)
            continue
        finish := letter.x + letter.w
        closed := false
        for piece in shapesSeen {
            if (piece.h >= 15 && piece.h <= 19 && piece.x - finish >= -2 && piece.x - finish <= 4
                && piece.y - top >= 3 && piece.y - top <= 5)
                closed := true
        }
        if !closed
            continue
        dotted := dots
        return digits
    }
    return []
}

; Is there a decimal point between two digits: a small dot resting level with them?
XpPoint(shapesSeen, from, to, top, foot) {
    for piece in shapesSeen {
        if (piece.w <= 5 && piece.h <= 4 && piece.x >= from - 2 && piece.x <= to && piece.y >= top + 11
            && piece.y + piece.h - foot <= 1)
            return true
    }
    return false
}

; Reads the digits and places the decimal point. Every digit is the same width in the
; game's lettering, so a point shows as extra room as well as a dot. Both must agree,
; or the figure isn't trusted. The game doesn't put commas in this figure.
XpNumber(shades, found, dotted) {
    ; how far in from its own space each digit's shape starts, in pixels
    static inset := Map("0", 1.1, "1", 0.7, "2", -0.2, "3", -0.1, "4", 0.5,
        "5", 0.0, "6", 1.2, "7", 2.7, "8", 0.8, "9", 0.5)
    if !found.Length
        return -1
    text := ""
    whole := 0                       ; digits before the point, 0 if there is none
    last := 0
    for piece in found {
        ; stricter than for bait: a doubtful figure is better left out
        digit := MatchDigit(shades, piece, XpDigitShapes(), 300, 11, 17, 210, 60)
        if (digit = "")
            return -1
        origin := piece.x - inset[digit]
        if (A_Index > 1) {
            step := origin - last        ; about 11 between digits, 16 across a point
            if (step < 8.5 || step > 19.5 || (step > 13 && step < 14.5))
                return -1
            if (step >= 14.5) {
                if (whole || !dotted[A_Index - 1])
                    return -1
                whole := A_Index - 1
            }
        }
        last := origin
        text .= digit
    }
    places := whole ? found.Length - whole : 0
    if (places > 6 || found.Length - places > 7)
        return -1
    value := Integer(text)
    if places
        value := value / (10 ** places)
    return value > 0 ? value : -1
}

; 11 across by 17 down
XpDigitShapes() {
    static shapes := 0
    if !shapes
        shapes := BuildShapes([
        "00000179500000049539800001900009100095000095003900000770096000006800910000077019000000960490000009305900000090068000004900590000095003900002900009100094004079349600000059820000000000000000",
        "00004999700000591009300009100059000880000190009000000900590000009009600000090093000003900900000069009000000950090000009000900000690009200009200078000980000099698000000056300000000000000000",
        "00000999900000096007900009700009000290000094009700000950091000009503900000095069000000930870000009009500000390094000008800950000091007800007900029000390000089479300000059700000000000000000",
        "00009999500000970029000079000086000900000590079000004900940000049009000000690090000008700900000093009000000900090000079000900000920009000088000089008900008089970000000000000000000000000000",
        "10000289000000099990000000008800000000095000000000920000000019000000000490000000007900000000096000000000920000000009000000000490000000007900000011198110000999999930000000000000000000000000",
        "10004999000000055980000000009400000000091000000002900000000059000000000980000000009400000000091000000002900000000059000000000880000000009500000899999991000333333300000000000000000000000000",
        "10000039600000089993000000003900000000049000000000790000000009600000000093000000000900000000039000000000690000000009700000000094000000000910000000029000000788998880005555555400000000000000",
        "20001999960000294004950000000007900000000039000000000490000000008800000000090000000009700000000890000000079000000008900000000890000000098000000009700000000999999997002222222200000000000000",
        "20000389820000089437940000600007900000000019000000000090000000003900000000096000000005900000000292000000019400000002940000000394000000049200000006910000000798555555007777777760300000000000",
        "20007999970000760002940000000008800000000079000000000960000000009000000000870000000069000000006900000000690000000079000000008800000000970000000099766666100555555550000000000000000000000000",
        "20000476200000398579800008100029200000000095000000000950000000009200000000490000000009300000000970000000098000000009800000000970000000196000000039500000000996777770005555555500000000000000",
        "30004999970000193003970000000007900000000049000000000790000000039200000038930000039990000000000790000000000890000000002900000000029003000000790096000049400099669950000036640000000000000000",
        "30000699980000098203990000000003910000000009200000000091000000007900000000890000009994000000035980000000000790000000000930000000009500000000093094000007900297103992000089997000000000000000",
        "30009977991000050000990000000005900000000059000000000960000000099000001999300000004795000000000097000000000490000000001900000000049009100000970059611599000018999300000000000000000000000000",
        "30019999940000750007900000000009501000000095010000000920100000089001000159700010099960000100002980000000000940000000009800000000097002000000930093000199000499999800000023200000000000000000",
        "30000367400000399569900000200009800000000079000000000790000000009400000001980000049992000000248930000000001940000000006900000000049000000000790090000039400696338960000179960000000000000000",
        "40000000990000000079900000005886000000190930000009209000000960190000078004900004900077000091000940009600009300099999999900000006900000000068000000000950000000009300000000090000000000000000",
        "40000000399000000009960000000929300000086090000007801900000490049000019000770000920009400094000091007965557975077777799770000000780000000009500000000092000000000900000000000000000000000000",
        "40000000991000000097900000007729000000590680000039009500000900092000093000900009500039000780000790009999999994000000295000000000900000000029000000000690007000002100030000000000000000000000",
        "41000000099000000007990000000585900000029086000000910930000094009000008600290000680005900049000086001961112971079999999990000000290000000004900000000077000000000940000000000000000000000000",
        "50008999999000096333320000900000000049000000000850000000009100000000098998100001820299000000000097000000000890000000006900000000087000000000920090000089000796359900030289830000900000000000",
        "50003999999000077000000000920000000009000000000390000000007979940000097327970000000006900000000009200000000093000000000910000000059009300000940039711696000008998200000000000000000000000000",
        "50000999999400039222220000760000000009200000000090000000003900000000079999900000530019900000000019200000000094000000000930000000009101000000690098000049200099769930000026640000000000000000",
        "50009999999000091000000002900000000077000000000920000000009577400000296469900000000009600000000089000000000690000000008800000000093009000008900089524990004028983000040000000000000000000000",
        "60000899990000098000650009800000000390000000009500000000190000000005903896000098872399000991000093009300000960092000008600930000094019700001900039100097000079779800000026620000000000000000",
        "60000059940000029834970001940000200096000000005900000000094000000001900131000069298898000897000094009700000880094000006900950000077007800000930019200079009079759900000027730000000000000000",
        "60001999990000295000720009500000000880000000009000000000690000000009508998000098800099000960000091009000000930090000009200910000090009700008800929600890005029997000000000000000000000000000",
        "60000057600000059858900006910005000191000000009700000000190000000007800110000095499991000995000790009300000920090000009300900000092009200002900089000096000098349800080069830000100000000000",
        "60000699994000089100180005900000000093000000006900000000094000000000904999400039850049300592000089007800000390078000003900590000078002900000920009800098000009999800000001200000000000000000",
        "79999999990000000039000000000900000000093000000007800000000190000000009500000000290000000009600000000090000000006900000000095000000000910000000049000000049230000000230000000000000000000000",
        "78999999990022222239700000000690000000029000000000920000000077000000001900000000086000000000900000000078000000000920000000039000000000880000000909400000078190000005900100000020000000000000",
        "79999999910000000094000000008600000000680000000009000000000950000000039000000000940000005029000000480960000009109100000090490000000909800000009893000000009000000000000000000000000000000000",
        "79999999930044444499000000000900070000093000900008700009000290000190009400000900490000009009300000010390000000009600000000091000000004900000000098000000040940000001977000000001900000000000",
        "79999999990000000049200000000940000000087000000004900007100091000090007800000910090000039007800100590092000006804900000068097001100490920010001939000000009790000000000000000000000000000000",
        "80006999940000590004900009200009400090000085000910000920008800038000009803800000678990000093004950008500003900090000009500900000086009000000930098000079000099779900000024400000000000000000",
        "80000999990000096000980004900002900067000009000590000390000910009200005930830000196992000048000890001900000970076000002900940000009008700000490039200019400069979940000004420000000000000000",
        "80000377400000099449900008700009400091000077000900000760009500009000029300850000099792000049009900004800007900090000009500900000078009000000860095000029100397226940010069950000000000000000",
        "80009956980000880000920009000009500090000084000930000900004900075000009948300002912990000390000890009000000920090000009600900000095009400001900059500595000029997000000000000000000000000000",
        "80000799950000098003950004900004900086000009000770000290003900008500009800570000079985000009205960000900002930076000005900930000019009400000290089000008800098001890000089995000000000000000",
        "80189970000039400890000930000920009000009400090000092000950002900022940190000639998000006500791000000000690000000000930000000009500000000092010000007900980956990000893541000000100000000000",
        "80002997990000093000890005900001900067001009000490000580000950009000005984800000760794000094000393005800000590094000000900950000029005900000970009931498000004897200000000000000000000000000",
        "90009999500000960039300088000069000900000090019000000900290000009000910000690009900088900009999149000000000870000000009200000000590000000009300070000970000996897000020475000000000000000000",
        "90006999900000791008900009000009200680000096009500000680095000007800880000097002950038950005999609200000000090000000006900000000093000000007900061000690000697699000000266300000000000000000",
        "90000675000000696599000039000088000950000190009000000910190000009201900000091009600009900049858849000004510590000000009500000000190000000009700040000790000973499000000798300000000000000000",
        "90003662000000995796000098000291001900000970068000005900860000049007800000790029100079800079889195000003100920000000029000000000970000000039000010002930000965893000001674000000000000000000",
        "90008978950000890004900019000009600680000059008600000490078000007900390000598000896693960000253009200000000290000000008700000000290001000009500069437950000038960000000000000000000000000000",
        "90000377300000099569800008800009300190000079006900000490077000003900790000069003900004990008976948700002540094000000000900000000078000000001910010000096000695369600000389600000000000000000",
        "90069889700004900009400093000069002900000190049000000900390000039000940002990006975966900001440086000000000920000000049000000000930003000098000096259800000189720000000000000000000000000000"
        ], 187)
    return shapes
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
    reader.nextQuest := now + 120000
    ReadWallet()
    ReadWallet()
    ReadBait()
    ReadBait()
    ReadWeather()
    ReadWeather()
    ReadQuest()
    ReadBait()      ; a low count has to be seen three times before it is believed
}

; Called just after casting, before the first SHAKE appears, so no time is lost.
; The last catch message and the bait count, plus at most one other reading.
TimedReadings() {
    reader.retryAt := 0
    reader.xpRetryAt := 0
    reader.xpRetries := 0
    reader.baitRetryAt := 0
    if !Active()
        return
    if reader.xpDue
        SnapXp(4)              ; picture first: reading can wait, the figure may not
    if reader.catchPending
        ReadCatches()
    if !Active()
        return
    ReadBait()
    ReadXp()
    if !Active()
        return
    ReadWeather()
    now := A_TickCount
    if (now >= reader.nextWallet) {
        reader.nextWallet := now + 60000
        ReadWallet()
    } else if (cfg.QuestAlert && now >= reader.nextQuest) {
        reader.nextQuest := now + 120000
        ReadQuest()
    }
}

; 1234567 -> 1,234,567
Commas(value) => RegExReplace(value, "\G\d+?(?=(\d{3})+(?!\d))", "$0,")

NextLevelText() {
    speed := LevelsFromBar()
    if (speed != "" && stats.barLevel = stats.level) {
        left := (1 - stats.barFrac) / speed * 3600000 - (SessionMs() - stats.barMs)
        return left < 60000 ? "any moment" : "about " Duration(left)
    }
    marks := stats.levelMarks
    if (marks.Length < 2 || marks[marks.Length].level <= marks[1].level)
        return cfg.XpTrack ? "working it out" : "needs two level-ups to estimate"
    each := (marks[marks.Length].ms - marks[1].ms) / (marks[marks.Length].level - marks[1].level)
    left := each - (SessionMs() - marks[marks.Length].ms)
    return left < 60000 ? "any moment" : "about " Duration(left)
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
    ; but the live view and Exp efficiency still use the rod's name
    switching := cfg.AutoProfile && ProfileList().Length > 1
    if !ReaderReady()
        return                  ; the panel already says why
    reads := ReadSlot(FindHighlight())
    if !Active() {
        reader.rodDue := true
        return
    }
    shown := LongerName(reads)
    reader.rodShown := shown
    reader.rodRead := true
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