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
;    fisch_learning.ini     - what the macro has learned about reeling, for each rod profile
;    fisch_reel_data\       - recordings of recent reels, for checking the reeling
;    fisch_weather\         - pictures of weather icons waiting for you to name them
;    fisch_failures\        - screenshots when something goes wrong
;    fisch_catches\         - screenshots of new highest weights and rare catches
;    fisch_backups\         - copies of the files above before each new version, and ones you make
;    fisch_activity_log.txt - the activity log, if you save it from its window
; ============================================================
version := "4.16 (9 December 2026)"
iniPath := A_ScriptDir "\fisch_v2_settings.ini"
historyPath := A_ScriptDir "\fisch_history.csv"
totalsPath := A_ScriptDir "\fisch_totals.ini"
learnPath := A_ScriptDir "\fisch_learning.ini"
recordFolder := A_ScriptDir "\fisch_reel_data"
shotFolder := A_ScriptDir "\fisch_failures"
readPath := A_Temp "\fisch_read.png"     ; the picture currently being read, deleted on exit
sendPath := A_Temp "\fisch_send.png"     ; a screenshot on its way to Discord
catchFolder := A_ScriptDir "\fisch_catches"
freshInstall := !FileExist(iniPath)
if freshInstall
    FileAppend "[Settings]`n", iniPath
backupFolder := A_ScriptDir "\fisch_backups"
backupMade := ""         ; the backup made on this start, if any
whatsNewOn := false      ; a new version has just been installed
whatsNewFrom := ""       ; the version before it, if known
BackupOnUpdate(freshInstall)

; ---------- Default settings ----------
; These can differ between rod profiles
rodDefaults := [["CastStyle", 1], ["CastHoldMs", 150], ["LongCastMs", 575], ["FirstShakeMs", 3500],
    ["ReelEndMs", 300], ["LeadMs", 110], ["FishLeadMs", 40], ["HoverPx", 6], ["EdgePercent", 80], ["EquipKey", "t"], ["HasSlash", 0]]
; These are the same for every rod
otherDefaults := [["SinkWaitMs", 100], ["RecastDelayMs", 250], ["ShakeMode", 1], ["ShakeGapMs", 5],
    ["EnterGiveUpMs", 400], ["ShakeRepeatMs", 300], ["NoShakeMs", 5000], ["AutoNav", 1], ["NavWaitMs", 1500], ["LearnBar", 1], ["LearnFish", 1],
    ["TuneSmart", 1], ["TuneLead", 1], ["TuneFish", 1], ["TuneHover", 1], ["TuneEdge", 1], ["TestReels", 30],
    ["CatchEta", 1], ["RecordReels", 1],
    ["Tolerance", 8], ["AutoRecast", 1], ["SafetyRecasts", 10], ["StopAfterMinutes", 0],
    ["StopAfterCatches", 0], ["ZoomOutSteps", 12], ["ShowStatus", 1], ["CompactPanel", 0], ["Theme", 1],
    ["MenuTheme", 1], ["LiveTheme", 1], ["EarnTheme", 1], ["PopupTheme", 1],
    ["StreakCounter", 1], ["StreakSize", 100], ["StreakTheme", 1], ["RodBox", 1], ["RodBoxStreak", 0], ["RodBoxSize", 100], ["RodBoxTheme", 1], ["SoftWindows", 1], ["ReelTrack", 1],
    ["AutoSpeed", 1], ["SpeedRecast", 1], ["SpeedFirst", 1], ["SpeedReel", 1], ["Confetti", 1], ["MiniMode", 0], ["GoalLevel", 0], ["GoalMoney", 0], ["GoalCatches", 0],
    ["GoalsBox", 1],
    ["GlideMenu", 1], ["GrowBars", 1], ["FxSweep", 1], ["FxBreathe", 1], ["FxPulse", 1], ["FxBubbles", 1],
    ["AutoPause", 0], ["AutoKeys", 1], ["AutoAway", 1], ["AutoResume", 1], ["AutoWait", 6], ["AutoMove", 10],
    ["AutoFront", 1], ["AutoSound", 0], ["AutoGiveUp", 0],
    ["ActLog", 1], ["WhatsNew", 1], ["BackupKeep", 5],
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
    ["KeyStart", "F6"], ["KeyPause", "h"], ["KeyHelp", "F1"], ["KeySettings", "F7"], ["KeyQuit", "F8"],
    ["KeyMini", "F9"]]
; What the status panel can show: id, label, shown on the one-line panel by default
statList := [["Caught", "Caught", 1], ["Perfect", "Perfect catches", 1], ["RodPerfect", "Perfect with this rod", 0],
    ["Why", "Why a perfect was lost", 0],
    ["Lost", "Lost", 1], ["Rate", "Catch rate", 1], ["Last20", "Last 20 rate", 0],
    ["Recasts", "Recasts", 1], ["Streak", "Streak", 1], ["PerHour", "Catches per hour", 1], ["Time", "Time", 1],
    ["ReelTime", "Average reel time", 0], ["BiteWait", "Average bite wait", 0], ["Profile", "Rod, cast and lead", 0],
    ["Keys", "Key list", 1]]
for item in statList {
    otherDefaults.Push(["Full" item[1], 1])
    otherDefaults.Push(["Mini" item[1], item[3]])
}
for item in WeatherList()
    otherDefaults.Push(["Wx" item[1], 0])      ; which weathers send a Discord message

; 4.0 replaced the one auto-tune tick box with one for each kind of learning,
; so anyone who had it unticked starts with them all off
if (IniRead(iniPath, "Settings", "AutoTune", "") = "0" && IniRead(iniPath, "Settings", "TuneLead", "") = "") {
    for name in ["LearnBar", "LearnFish", "TuneSmart", "TuneLead", "TuneFish", "TuneHover", "TuneEdge"]
        IniWrite 0, iniPath, "Settings", name
}

; 4.0 puts the rod back with a key (T) instead of a number key.
; Anyone who had re-equipping switched off keeps it off.
if (FileExist(iniPath) && IniRead(iniPath, "Settings", "EquipKey", "") = "") {
    Loop Parse IniRead(iniPath), "`n", "`r" {
        if ((A_LoopField = "Settings" || SubStr(A_LoopField, 1, 4) = "Rod.")
            && IniRead(iniPath, A_LoopField, "RodKey", "") = "0")
            IniWrite "off", iniPath, A_LoopField, "EquipKey"
    }
}

if (FileExist(iniPath) && IniRead(iniPath, "Settings", "PerfectOnPanel", "") = "") {
    IniWrite 1, iniPath, "Settings", "FullPerfect"
    IniWrite 1, iniPath, "Settings", "MiniPerfect"
    IniWrite 1, iniPath, "Settings", "PerfectOnPanel"
}

; 4.03 gives each window its own colour. They all start as the one you had.
if (IniRead(iniPath, "Settings", "MenuTheme", "") = "") {
    oldTheme := IniRead(iniPath, "Settings", "Theme", "1")
    for name in ["MenuTheme", "LiveTheme", "EarnTheme", "PopupTheme"]
        IniWrite oldTheme, iniPath, "Settings", name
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
cfg.EarnX := IniRead(iniPath, "Settings", "EarnX", "")
cfg.EarnY := IniRead(iniPath, "Settings", "EarnY", "")
cfg.StreakX := IniRead(iniPath, "Settings", "StreakX", "")
cfg.StreakY := IniRead(iniPath, "Settings", "StreakY", "")
cfg.RodBoxX := IniRead(iniPath, "Settings", "RodBoxX", "")
cfg.RodBoxY := IniRead(iniPath, "Settings", "RodBoxY", "")
; the rod counter starts out with the streak counter's colours and size
if (IniRead(iniPath, "Settings", "RodBoxTheme", "") = "")
    cfg.RodBoxTheme := cfg.StreakTheme
if (IniRead(iniPath, "Settings", "RodBoxSize", "") = "")
    cfg.RodBoxSize := cfg.StreakSize
cfg.MiniX := IniRead(iniPath, "Settings", "MiniX", "")
cfg.MiniY := IniRead(iniPath, "Settings", "MiniY", "")
cfg.ChecklistDone := IniRead(iniPath, "Settings", "ChecklistDone", "0")
cfg.ActiveProfile := IniRead(iniPath, "Settings", "ActiveProfile", "Default")
LoadProfile(cfg.ActiveProfile)

themes := [
    {name: "Dark",    bg: "1B1D24", side: "15171D", field: "262935", text: "E6E6E6", muted: "9AA0AE", good: "5CE07A", warn: "FFD24A", bad: "FF5C5C"},
    {name: "Light",   bg: "F2F3F5", side: "E4E6EA", field: "FFFFFF", text: "1F2430", muted: "555C6B", good: "126B2D", warn: "7A4F00", bad: "B3261E"},
    {name: "Ocean",   bg: "0F2A3F", side: "0A1F30", field: "1A3A54", text: "E3F2FF", muted: "8FB3CC", good: "4FE3C1", warn: "FFD166", bad: "FF7A7A"},
    {name: "Forest",  bg: "16261A", side: "101C13", field: "22382A", text: "E8F3E6", muted: "99B39A", good: "8EE07A", warn: "F2C94C", bad: "F2755A"},
    {name: "Purple",  bg: "241B33", side: "1B1427", field: "34284A", text: "EFE7FF", muted: "A998C4", good: "C69CFF", warn: "FFD24A", bad: "FF6B8B"},
    {name: "Black",   bg: "0B0B0D", side: "000000", field: "1A1A1F", text: "EDEDED", muted: "9A9AA2", good: "4DD8FF", warn: "FFD24A", bad: "FF6060"},
    {name: "Slate",   bg: "232A33", side: "1B212A", field: "303A46", text: "E8EDF2", muted: "A3AEBB", good: "7CC4FF", warn: "FFCE6B", bad: "FF7B72"},
    {name: "Crimson", bg: "2A1418", side: "1F0E11", field: "3E1F25", text: "FBEAEC", muted: "C9A0A6", good: "FF8089", warn: "FFC857", bad: "FF9F6B"},
    {name: "Sunset",  bg: "2B1B12", side: "20130C", field: "3F291B", text: "FCEEDF", muted: "C9A990", good: "FFA552", warn: "FFE066", bad: "FF6F61"},
    {name: "Rose",    bg: "2D1826", side: "221220", field: "43243A", text: "FDE9F4", muted: "CBA0B9", good: "FF8FCB", warn: "FFD27A", bad: "FF7070"},
    {name: "Gold",    bg: "221E12", side: "19160D", field: "332D1B", text: "F7F0DA", muted: "B8AD8A", good: "F5C542", warn: "FF9F43", bad: "FF6B5E"},
    {name: "Mint",    bg: "EAF7F0", side: "D8EDE2", field: "FFFFFF", text: "15291F", muted: "466053", good: "0B6B4A", warn: "7A5200", bad: "AD2E24"},
    {name: "Sky",     bg: "EBF4FD", side: "D9E9F9", field: "FFFFFF", text: "14253A", muted: "465A73", good: "0A5AA6", warn: "7A5000", bad: "B02A20"},
    {name: "Sand",    bg: "F7F1E6", side: "ECE2CE", field: "FFFDF8", text: "2E2618", muted: "655A45", good: "8A4B08", warn: "755000", bad: "A8301F"},
    {name: "Blossom", bg: "FCEEF4", side: "F5DCE7", field: "FFFFFF", text: "351B2A", muted: "6F4A5D", good: "A3195B", warn: "7A5000", bad: "B02A20"}]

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
enterDuds := 0        ; of those, ones a click then got past, so they were real buttons
navMisses := 0        ; checks in a row where Roblox's navigation box never showed
navKey := "sc02B"     ; the key itself: \ on a US keyboard, # on a UK one
navImg := {w: 0, h: 0, dc: 0, bmp: 0, bits: 0}      ; picture of the bottom right corner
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
    interrupted: false, lineAt: 0, progressAt: 0, ignored: 0, gaps: 0, trace: [], strong: false,
    spoiled: false, samples: [], inputs: [[-100000, false]], center: 0, entered: false, slipped: false,
    slips: 0, outRun: 0, outAt: 0, track: 0, acc: 0, err: 0, fell: false, guesses: [], guessAt: 1,
    oxy: 0, oxx: 0, onMs: 0, offMs: 0, lastAt: 0, pStart: -1, pStartAt: 0, mark: 0, marks: [],
    speed: "", speedSeen: "", speedJob: 0, speedNext: 0, speedTries: 0, eta: "", etaAt: 0,
    home: "", moving: false, why: "", whyAt: 0, gapAt: 0, blind: []}
; what can be tuned: first step, smallest step, usual range, its switch and its name
tuneList := Map(
    "LeadMs", {first: 40, least: 10, low: 40, high: 300, key: "TuneLead", title: "Reel lead"},
    "FishLeadMs", {first: 30, least: 10, low: 0, high: 200, key: "TuneFish", title: "Fish prediction"},
    "HoverPx", {first: 4, least: 2, low: 0, high: 20, key: "TuneHover", title: "Hover zone"},
    "EdgePercent", {first: 30, least: 10, low: 0, high: 150, key: "TuneEdge", title: "End-of-track pinning"},
    "SmartTau", {first: 150, least: 50, low: 100, high: 600, key: "TuneSmart", title: "Smart look-ahead"},
    "SmartBrake", {first: 15, least: 5, low: 0, high: 60, key: "TuneSmart", title: "Smart braking"})
lrn := 0              ; what has been learned for the current rod profile
reelPlan := {test: 0, newSide: false, smart: false, lead: 110, fishLead: 40, hover: 6, edge: 80,
    tau: 300, brake: 10, gain: -1, fit: 0}     ; how the current reel is being played
speedImg := {w: 0, h: 0, dc: 0, bmp: 0, bits: 0}   ; the progress speed line
frame := {w: 0, h: 0, dc: 0, bmp: 0, bits: 0, screenW: 0, screenH: 0, lastLine: -1, fresh: false}    ; reel picture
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
graph := {win: 0, bars: [], values: [], label: 0, time: 0, strip: 0, every: 150, next: 0}
panel := 0
ui := {}
appeared := Map()     ; which of the see-through windows are showing
fades := Map()        ; windows that are fading in
; the perfect streak counter
combo := {win: 0, number: 0, gauge: 0, foot: 0, count: 0, best: 0, width: 0, height: 0, flashUntil: 0, shown: "",
    cheered: false}
; the perfect counter for the rod profile in use
rodBox := {win: 0, title: 0, number: 0, gauge: 0, foot: 0, edge: 0, width: 0, height: 0, shown: "", last: -1, rod: "",
    flashUntil: 0}
; the mini mode pill
pill := {win: 0, dot: 0, state: 0, caught: 0, streak: 0, note: 0, width: 0, height: 0, shown: ""}
; the confetti for a new streak record
confetti := {win: 0, bits: [], brushes: [], clear: 0, wide: 0, tall: 0, from: 0, at: 0}
confettiImg := {w: 0, h: 0, dc: 0, bmp: 0, bits: 0}
; how much the pause before recasting has been shortened for the current rod
waitTrim := {profile: "", trim: 0, reelTrim: 0, rest: 0, casts: 0, duds: 0, gaps: []}
themedWins := Map()   ; pop-ups waiting to be matched to the rest
; the animations behind the on-screen boxes, and in the side lists
fxState := {reeling: false, kind: "", from: 0, waiting: "", warned: "", noWash: false,
    washes: Map(), framed: Map(), edged: Map()}
glideState := {win: 0, spots: [], to: 0, start: 0, at: 0, from: 0, side: "", accent: ""}
growState := {bars: [], from: 0}
; auto-pause: on = paused by itself and waiting for you to be still
mouseWatch := {on: false, kind: "", at: 0, last: 0, settle: 0, retry: 0, refX: 0, refY: 0}
autoTest := 0
autoTestId := 0
rodCounts := {name: "", caught: 0, perfect: 0, streak: 0, best: 0}     ; all-time catches with the rod profile in use
trackImg := {w: 0, h: 0, dc: 0, bmp: 0, bits: 0}   ; the reel track in the live view, as it is drawn
; the activity log: lines are kept in two lists, so a warning isn't pushed out by catches
actLog := {n: 0, routine: [], notable: [], bite: 0, last: "", shown: -1, view: 0}
actWin := 0
actTable := 0
actOnly := 0
newsWin := 0
settingsWin := 0
preview := Map()      ; colours being tried but not saved yet
previewWin := 0       ; the example pop-up shown while trying one
book := 0             ; the pages, search list and colours of the settings window
settingsPage := 1
clickables := Map()   ; pieces of text that can be clicked
summaryWin := 0
helpWin := 0
checkWin := 0
testWin := 0
testText := 0
testReads := {}       ; what the self-test last read
dragging := 0         ; one of the macro's windows is being dragged
; the live view window, and the latest things the macro saw for it
live := {win: 0, lines: [], fish: -1, bar: -1, inside: false, at: 0, shakeAt: 0, shakeX: 0, shakeY: 0,
    rod: "", last: "", half: 0, painted: 0, canvas: 0, trail: [], way: 1, width: 0, height: 0}
; the earnings box: C$, levels, and how fast levels are going up
earn := {win: 0, rows: [], goals: [], goalsAt: 0, width: 0, height: 0}
boxes := Map()        ; outlines drawn by the self-test
chatting := false     ; the Roblox chat box is open
alarmOn := false      ; the problem alarm is repeating
myPid := ProcessExist()

A_TrayMenu.Add()
A_TrayMenu.Add("Settings", (*) => OpenSettings())
A_TrayMenu.Add("Stats and progress", (*) => ShowRecords(1))
A_TrayMenu.Add("Help", (*) => ShowHelp())
A_TrayMenu.Add("Checklist", (*) => ShowChecklist())
A_TrayMenu.Add("Self-test", (*) => StartSelfTest())
A_TrayMenu.Add("Live view on/off", (*) => ToggleLive())
A_TrayMenu.Add("Earnings box on/off", (*) => ToggleEarn())
A_TrayMenu.Add("Mini mode on/off", (*) => ToggleMini())
A_TrayMenu.Add("Rare catches this session", (*) => ShowRare(true))
A_TrayMenu.Add("Activity log", (*) => ShowActivity(true))
A_TrayMenu.Add("What's new", (*) => ShowNews("", true))

OnExit Cleanup
OnMessage 0x0201, PanelMouseDown    ; dragging the panel and live view
OnMessage 0x0231, DragStarted
OnMessage 0x0232, PanelMoved
OnMessage 0x0201, MenuClick        ; the page list and tick box words
OnMessage 0x0203, MenuClick
OnMessage 0x0202, ResultClicked    ; a line of the search results
RetireOldXp()
UpgradeHistory()
SeedRecords()
LoadLearning()
FreeMiniKey()
SetupHotkeys()
HotIf CanChat
Hotkey "~/", ChatOpened       ; the ~ lets the key still reach Roblox
HotIf
stateText := "Ready - press " PrettyKey(cfg.KeyStart)
BuildPanel()
BuildLive()
BuildEarn()
LoadStreak()
BuildStreak()
BuildRodBox()
BuildPill()
SetTimer UpdatePill, 250
SetTimer UpdateStreak, 200
SetTimer UpdateRodBox, 200
SetTimer PaintTrack, 50
SetTimer UpdatePanel, 500
SetTimer UpdateLive, 250
SetTimer UpdateEarn, 500
SetTimer FxTick, 33
SetTimer AutoWatch, 100
SetTimer ActWatch, 500
CheckSize()
if (backupMade != "")
    LogEvent("Backup", "Backup made before this version: " backupMade, true)
if (cfg.ChecklistDone != "1")
    ShowChecklist()
else if (whatsNewOn && cfg.WhatsNew)
    ShowNews(whatsNewFrom)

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
    SaveLearning()
    LoadProfile(name)
    IniWrite cfg.ActiveProfile, iniPath, "Settings", "ActiveProfile"
    LoadLearning()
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
    [cfg.KeyQuit, QuitContext(), QuitKey], [cfg.KeyMini, InGameOrMine, MiniKey]]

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
    problem := KeyProblem([cfg.KeyStart, cfg.KeyPause, cfg.KeyHelp, cfg.KeySettings, cfg.KeyQuit, cfg.KeyMini])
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

KeyLine() => PrettyKey(cfg.KeyStart) " start/end  " PrettyKey(cfg.KeyPause) " pause  " PrettyKey(cfg.KeyMini) " mini  "
    . PrettyKey(cfg.KeySettings) " settings  " PrettyKey(cfg.KeyHelp) " help  " PrettyKey(cfg.KeyQuit) " quit"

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
    stats := {caught: 0, perfect: 0, why: Map(), lastWhy: "", lost: 0, unsure: 0, recasts: 0, streak: 0, best: 0, failed: 0, activeMs: 0,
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
    ; how long each part of a catch takes
    stats.pace := {castMs: 0, castN: 0, biteMs: 0, biteN: 0, shakeMs: 0, shakeN: 0, finishMs: 0, finishN: 0,
        failMs: 0, failN: 0, saved: 0, shakeFrom: 0, firstAt: 0, endedAt: 0, afterReel: false, bites: []}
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
    answer := MsgBox("Reset all-time totals, personal bests, the top 15, Exp efficiency, perfect catch counts, the perfect streak and the totals for each rod?`n`nThis can't be undone. "
        . "Your history file and settings are kept.", "Reset totals", "YesNo Icon! Default2")
    if (answer != "Yes" || settingsWin != win)
        return
    if FileExist(totalsPath)
        FileDelete totalsPath
    IniWrite 1, totalsPath, "Best", "Seeded"      ; don't bring old bests back from the history file
    IniWrite 1, totalsPath, "XpFix", "Done"
    totalsBase := {}
    label.Value := TotalsText()
    LoadStreak()
    UpdateStreak()
    rodCounts.name := ""          ; the counts for each rod were cleared too
    rodBox.last := -1
    UpdateRodBox()
}

HistoryHeader() => "Date,Started,Ended,Rod profile,Minutes fishing,Caught,Lost,Unreadable,Catch rate %,"
    . "Catches per hour,Recasts,Best streak,Average reel s,Average bite wait s,Rod re-equips,"
    . "Auto-tune changes,Why it ended,Perfect catches,Perfect %,XP gained,C$ gained,Levels gained`r`n"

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
        stats.reequips, TuneText("; "), reason, stats.perfect,
        stats.caught ? Round(100 * stats.perfect / stats.caught) : "",
        stats.xpCatches ? Round(stats.xp) : "",
        (stats.money >= 0 && stats.moneyStart >= 0) ? stats.money - stats.moneyStart : "",
        (stats.level >= 0 && stats.levelStart >= 0) ? stats.level - stats.levelStart : ""]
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
    global running, paused, stopReason, warning, enterStreak, enterDuds, navMisses, blindCasts, rodSpot, rodMisses, totalsBase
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
    AutoReset()
    stopReason := ""
    warning := ""
    enterStreak := 0
    enterDuds := 0
    navMisses := 0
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
    LogEvent("Session", "Session started with the '" cfg.ActiveProfile "' profile", true)
    running := true
    SetTimer Run1, -1    ; run separately so the hotkeys still work
}

EndSession(reason) {
    global running, stopReason
    if !running
        return
    LogEvent("Session", "Session ended: " reason, true)
    stopReason := reason
    running := false
    Hold(false)
}

SetPaused(on) {
    global paused, warning
    if (!running || on = paused)
        return
    LogEvent("Pause", on ? "Paused" : "Resumed", true)
    paused := on
    mouseWatch.on := false
    if !on
        mouseWatch.settle := A_TickCount + 1500        ; the key you pressed isn't "you using it"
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
        if (!paused && !WinActive(Game)) {
            if (cfg.AutoPause && cfg.AutoAway)
                AutoPauseNow("away")         ; carries on by itself once you are still
            else
                SetPaused(true)          ; clicked away: pause
        }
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
        stats.pace.endedAt := 0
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
        PaceBegin()
        began := A_TickCount
        Cast()
        if reader.xpDue
            SnapXp(3)
        if reader.catchPending
            SnapCatch(3)
        Sleep cfg.SinkWaitMs
        if (cfg.AutoNav && cfg.ShakeMode = 1) {
            SetState("Checking navigation")
            KeepNavigation(true)
            if !Active()
                return
        }
        SetState("Shaking")
        PaceShaking(began)
        if !ShakePhase() {
            if !Active()
                return
            PaceBite(false, began)
            FailedCast()
            return
        }
        PaceBite(true, began)
        actLog.bite := A_TickCount - began
        stats.waitMs += A_TickCount - began
        stats.waitCount += 1
        rodMisses := 0
        if InStr(warning, "equipped")
            warning := ""
        NewReel()
    }
    stats.failed := 0
    SetState("Reeling")
    FxPause()            ; no animations while reeling
    ParkMouse()          ; so reeling clicks don't land on a menu button
    GraphShow()
    began := Millis()
    Reel1()
    GraphHide()
    FxResume()
    spent := Millis() - began
    if !Active() {
        reel.ms += spent
        reel.interrupted := true
        reel.spoiled := true       ; not a fair reel to judge a setting by
        return           ; paused or stopped mid-reel, so don't count it yet
    }
    reel.ms += Max(0, spent - ReelEndNow())
    XpEarly()            ; the "+xp" figure doesn't stay long, so picture it straight away
    CatchEarly()         ; and the catch message the same
    PaceEnd()
    Sleep RecastPause()
    if (ReelShowing() || FrameShowing()) {
        PaceEarly()      ; it was not over yet, so the reel wait is given back a little
        return           ; same reel still going, the next cycle carries on
    }
    if (cfg.DisconnectCheck && DisconnectScreen() != "") {
        reel.open := false
        return           ; cut off by a disconnect, so don't count it
    }
    FinishReel()
    stats.pace.afterReel := true
    if !cfg.AutoRecast
        EndSession("One reel finished")
}

; A cast that never reached a reel
FailedCast() {
    global warning
    stats.recasts += 1
    stats.failed += 1
    actLog.bite := 0
    LogEvent("No bite", "Cast with no bite or reel (" stats.failed " in a row)", true)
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
    NewLearningReel()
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
    LearnFromReel(caught)
    CheckGoals()
    FxFlash(caught ? "good" : "bad")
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
;  Learning. Each kind has its own switch (Learning tab), and everything learned
;  is kept for each rod profile in fisch_learning.ini.
;    - how the bar moves, used by "smart reeling"
;    - how the fish moves, so smart reeling aims the right distance ahead
;    - the reel settings, by trying a change on alternate reels
;    - how fast the progress bar fills, for the time-to-catch estimate
;  A change is only kept if it does better on your own reels. Perfect catches
;  (the fish never leaves the white bar) count for the most.
; ============================================================
FreshArm() => {n: 0, y: 0, x: 0, yy: 0, xx: 0, xy: 0, lost: 0, perfect: 0, inside: 0}

FreshLearning(owner) {
    fresh := {owner: owner, smartOn: 0, tau: 300, brake: 10, rest: 0, pause: 0, tired: 0, index: 0,
        kind: "", name: "", trial: 0, prior: 0, turn: 0, testId: 1, a: FreshArm(), b: FreshArm(),
        dirs: Map(), steps: Map(), fails: Map(), m: [], windows: 0, points: 0, fit: 0,
        fxy: 0, fxx: 0, gain: 0.7, eta: [0, 0, 0, 0, 0], fill: 0, drain: 0, share: 0.85, last: ""}
    for name, item in tuneList {
        fresh.dirs[name] := 1
        fresh.steps[name] := item.first
        fresh.fails[name] := 0
    }
    ; one set of sums for each build-up time and input delay tried
    Loop BarRamps().Length * BarDelays().Length
        fresh.m.Push([0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
    return fresh
}

; The bar's push builds up after each press or release. These are the build-up
; times and the delays before the game reacts that learning chooses between (ms).
BarRamps() => [150, 300, 450]
BarDelays() => [0, 15, 30, 50, 75]

; ---------- Saving and loading ----------
NumberList(values) {
    text := ""
    for value in values
        text .= (A_Index > 1 ? "," : "") Format("{:.10g}", value)
    return text
}

; Reads a saved list of numbers, or returns 0 if it isn't all there
ListNumbers(text, count) {
    parts := StrSplit(text, ",")
    if (parts.Length != count)
        return 0
    values := []
    for part in parts {
        if !IsNumber(part)
            return 0
        values.Push(Number(part))
    }
    return values
}

ArmList(arm) => [arm.n, arm.y, arm.x, arm.yy, arm.xx, arm.xy, arm.lost, arm.perfect, arm.inside]

ArmFrom(v) => {n: v[1], y: v[2], x: v[3], yy: v[4], xx: v[5], xy: v[6], lost: v[7], perfect: v[8], inside: v[9]}

SaveLearning() {
    tuning := ""
    for name in tuneList
        tuning .= (tuning = "" ? "" : ";") name ":" lrn.dirs[name] ":" lrn.steps[name] ":" lrn.fails[name]
    text := "Model=2`nState=" NumberList([lrn.smartOn, lrn.tau, lrn.brake, lrn.rest, lrn.pause, lrn.tired, lrn.index])
        . "`nTuning=" tuning
        . "`nTest=" lrn.kind "," lrn.name "," lrn.trial "," lrn.prior "," lrn.turn
        . "`nArmA=" NumberList(ArmList(lrn.a))
        . "`nArmB=" NumberList(ArmList(lrn.b))
        . "`nCounts=" NumberList([lrn.windows, lrn.points, lrn.fxy, lrn.fxx, lrn.gain])
        . "`nEta=" NumberList(lrn.eta)
        . "`nFill=" NumberList([lrn.fill, lrn.drain, lrn.share])
        . "`nLast=" lrn.last
    for sums in lrn.m
        text .= "`nBar" A_Index "=" NumberList(sums)
    try IniWrite text, learnPath, "Rod." lrn.owner
}

SavedText(owner, key) {
    text := ""
    try text := IniRead(learnPath, "Rod." owner, key, "")
    return text
}

LoadLearning() {
    global lrn
    owner := cfg.ActiveProfile
    lrn := FreshLearning(owner)
    ; versions before 4.02 learned the bar wrongly, so that part starts again
    current := SavedText(owner, "Model") = "2"
    if (v := ListNumbers(SavedText(owner, "State"), 7)) {
        if current {
            lrn.smartOn := v[1] ? 1 : 0
            lrn.tau := Max(100, Min(600, v[2]))
            lrn.brake := Max(0, Min(60, v[3]))
            lrn.rest := v[4]
        }
        lrn.pause := v[5]
        lrn.tired := v[6]
        lrn.index := v[7]
    }
    for item in StrSplit(SavedText(owner, "Tuning"), ";") {
        parts := StrSplit(item, ":")
        if (parts.Length != 4 || !tuneList.Has(parts[1]) || !IsNumber(parts[2]) || !IsNumber(parts[3])
            || !IsNumber(parts[4]))
            continue
        name := parts[1]
        lrn.dirs[name] := parts[2] < 0 ? -1 : 1
        lrn.steps[name] := Round(Max(tuneList[name].least, Min(tuneList[name].first, Number(parts[3]))))
        lrn.fails[name] := Number(parts[4])
    }
    if (v := ListNumbers(SavedText(owner, "Counts"), 5)) {
        if current {
            lrn.windows := v[1]
            lrn.points := v[2]
        }
        lrn.fxy := v[3]
        lrn.fxx := v[4]
        lrn.gain := Max(0, Min(1, v[5]))
    }
    if current {
        Loop lrn.m.Length {
            if (v := ListNumbers(SavedText(owner, "Bar" A_Index), 15))
                lrn.m[A_Index] := v
        }
    }
    if (v := ListNumbers(SavedText(owner, "Eta"), 5))
        lrn.eta := v
    if (v := ListNumbers(SavedText(owner, "Fill"), 3)) {
        lrn.fill := v[1]
        lrn.drain := v[2]
        lrn.share := Max(0.3, Min(1, v[3]))
    }
    lrn.last := current ? SavedText(owner, "Last") : ""
    ; a test that was part way through carries on
    parts := StrSplit(SavedText(owner, "Test"), ",")
    first := ListNumbers(SavedText(owner, "ArmA"), 9)
    second := ListNumbers(SavedText(owner, "ArmB"), 9)
    if (parts.Length = 5 && first && second && IsNumber(parts[3]) && IsNumber(parts[4]) && IsNumber(parts[5])
        && (current || (parts[1] = "param" && SubStr(parts[2], 1, 5) != "Smart"))
        && (parts[1] = "controller" || (parts[1] = "param" && tuneList.Has(parts[2])))) {
        lrn.kind := parts[1]
        lrn.name := parts[2]
        lrn.trial := Number(parts[3])
        lrn.prior := Number(parts[4])
        lrn.turn := Number(parts[5])
        lrn.a := ArmFrom(first)
        lrn.b := ArmFrom(second)
    }
    SolveBar()
}

ForgetLearning(profile) {
    global lrn
    try IniDelete learnPath, "Rod." profile
    if (lrn.owner = profile)
        lrn := FreshLearning(profile)
}

MoveLearning(old, name) {
    pairs := ""
    try pairs := IniRead(learnPath, "Rod." old)
    if (pairs != "") {
        try IniDelete learnPath, "Rod." old
        try IniWrite pairs, learnPath, "Rod." name
    }
    if (lrn.owner = old)
        lrn.owner := name
}

; ---------- Choosing how the next reel is played ----------
; Is what's been learned about the bar good enough to reel with?
SmartReady() {
    f := lrn.fit
    if (!cfg.LearnBar || !f || lrn.windows < 120)
        return false
    full := f.flat + f.build
    return full >= 0.3 && full <= 15 && Abs(f.pull) <= 0.4 * full && f.rms <= 0.008
}

UsingSmart() => lrn.smartOn && SmartReady()

TuneNames() {
    names := []
    choices := UsingSmart() ? ["SmartTau", "SmartBrake", "EdgePercent"]
        : ["LeadMs", "FishLeadMs", "HoverPx", "EdgePercent"]
    for name in choices {
        key := tuneList[name].key
        if cfg.%key%
            names.Push(name)
    }
    return names
}

TuneValue(name) {
    if (name = "SmartTau")
        return lrn.tau
    if (name = "SmartBrake")
        return lrn.brake
    return cfg.%name%
}

SetTuneValue(name, amount) {
    if (name = "SmartTau")
        lrn.tau := amount
    else if (name = "SmartBrake")
        lrn.brake := amount
    else {
        cfg.%name% := amount
        SaveKey(name, amount)
    }
}

StartTest(kind) {
    lrn.kind := kind
    lrn.testId += 1
    lrn.turn := 0
    lrn.a := FreshArm()
    lrn.b := FreshArm()
}

NextTuneTest() {
    names := TuneNames()
    if !names.Length
        return
    name := names[Mod(lrn.index, names.Length) + 1]
    item := tuneList[name]
    current := TuneValue(name)
    ; stay within the usual range, stretched to include a value you've set outside it
    lowest := Min(item.low, current)
    highest := Max(item.high, current)
    trial := current + lrn.dirs[name] * lrn.steps[name]
    if (trial < lowest || trial > highest) {
        lrn.dirs[name] := -lrn.dirs[name]
        trial := current + lrn.dirs[name] * lrn.steps[name]
    }
    lrn.name := name
    lrn.prior := current
    lrn.trial := Max(lowest, Min(highest, trial))
    StartTest("param")
}

; Tests alternate old, new, new, old, so both sides see the same mix of fish
PlanReel() {
    global reelPlan
    if (lrn.kind = "param") {
        wanted := false
        for name in TuneNames() {
            if (name = lrn.name)
                wanted := true
        }
        if (!wanted || TuneValue(lrn.name) != lrn.prior)
            lrn.kind := ""               ; switched off, or you changed the value yourself
    }
    if (lrn.kind = "controller" && !SmartReady())
        lrn.kind := ""
    if (lrn.kind != "controller" && SmartReady() && lrn.rest <= 0)
        StartTest("controller")
    if (lrn.kind = "" && lrn.pause <= 0)
        NextTuneTest()
    newSide := lrn.kind != "" && (Mod(lrn.turn, 4) = 1 || Mod(lrn.turn, 4) = 2)
    smart := UsingSmart() ? true : false
    plan := {test: lrn.kind = "" ? 0 : lrn.testId, newSide: newSide, smart: false, lead: cfg.LeadMs,
        fishLead: cfg.FishLeadMs, hover: cfg.HoverPx, edge: cfg.EdgePercent, tau: lrn.tau, brake: lrn.brake,
        gain: cfg.LearnFish ? lrn.gain : -1, fit: 0}
    if (newSide && lrn.kind = "controller")
        smart := !smart
    else if newSide {
        switch lrn.name {
            case "LeadMs": plan.lead := lrn.trial
            case "FishLeadMs": plan.fishLead := lrn.trial
            case "HoverPx": plan.hover := lrn.trial
            case "EdgePercent": plan.edge := lrn.trial
            case "SmartTau": plan.tau := lrn.trial
            case "SmartBrake": plan.brake := lrn.trial
        }
    }
    if (smart && SmartReady()) {
        plan.smart := true
        plan.fit := lrn.fit
    }
    reelPlan := plan
}

; ---------- While reeling ----------
NewLearningReel() {
    PlanReel()
    reel.spoiled := false
    reel.samples := []
    reel.inputs := [[-100000, false]]
    reel.center := 0
    reel.entered := false
    reel.slipped := false
    reel.slips := 0
    reel.why := ""
    reel.whyAt := 0
    reel.gapAt := 0
    reel.blind := []
    reel.outRun := 0
    reel.outAt := 0
    reel.track := 0
    reel.acc := 0
    reel.err := 0
    reel.home := ""
    reel.moving := false
    reel.fell := false
    reel.guesses := []
    reel.guessAt := 1
    reel.oxy := 0
    reel.oxx := 0
    reel.onMs := 0
    reel.offMs := 0
    reel.lastAt := 0
    reel.pStart := -1
    reel.pStartAt := 0
    reel.mark := 0
    reel.marks := []
    reel.speed := ""
    reel.speedSeen := ""
    reel.speedJob := 0
    reel.speedNext := 0
    reel.speedTries := 0
    reel.eta := ""
    reel.etaAt := 0
}

; Notes whether the fish is in the bar. "off" is how far the fish is from its middle,
; counted in half bar widths.
NoteReel(now, seen, inside, off) {
    gap := reel.lastAt ? Min(100, now - reel.lastAt) : 0
    reel.lastAt := now
    reel.center += Max(0, 1 - off / 1.5)      ; how close it stayed, even when just outside
    if inside {
        reel.onMs += gap
        reel.entered := true
        reel.slipped := false
        reel.outRun := 0
        reel.outAt := 0
        return
    }
    reel.offMs += gap
    if !reel.outAt
        reel.outAt := now
    ; A brown bar means the fish has left it. A bar that can't be seen at all
    ; takes longer to count, as that may only be a bad picture.
    reel.outRun += seen ? 1 : 0.4
    if (reel.entered && !reel.slipped && reel.outRun >= 2 && reel.progress < 0.97) {
        reel.slipped := true
        reel.slips += 1
        if (reel.why = "") {
            ; the first slip is the one that counts. After a pause, the pause is to blame.
            reel.why := reel.spoiled ? "paused" : SlipReason(reel.samples, now, reel.gapAt, seen)
            reel.whyAt := now
        }
    }
    if (reelPlan.smart && now - reel.outAt > 2500)
        reel.fell := true          ; smart reeling has lost it: your settings take over
}

; A moment when the fish line or the bar couldn't be seen. "bar" is where the bar
; was as a part of the track, or -1.
NoteBlind(now, what, bar) {
    if (reel.blind.Length < 600)
        reel.blind.Push([now, what, bar, holding])
}

NoteInput(now) {
    if (holding != reel.inputs[reel.inputs.Length][2])
        reel.inputs.Push([now, holding])
}

; Where the bar will be at a later time ("target"), given what has been pressed and
; when. After a press or release the push starts small and builds up.
BarAhead(p, v, since, target, half, &pOut, &vOut) {
    f := reelPlan.fit
    inputs := reel.inputs
    k := inputs.Length
    while (k > 1 && inputs[k][1] + f.latency > since)
        k -= 1
    t := since
    while (t < target - 0.01) {
        while (k < inputs.Length && inputs[k + 1][1] + f.latency <= t)
            k += 1
        step := Min(8, target - t)
        if (k < inputs.Length && inputs[k + 1][1] + f.latency < t + step)
            step := Max(0.5, inputs[k + 1][1] + f.latency - t)
        dt := step / 1000
        age := Max(0, t + step / 2 - inputs[k][1] - f.latency)
        push := f.flat + f.build * Min(1, age / f.ramp)
        push := (inputs[k][2] ? push : -push) - f.pull - f.drag * v
        p += v * dt + push * dt * dt / 2
        v += push * dt
        if (p < half) {
            p := half
            v := Max(0, v)
        } else if (p > 1 - half) {
            p := 1 - half
            v := Min(0, v)
        }
        t += step
    }
    pOut := p
    vOut := v
}

; Smart reeling looks ahead at these times (ms)
PlanTimes() => [50, 120, 200, 300, 420]

; What a few ways of pressing would add to the bar's travel: carry on with the
; button as it is for a while (it has been that way for "bucket" x 25 ms), then
; swap it for a while, then leave the bar to glide. Worked out once and kept.
PlanTable(f, bucket) {
    if f.tables.Has(bucket)
        return f.tables[bucket]
    table := []
    for onward in [16, 60, 130, 260] {
        for back in [0, 70, 170] {
            place := 0
            speed := 0
            t := 0
            row := []
            for target in PlanTimes() {
                while (t < target) {
                    step := Min(8, target - t)
                    if (t < onward) {
                        step := Min(step, onward - t)
                        push := f.flat + f.build * Min(1, (bucket * 25 + t + step / 2) / f.ramp)
                    } else if (t < onward + back) {
                        step := Min(step, onward + back - t)
                        push := -(f.flat + f.build * Min(1, (t - onward + step / 2) / f.ramp))
                    } else
                        push := 0
                    push -= f.drag * speed
                    dt := step / 1000
                    place += speed * dt + push * dt * dt / 2
                    speed += push * dt
                    t += step
                }
                row.Push(place)
            }
            row.Push(speed)
            table.Push(row)
        }
    }
    f.tables[bucket] := table
    return table
}

; The lowest cost among those ways of pressing: how far the bar would be from the
; fish along the way (much worse near the edge of the bar), plus arriving fast
BestPlan(table, way, glide, goals, endSpeed, half, weight) {
    best := 1.0e30
    for row in table {
        cost := 0
        Loop 5 {
            spot := glide[A_Index] + way * row[A_Index]
            spot := spot < half ? half : spot > 1 - half ? 1 - half : spot
            off := Abs(spot - goals[A_Index]) / half
            cost += off * off
            if (off > 0.7)
                cost += 4 * (off - 0.7) * (off - 0.7)
        }
        speed := (endSpeed + way * row[6]) / half
        cost += weight * speed * speed
        if (cost < best)
            best := cost
    }
    return best
}

; Smart reeling: should the button be held now? Positions are fractions of the
; track, fishV and barV are per millisecond.
SmartHold(now, x, half, fishAt, fishV, barV, blind := false) {
    f := reelPlan.fit
    ; the game holds the bar still for a moment as each reel opens
    if (reel.home = "")
        reel.home := x
    if (Abs(x - reel.home) > 0.004)
        reel.moving := true
    ; keep a running estimate of the bar: predict from the presses, correct from the picture
    est := reel.track
    if (!est || !reel.moving || now - est.t > 150) {
        est := {p: x, v: reel.moving ? barV * 1000 : 0, t: now, born: now}
        reel.track := est
    } else {
        BarAhead(est.p, est.v, est.t, now, half, &p, &v)
        miss := x - p
        reel.err := reel.err * 0.95 + Min(0.1, Abs(miss)) * 0.05
        if (reel.err > 0.018 && now - est.born > 800)
            reel.fell := true             ; the bar isn't moving as learned
        if (Abs(miss) > 0.05) {
            est.p := x                    ; something sudden, such as a bounce
            est.v := barV * 1000
        } else {
            est.p := p + 0.4 * miss
            est.v := v + 0.12 * miss / (Max(8, now - est.t) / 1000)
        }
        est.t := now
    }
    ; where the bar will be by the time a press made now takes effect
    BarAhead(est.p, est.v, now, now + f.latency, half, &p, &v)
    gain := reelPlan.gain
    if (gain >= 0) {
        if !blind {
            ; score the earlier guesses about THIS fish as their time comes up
            reel.guesses.Push([now, fishAt, fishV])
            while (reel.guessAt <= reel.guesses.Length && now - reel.guesses[reel.guessAt][1] >= 150) {
                old := reel.guesses[reel.guessAt]
                reel.guessAt += 1
                if (now - old[1] <= 220) {
                    guess := old[3] * (now - old[1])
                    reel.oxy := reel.oxy * 0.99 + (fishAt - old[2]) * guess
                    reel.oxx := reel.oxx * 0.99 + guess * guess
                }
            }
        }
        gain := Max(0, Min(1, (reelPlan.gain * 0.004 + reel.oxy) / (0.004 + reel.oxx)))
    }
    ; where the fish should be at each of those times, and where the bar would
    ; glide to if nothing pushed it
    carried := reelPlan.tau
    goals := []
    glide := []
    for ahead in PlanTimes() {
        later := ahead + f.latency
        carry := gain >= 0 ? gain * carried * (1 - Exp(-later / carried)) : Min(later, reelPlan.fishLead)
        goals.Push(Max(half, Min(1 - half, fishAt + fishV * carry)))
        s := ahead / 1000
        travel := f.drag > 0.01 ? (1 - Exp(-f.drag * s)) / f.drag : s
        glide.Push(p + v * travel - f.pull * s * s / 2)
    }
    endSpeed := v * Exp(-f.drag * s) - f.pull * s
    ; compare keeping the button as it is with swapping it now
    last := reel.inputs[reel.inputs.Length]
    down := last[2] ? true : false
    bucket := Round(Max(0, Min(f.ramp, now - last[1])) / 25)
    weight := reelPlan.brake / 1000
    keep := BestPlan(PlanTable(f, bucket), down ? 1 : -1, glide, goals, endSpeed, half, weight)
    swap := BestPlan(PlanTable(f, 0), down ? -1 : 1, glide, goals, endSpeed, half, weight)
    return keep <= swap ? down : !down
}

; ---------- After each reel ----------
LearnFromReel(caught) {
    perfect := (caught && reel.entered && !reel.slips && !reel.spoiled) ? 1 : 0
    if perfect
        stats.perfect += 1
    NotePerfect(caught, perfect)
    NoteStreak(perfect)
    NoteRodStreak(perfect)
    LogCatch(caught, perfect)
    if (reel.frames < 15)
        return
    if !reel.spoiled {
        inside := reel.inside / reel.frames
        score := 0.25 * perfect + 0.25 * inside + 0.4 * reel.center / reel.frames + (caught ? 0.1 : 0)
        JudgeReel(caught, perfect, inside, score, FishLiveliness(reel.samples))
    }
    if cfg.LearnBar
        LearnBarFrom(reel.samples, reel.inputs)
    if cfg.LearnFish
        LearnFishFrom(reel.samples)
    if cfg.CatchEta
        LearnEta()
    if cfg.RecordReels
        SaveRecording(caught, perfect)
    SaveLearning()
}

; How big the fish's jumps were next to the width of the bar, from where it was
; every tenth of a second. Used so that a wild fish isn't blamed on a setting.
FishLiveliness(samples) {
    count := samples.Length
    if (count < 2)
        return 0
    width := 0
    for row in samples
        width += row[3]
    margin := 0.7 * width / count       ; 0.7 of half the bar
    places := []
    i := 1
    t := samples[1][1]
    while (t <= samples[count][1]) {
        while (i < count - 1 && samples[i + 1][1] < t)
            i += 1
        a := samples[i]
        b := samples[i + 1]
        part := b[1] > a[1] ? Max(0, Min(1, (t - a[1]) / (b[1] - a[1]))) : 1
        places.Push(a[4] + (b[4] - a[4]) * part)
        t += 100
    }
    if (places.Length < 4)
        return 0
    total := 0
    Loop places.Length - 3
        total += Max(0, Abs(places[A_Index + 3] - places[A_Index]) - margin)
    return Sqrt(total / (places.Length - 3))
}

AddToArm(arm, score, lively, caught, perfect, inside) {
    arm.n += 1
    arm.y += score
    arm.x += lively
    arm.yy += score * score
    arm.xx += lively * lively
    arm.xy += lively * score
    arm.lost += caught ? 0 : 1
    arm.perfect += perfect
    arm.inside += inside
}

; "" = carry on testing, "yes" = the new side is better, "no" = keep the old.
; Scores are first evened out for how lively each side's fish happened to be.
Verdict(a, b, least, most, forController) {
    ; losing clearly more fish: stop at once (a few either way is just luck)
    if (forController && b.lost - a.lost >= 4 && b.lost - a.lost > 2 * Sqrt(a.lost + b.lost))
        return "no"
    if (a.n < least || b.n < least)
        return ""
    syy := a.yy - a.y * a.y / a.n + b.yy - b.y * b.y / b.n
    sxx := a.xx - a.x * a.x / a.n + b.xx - b.x * b.x / b.n
    sxy := a.xy - a.x * a.y / a.n + b.xy - b.x * b.y / b.n
    slope := sxx > 1.0e-9 ? sxy / sxx : 0
    gap := b.x / b.n - a.x / a.n
    better := b.y / b.n - a.y / a.n - slope * gap
    noise := Max(0.004, (syy - slope * sxy) / Max(1, a.n + b.n - 3))
    doubt := Sqrt(noise * (1 / a.n + 1 / b.n + (sxx > 1.0e-9 ? gap * gap / sxx : 0)))
    if (better > 2.5 * doubt && better > 0.01)
        return "yes"
    if (better < -1.5 * doubt)
        return "no"
    if (a.n >= most && b.n >= most) {
        if forController
            return better > Max(0.005, 0.5 * doubt) ? "yes" : "no"
        return better > Max(0.008, 1.6 * doubt) ? "yes" : "no"
    }
    return ""
}

JudgeReel(caught, perfect, inside, score, lively) {
    if (lrn.rest > 0)
        lrn.rest -= 1
    if (lrn.pause > 0)
        lrn.pause -= 1
    if (lrn.kind = "" || reelPlan.test != lrn.testId)
        return
    AddToArm(reelPlan.newSide ? lrn.b : lrn.a, score, lively, caught, perfect, inside)
    lrn.turn += 1
    forController := lrn.kind = "controller"
    least := forController ? 12 : Max(3, Min(8, cfg.TestReels))
    most := forController ? 50 : Max(least, cfg.TestReels)
    answer := Verdict(lrn.a, lrn.b, least, most, forController)
    if (answer = "")
        return
    if forController {
        smartSide := lrn.smartOn ? lrn.a : lrn.b
        plainSide := lrn.smartOn ? lrn.b : lrn.a
        lrn.last := "Last comparison: smart reeling " SideText(smartSide) ", your settings " SideText(plainSide)
        if (answer = "yes") {
            was := lrn.smartOn
            lrn.smartOn := was ? 0 : 1
            LogChange("Smart", was, lrn.smartOn)
        }
        lrn.rest := lrn.smartOn ? 300 : 150      ; check again later
        lrn.index := 0
    } else {
        stats.tuneTried += 1
        name := lrn.name
        if (answer = "yes") {
            SetTuneValue(name, lrn.trial)
            LogChange(name, lrn.prior, lrn.trial)
            lrn.fails[name] := 0
            lrn.tired := 0
        } else {
            lrn.dirs[name] := -lrn.dirs[name]
            lrn.fails[name] += 1
            if (lrn.steps[name] <= tuneList[name].least)
                lrn.tired += 1
            if (lrn.fails[name] >= 2) {
                lrn.fails[name] := 0
                lrn.steps[name] := Max(tuneList[name].least, lrn.steps[name] // 2)
            }
            lrn.index += 1
            if (lrn.tired >= 6) {        ; nothing left to gain for now, so stop testing a while
                lrn.tired := 0
                lrn.pause := 100
                for key, item in tuneList
                    lrn.steps[key] := item.first
            }
        }
    }
    lrn.kind := ""
}

SideText(arm) {
    if !arm.n
        return "-"
    return Round(100 * arm.perfect / arm.n) "% perfect (" arm.n " reels)"
}

; Teaches how the bar moves, from short stretches of the reel just finished.
; samples: time, bar, half its width, fish, fish speed.  inputs: time, held.
LearnBarFrom(samples, inputs) {
    for sums in lrn.m {
        Loop sums.Length
            sums[A_Index] *= 0.97         ; old evidence slowly fades
    }
    lrn.windows *= 0.97
    lrn.points *= 0.97
    count := samples.Length
    if !count
        return
    ; leave out the start and end of the reel, where the game holds the bar still
    start := 1
    while (start < count && Abs(samples[start][2] - samples[1][2]) <= 0.004)
        start += 1
    finish := count
    while (finish > start && Abs(samples[finish - 1][2] - samples[count][2]) <= 0.0001)
        finish -= 1
    stride := Max(150, (samples[finish][1] - samples[start][1]) / 80)    ; at most 80 stretches
    while (start <= finish) {
        began := samples[start][1]
        chosenRows := [samples[start]]
        newest := samples[start]
        good := true
        i := start + 1
        while (i <= finish && samples[i][1] - began <= 350) {
            row := samples[i]
            if (row[1] - samples[i - 1][1] > 60) {
                good := false             ; a hole in the readings
                break
            }
            if (row[1] - newest[1] >= 12) {
                chosenRows.Push(row)
                newest := row
            }
            i += 1
        }
        if (good && chosenRows.Length >= 8 && newest[1] - began >= 245) {
            for row in chosenRows {
                if (row[2] - row[3] <= 0.012 || row[2] + row[3] >= 0.988)
                    good := false         ; touching an end, where it bounces
            }
            if good
                LearnWindow(chosenRows, inputs)
        }
        i := start + 1
        while (i <= finish && samples[i][1] - began < stride)
            i += 1
        start := i
    }
    SolveBar()
}

; What is left of a column after taking away its best straight line against time
Straighten(column, centred, spread) {
    total := 0
    cross := 0
    for amount in column {
        total += amount
        cross += centred[A_Index] * amount
    }
    mean := total / column.Length
    slope := cross / spread
    out := []
    for amount in column
        out.Push(amount - mean - slope * centred[A_Index])
    return out
}

; For each reading, adds up twice what the button did "delay" ms earlier (+1 down,
; -1 up): once as a plain push, and once as a push that grows from nothing to full
; over "ramp" ms after every press or release
PushCurves(rows, inputs, delay, ramp, &plain, &built) {
    began := rows[1][1]
    low := 1
    high := inputs.Length
    while (low < high) {                  ; the last press in effect when the stretch began
        middle := (low + high + 1) // 2
        if (inputs[middle][1] + delay <= began)
            low := middle
        else
            high := middle - 1
    }
    way := inputs[low][2] ? 1 : -1
    changed := inputs[low][1] + delay
    k := low + 1
    now := began
    speed1 := 0
    place1 := 0
    speed2 := 0
    place2 := 0
    plain := []
    built := []
    for row in rows {
        t := row[1]
        while true {
            stop := t
            if (k <= inputs.Length && inputs[k][1] + delay < stop)
                stop := Max(now, inputs[k][1] + delay)
            age := now - changed
            rise := 0
            share := way
            if (age < ramp - 0.001) {
                stop := Min(stop, changed + ramp)
                share := way * age / ramp
                rise := way * 1000 / ramp
            }
            dt := (stop - now) / 1000
            place1 += speed1 * dt + way * dt * dt / 2
            speed1 += way * dt
            place2 += speed2 * dt + share * dt * dt / 2 + rise * dt * dt * dt / 6
            speed2 += share * dt + rise * dt * dt / 2
            now := stop
            if (k <= inputs.Length && inputs[k][1] + delay <= now) {
                way := inputs[k][2] ? 1 : -1
                changed := inputs[k][1] + delay
                k += 1
            } else if (now >= t)
                break
        }
        plain.Push(place1)
        built.Push(place2)
    }
}

; Fits position = start + speed*time + the two pushes - pull*time^2/2 - drag*area
LearnWindow(rows, inputs) {
    count := rows.Length
    began := rows[1][1]
    x0 := rows[1][2]
    times := []
    moved := []
    bend := []
    area := []
    total := 0
    mean := 0
    for row in rows {
        at := (row[1] - began) / 1000
        times.Push(at)
        moved.Push(row[2] - x0)
        bend.Push(-at * at / 2)
        if (A_Index > 1)
            total -= (moved[A_Index] + moved[A_Index - 1]) / 2 * (at - times[A_Index - 1])
        area.Push(total)
        mean += at
    }
    mean /= count
    spread := 0
    centred := []
    for at in times {
        centred.Push(at - mean)
        spread += (at - mean) * (at - mean)
    }
    pullPart := Straighten(bend, centred, spread)
    dragPart := Straighten(area, centred, spread)
    movedPart := Straighten(moved, centred, spread)
    which := 0
    for ramp in BarRamps() {
        for delay in BarDelays() {
            which += 1
            sums := lrn.m[which]
            PushCurves(rows, inputs, delay, ramp, &plain, &built)
            parts := [Straighten(plain, centred, spread), Straighten(built, centred, spread),
                pullPart, dragPart, movedPart]
            slot := 0
            first := 0
            for one in parts {
                first += 1
                second := first
                while (second <= 5) {
                    other := parts[second]
                    total := 0
                    for amount in one
                        total += amount * other[A_Index]
                    slot += 1
                    sums[slot] += total
                    second += 1
                }
            }
        }
    }
    lrn.windows += 1
    lrn.points += count
}

; Solves the least-squares sums for the chosen parts only (the others are zero).
; Returns the four amounts, or 0 if the readings can't separate them.
SolveParts(table, chosen) {
    size := chosen.Length
    work := []
    for a in chosen {
        line := []
        for b in chosen
            line.Push(table[a][b])
        line.Push(table[a][5])
        work.Push(line)
    }
    Loop size {
        col := A_Index
        pivot := work[col][col]
        if (Abs(pivot) <= 1.0e-7 * Abs(table[chosen[col]][chosen[col]]) + 1.0e-14)
            return 0
        row := col + 1
        while (row <= size) {
            share := work[row][col] / pivot
            j := col
            while (j <= size + 1) {
                work[row][j] -= share * work[col][j]
                j += 1
            }
            row += 1
        }
    }
    found := [0, 0, 0, 0]
    row := size
    while (row >= 1) {
        total := work[row][size + 1]
        j := row + 1
        while (j <= size) {
            total -= work[row][j] * found[chosen[j]]
            j += 1
        }
        found[chosen[row]] := total / work[row][row]
        row -= 1
    }
    return found
}

; Picks the build-up time and input delay that explain the readings best
SolveBar() {
    best := 0
    which := 0
    for ramp in BarRamps() {
        for delay in BarDelays() {
            which += 1
            sums := lrn.m[which]
            table := [[0, 0, 0, 0, 0], [0, 0, 0, 0, 0], [0, 0, 0, 0, 0], [0, 0, 0, 0, 0], [0, 0, 0, 0, 0]]
            slot := 0
            first := 1
            while (first <= 5) {
                second := first
                while (second <= 5) {
                    slot += 1
                    table[first][second] := sums[slot]
                    table[second][first] := sums[slot]
                    second += 1
                }
                first += 1
            }
            ; neither push can be backwards, and drag can only slow the bar
            chosen := [1, 2, 3, 4]
            found := 0
            while chosen.Length {
                found := SolveParts(table, chosen)
                if !found
                    drop := chosen.Length         ; can't tell them apart: use fewer
                else if (found[1] < 0)
                    drop := 1
                else if (found[2] < 0)
                    drop := 2
                else if (found[4] < 0 || found[4] > 8)
                    drop := 4
                else
                    break
                if found {
                    for part in chosen {
                        if (part = drop)
                            drop := -A_Index
                    }
                    drop := -drop
                }
                chosen.RemoveAt(drop)
                found := 0
            }
            if !found
                continue
            unexplained := table[5][5]
            Loop 4
                unexplained -= found[A_Index] * table[A_Index][5]
            if (!best || unexplained < best.left)
                best := {left: unexplained, latency: delay, ramp: ramp, flat: found[1], build: found[2],
                    pull: found[3], drag: found[4], tables: Map()}
        }
    }
    if (best && lrn.points > 0) {
        best.rms := Sqrt(Max(0, best.left) / lrn.points)
        lrn.fit := best
    } else
        lrn.fit := 0
}

; How much of the fish's current speed carries on over the next 150 ms
LearnFishFrom(samples) {
    lrn.fxy *= 0.97
    lrn.fxx *= 0.97
    count := samples.Length
    i := 1
    j := 1
    while (i <= count) {
        t := samples[i][1]
        while (j <= count && samples[j][1] < t + 150)
            j += 1
        if (j > count)
            break
        later := samples[j][1] - t
        if (later <= 220) {
            guess := samples[i][5] * later
            lrn.fxy += (samples[j][4] - samples[i][4]) * guess
            lrn.fxx += guess * guess
        }
        i += 3
    }
    if (lrn.fxx > 0.02)
        lrn.gain := Max(0, Min(1, lrn.fxy / lrn.fxx))
}

; ============================================================
;  Perfect catches: why they are lost, and how the rate changes
; ============================================================
; Each reason: id, how the report says it, and the short form for the panel
WhyList() => [["jump", "The fish jumped", "fish jumped"],
    ["start", "In the first 2 seconds", "start of the reel"],
    ["edge", "At the end of the track", "end of the track"],
    ["swing", "The bar swung past it", "bar swung past"],
    ["behind", "The bar couldn't keep up", "bar too slow"],
    ["reading", "The screen couldn't be read", "screen not read"],
    ["never", "Never got onto the fish", "never on the fish"],
    ["paused", "The reel was paused or interrupted", "paused"]]

WhyShort(id) {
    for item in WhyList() {
        if (item[1] = id)
            return item[3]
    }
    return "-"
}

; Works out why the fish has just left the bar. Each sample is
; [time, bar middle, half bar width, fish, fish speed], with positions as parts of the track.
SlipReason(samples, now, gapAt, seen) {
    count := samples.Length
    if (!count || now - samples[count][1] > 400 || (gapAt && now - gapAt < 300))
        return "reading"
    newest := samples[count]
    half := newest[3]
    ; the bar vanished while the fish was well inside it, so it can't be trusted
    if (!seen && Abs(newest[4] - newest[2]) < half * 0.7)
        return "reading"
    ; compare with how things were 0.3 seconds earlier
    i := count
    while (i > 1 && newest[1] - samples[i - 1][1] <= 300)
        i -= 1
    old := samples[i]
    if (Abs(newest[4] - old[4]) > half * 0.75)      ; far enough to get clean out of the bar
        return "jump"
    if (now - samples[1][1] < 2000)
        return "start"
    if (newest[4] < half || newest[4] > 1 - half)
        return "edge"
    ; which of the two did more of the moving apart: the bar or the fish?
    side := newest[4] >= newest[2] ? 1 : -1
    fishPart := side * (newest[4] - old[4])
    barPart := -side * (newest[2] - old[2])
    return barPart > fishPart ? "swing" : "behind"
}

; The perfect catch counts for each rod are kept in the totals file
ReadCount(section, key) {
    value := "0"
    try value := IniRead(totalsPath, section, key, "0")
    return IsNumber(value) ? Number(value) : 0
}

AddCount(section, key) {
    try IniWrite ReadCount(section, key) + 1, totalsPath, section, key
}

; Called once for every finished reel
NotePerfect(caught, perfect) {
    if !caught
        return
    section := "Perfect." cfg.ActiveProfile
    tally := RodTally()          ; read first, so the counts below aren't added twice
    AddCount(section, "Caught")
    tally.caught += 1
    if perfect {
        AddCount(section, "Perfect")
        tally.perfect += 1
        return
    }
    why := reel.why != "" ? reel.why : reel.spoiled ? "paused" : !reel.entered ? "never" : "reading"
    stats.why[why] := (stats.why.Has(why) ? stats.why[why] : 0) + 1
    stats.lastWhy := why
    AddCount(section, why)
}

; A renamed profile takes its counts with it
MovePerfect(old, name) {
    if !FileExist(totalsPath)
        return
    keys := ["Caught", "Perfect"]
    for item in WhyList()
        keys.Push(item[1])
    counts := []
    for key in keys
        counts.Push(ReadCount("Perfect." old, key))
    oldStreak := ReadCount("Perfect." old, "StreakNow")
    oldBest := ReadCount("Perfect." old, "StreakBest")
    try IniDelete totalsPath, "Perfect." old
    for index, key in keys {
        total := counts[index] + ReadCount("Perfect." name, key)
        if total
            try IniWrite total, totalsPath, "Perfect." name, key
    }
    streak := Max(oldStreak, ReadCount("Perfect." name, "StreakNow"))      ; the longer one if two profiles are joined
    best := Max(oldBest, ReadCount("Perfect." name, "StreakBest"))
    if streak
        try IniWrite streak, totalsPath, "Perfect." name, "StreakNow"
    if best
        try IniWrite best, totalsPath, "Perfect." name, "StreakBest"
    rodCounts.name := ""          ; read again from the file
}

; The reasons as lines of text, most common first
ReasonLines(counts) {
    text := ""
    used := Map()
    Loop WhyList().Length {
        most := 0
        pick := 0
        for item in WhyList() {
            id := item[1]
            n := counts.Has(id) ? counts[id] : 0
            if (n > most && !used.Has(id)) {
                most := n
                pick := item
            }
        }
        if !pick
            break
        used[pick[1]] := true
        text .= "`n  " pick[2] ":  " most
    }
    return text
}

; The commonest reason this session, for the summary
MainReason() {
    most := 0
    words := ""
    for item in WhyList() {
        n := stats.why.Has(item[1]) ? stats.why[item[1]] : 0
        if (n > most) {
            most := n
            words := item[3] " (" n ")"
        }
    }
    return words
}

PercentOf(part, whole) => whole ? Round(100 * part / whole) : 0

; The sessions in the history file that have a perfect count (4.05 onwards), oldest first
HistorySessions() {
    sessions := []
    if !FileExist(historyPath)
        return sessions
    try {
        Loop Read historyPath {
            fields := []
            Loop Parse A_LoopReadLine, "CSV"
                fields.Push(A_LoopField)
            if (fields.Length < 19 || !IsNumber(fields[6]) || !IsNumber(fields[18]))
                continue
            if (fields[6] < 5)
                continue          ; too few catches to say much
            sessions.Push({date: fields[1], rod: fields[4], caught: Number(fields[6]), perfect: Number(fields[18])})
        }
    }
    return sessions
}

; How the perfect rate has moved. Returns the words and the heights for the little chart.
PerfectTrend(sessions, rod) {
    mine := []
    for session in sessions {
        if (session.rod = rod)
            mine.Push(session)
    }
    whose := rod
    if !mine.Length {
        mine := sessions
        whose := "all rods"
    }
    bars := []
    if !mine.Length
        return {text: "Over time`nNothing yet. A session with 5 or more catches is added when it ends.", bars: bars}
    Loop mine.Length {
        if (A_Index > mine.Length - 20)
            bars.Push(PercentOf(mine[A_Index].perfect, mine[A_Index].caught))
    }
    text := "Over time (" whose ")"
    span := Min(5, mine.Length // 2)
    if (span >= 2) {
        newCaught := 0
        newPerfect := 0
        oldCaught := 0
        oldPerfect := 0
        Loop span {
            late := mine[mine.Length - A_Index + 1]
            early := mine[mine.Length - span - A_Index + 1]
            newCaught += late.caught
            newPerfect += late.perfect
            oldCaught += early.caught
            oldPerfect += early.perfect
        }
        text .= "`nLast " span " sessions:  " PercentOf(newPerfect, newCaught) "% perfect"
            . "`nThe " span " before those:  " PercentOf(oldPerfect, oldCaught) "% perfect"
    } else {
        text .= "`nA comparison appears after 4 sessions."
    }
    text .= "`nChart: a bar per session, newest on the right. Top = 100%."
    return {text: text, bars: bars}
}

; The words of the Perfect page in the summary window
PerfectPageText(trend) {
    text := "This session"
    if stats.caught {
        text .= "`nPerfect:  " stats.perfect " of " stats.caught " catches (" PercentOf(stats.perfect, stats.caught) "%)"
        lines := ReasonLines(stats.why)
        if (lines != "")
            text .= "`nNot perfect, and why:" lines
    } else {
        text .= "`nNo catches yet."
    }
    section := "Perfect." cfg.ActiveProfile
    caught := ReadCount(section, "Caught")
    text .= "`n`nAll-time with " cfg.ActiveProfile
    if caught {
        good := ReadCount(section, "Perfect")
        text .= "`nPerfect:  " good " of " caught " catches (" PercentOf(good, caught) "%)"
        counts := Map()
        for item in WhyList()
            counts[item[1]] := ReadCount(section, item[1])
        lines := ReasonLines(counts)
        if (lines != "")
            text .= "`nNot perfect, and why:" lines
    } else {
        text .= "`nCounted from now on."
    }
    byRod := PerfectByRodText()
    if (byRod != "")
        text .= "`n`n" byRod
    return text "`n`n" trend.text
}

; Older history files lack the two perfect columns in their first line. Only that line is
; changed: the new columns go on the end, so the old sessions stay as they are.
; Adds the newer column names to a history file from an earlier version
UpgradeHistory() {
    if !FileExist(historyPath)
        return
    temp := historyPath ".new"
    try {
        text := FileRead(historyPath, "UTF-8")
        cut := InStr(text, "`n")
        top := RTrim(cut ? SubStr(text, 1, cut - 1) : text, "`r")
        newest := ",XP gained,C$ gained,Levels gained"
        before408 := RTrim(StrReplace(HistoryHeader(), newest), "`r`n")
        before405 := StrReplace(before408, ",Perfect catches,Perfect %")
        if (top != before408 && top != before405)
            return
        spare := A_ScriptDir "\fisch_history_before_4.08.csv"
        if !FileExist(spare)
            FileCopy historyPath, spare
        if FileExist(temp)
            FileDelete temp
        FileAppend HistoryHeader() (cut ? SubStr(text, cut + 1) : ""), temp, "UTF-8"
        FileMove temp, historyPath, 1
    } catch {
        try FileDelete temp          ; busy (open in Excel perhaps): try again next time
    }
}

; ---------- Recordings ----------
; The names of the recordings of one kind, oldest first
RecordingNames(kind) {
    names := ""
    Loop Files recordFolder "\" kind "-*.csv"
        names .= A_LoopFileName "`n"
    names := RTrim(names, "`n")
    return names = "" ? [] : StrSplit(Sort(names), "`n")
}

PruneRecordings(kind, keep) {
    names := RecordingNames(kind)
    Loop Max(0, names.Length - keep)
        try FileDelete recordFolder "\" names[A_Index]
}

; Puts everything needed to check the reeling into one file. The settings file isn't
; read, so the Discord link can't end up in it.
PackReport() {
    win := settingsWin
    misses := RecordingNames("miss")
    others := RecordingNames("reel")
    if (!misses.Length && !others.Length) {
        win.Opt("+OwnDialogs")
        MsgBox("There are no reel recordings yet.`n`nMake sure 'Keep recordings of recent reels' is ticked on "
            . "the Learning page, fish for a while, then try again.", "Report", "Iconi")
        return
    }
    text := "FISCH MACRO REPORT`nversion," version "`nscreen," A_ScreenWidth "x" A_ScreenHeight " dpi " A_ScreenDPI
        . "`nprofile," cfg.ActiveProfile "`n`n[reeling settings]`n"
    for key in ["LeadMs", "FishLeadMs", "HoverPx", "EdgePercent", "ReelEndMs", "Tolerance", "LearnBar",
        "LearnFish", "TuneSmart", "TuneLead", "TuneFish", "TuneHover", "TuneEdge", "TestReels", "CastStyle"]
        text .= key "=" cfg.%key% "`n"
    text .= "`n[learning]`n" LearningText() "`n"
    try text .= "`n[learning file]`n" FileRead(learnPath) "`n"
    try {
        for section in StrSplit(IniRead(totalsPath), "`n", "`r") {
            if (SubStr(section, 1, 8) = "Perfect.")
                text .= "`n[" section "]`n" IniRead(totalsPath, section) "`n"
        }
    }
    try {
        rows := StrSplit(RTrim(FileRead(historyPath, "UTF-8"), "`r`n"), "`n", "`r")
        text .= "`n[history]`n" rows[1] "`n"
        Loop rows.Length {
            if (A_Index > 1 && A_Index > rows.Length - 30)
                text .= rows[A_Index] "`n"
        }
    }
    try text .= "`n[reel log]`n" FileRead(A_ScriptDir "\fisch_reel_log.txt") "`n"
    ; newest first, the imperfect ones before the rest, up to about 4 MB
    for names in [misses, others] {
        Loop names.Length {
            if (StrLen(text) > 4000000)
                break
            name := names[names.Length - A_Index + 1]
            try text .= "`n=== " name " ===`n" FileRead(recordFolder "\" name)
        }
    }
    path := A_ScriptDir "\fisch_report.txt"
    try {
        if FileExist(path)
            FileDelete path
        FileAppend text, path, "UTF-8"
    } catch {
        win.Opt("+OwnDialogs")
        MsgBox "The report couldn't be saved. Close fisch_report.txt if it is open, then try again.", "Report", "Icon!"
        return
    }
    win.Opt("+OwnDialogs")
    MsgBox("Saved fisch_report.txt, with " misses.Length " imperfect and " others.Length " other reels in it."
        . "`n`nPress OK to see the file, then attach it to the chat.", "Report", "Iconi")
    if (settingsWin = win)
        win.Opt("-AlwaysOnTop")       ; don't sit on top of the folder
    try Run 'explorer.exe /select,"' path '"'
}

; ---------- Recordings and the text shown in settings ----------
SaveRecording(caught, perfect) {
    try {
        DirCreate recordFolder
        f := lrn.fit
        text := "version," version "`nprofile," lrn.owner "`nreeled with," (reelPlan.smart ? "smart" : "settings")
            . (reel.fell ? " then settings" : "") "`nresult," (caught ? "caught" : "lost") (perfect ? " perfect" : "")
            . "`nslips," reel.slips "`nperfect lost," (reel.why = "" || !reel.samples.Length ? "no"
                : reel.why " at " Round(reel.whyAt - reel.samples[1][1])) "`nprogress speed," (reel.speed = "" ? reel.speedSeen : reel.speed)
            . "`nsettings,lead " reelPlan.lead ",fish " reelPlan.fishLead ",hover " reelPlan.hover
            . ",edge " reelPlan.edge ",look-ahead " reelPlan.tau ",braking " reelPlan.brake
        if f
            text .= "`nbar,delay " f.latency ",build-up " f.ramp ",start " Format("{:.3f}", f.flat)
                . ",gain " Format("{:.3f}", f.build) ",pull " Format("{:.3f}", f.pull)
                . ",drag " Format("{:.3f}", f.drag) ",error " Format("{:.5f}", f.rms)
        text .= "`nms,bar,half,fish,held,progress`n"
        began := reel.samples[1][1]
        k := 1
        for row in reel.samples {
            while (k < reel.inputs.Length && reel.inputs[k + 1][1] <= row[1])
                k += 1
            text .= Round(row[1] - began) "," Format("{:.4f},{:.4f},{:.4f}", row[2], row[3], row[4])
                . "," (reel.inputs[k][2] ? 1 : 0) "," Format("{:.3f}", row[6]) "`n"
        }
        if reel.blind.Length {
            text .= "not seen,ms,bar,held`n"
            for row in reel.blind
                text .= row[2] "," Round(row[1] - began) "," (row[3] < 0 ? -1 : Format("{:.4f}", row[3]))
                    . "," (row[4] ? 1 : 0) "`n"
        }
        ; imperfect reels are kept apart, as they are the ones worth looking at
        kind := (!perfect && !reel.spoiled) ? "miss" : "reel"
        FileAppend text, recordFolder "\" kind "-" FormatTime(, "yyyyMMdd-HHmmss") "-" Mod(A_TickCount, 1000) ".csv"
        PruneRecordings("reel", 12)
        PruneRecordings("miss", 20)
    }
}

LearningText() {
    if !cfg.LearnBar
        text := "Smart reeling: switched off"
    else if (!lrn.fit || lrn.windows < 120)
        text := "Bar movement: still learning (" Min(99, Floor(lrn.windows / 120 * 100)) "%)"
    else if !SmartReady()
        text := "Bar movement: not clear enough yet to reel with"
    else
        text := "Bar movement: learned (its push builds up over about " lrn.fit.ramp " ms)"
    text .= "`nReeling with: " (UsingSmart() ? "smart reeling" : "your reel settings")
    tried := lrn.a.n + lrn.b.n
    if (lrn.kind = "controller")
        text .= "`nComparing now: smart reeling against your settings (" tried " reels so far)"
    else if (lrn.kind = "param")
        text .= "`nTesting now: " tuneList[lrn.name].title " " lrn.trial " instead of " lrn.prior
            . " (" tried " reels so far)"
    else if (lrn.pause > 0)
        text .= "`nTuning is resting: nothing better found lately"
    if (lrn.last != "")
        text .= "`n" lrn.last
    return text
}

; ---------- Changes kept ----------
LogChange(name, was, now) {
    LogEvent("Learning", cfg.ActiveProfile ": " ChangeName(name) " " ChangeValue(name, was) " to " ChangeValue(name, now), true)
    RecordTune(name, was, now)
    entries := TuneLog()
    entries.Push([cfg.ActiveProfile, name, was, now])
    SaveTuneLog(entries)
}

; Remember where each value started this session and where it ended up
RecordTune(name, was, now) {
    id := cfg.ActiveProfile "|" name
    if stats.tuned.Has(id)
        stats.tuned[id].to := now
    else
        stats.tuned[id] := {profile: cfg.ActiveProfile, name: name, from: was, to: now}
}

ChangeName(name) => name = "Smart" ? "Smart reeling" : tuneList[name].title

ChangeValue(name, amount) => name = "Smart" ? (amount ? "on" : "off") : amount

TuneText(separator) {
    text := ""
    for id, change in stats.tuned {
        if (change.from = change.to)
            continue
        text .= (text = "" ? "" : separator) ChangeName(change.name) " " ChangeValue(change.name, change.from)
            . " -> " ChangeValue(change.name, change.to)
        if (stats.rods.Count > 1)
            text .= " (" change.profile ")"
    }
    return text
}

; ============================================================
;  Time to catch, from the progress bar and the "+10% Progress Speed" line under it
; ============================================================
; The line is read a little at a time, one small step per picture, so that
; reeling is never held up.
EtaTick(now) {
    if !cfg.CatchEta
        return
    level := reel.progress
    if (level >= 0 && reel.pStart < 0) {
        reel.pStart := level
        reel.pStartAt := now
        reel.mark := [now, level, reel.onMs, reel.offMs]
    }
    ; note how the bar moved every half second, to learn how fast it fills
    mark := reel.mark
    if (mark && now - mark[1] >= 500) {
        if (level > 0.02 && level < 0.98 && mark[2] > 0.02)
            reel.marks.Push([(reel.onMs - mark[3]) / 1000, (reel.offMs - mark[4]) / 1000, level - mark[2]])
        reel.mark := [now, level, reel.onMs, reel.offMs]
    }
    if reel.speedJob
        SpeedStep()
    else if (reel.speed = "" && level >= 0 && reel.speedTries < 6 && now >= reel.speedNext) {
        reel.speedNext := now + 600
        reel.speedTries += 1
        SpeedStart()
    }
    if (now >= reel.etaAt) {
        reel.etaAt := now + 700
        seconds := EtaSeconds(now)
        shown := seconds = -1 ? "" : seconds = -2 ? "not gaining right now"
            : "about " Max(1, Ceil(seconds)) " s left"
        if (shown != reel.eta) {
            reel.eta := shown
            ShowReelState()
        }
    }
}

ShowReelState() {
    SetState((reel.strong ? "Reeling - strong fish" : "Reeling") (reel.eta = "" ? "" : ", " reel.eta),
        reel.strong ? "warn" : "good")
}

ProgressSpeed() => reel.speed != "" ? reel.speed : reel.speedSeen

; Seconds until the bar is full. -1 = can't tell yet, -2 = it's going down.
EtaSeconds(now) {
    level := reel.progress
    if (level < 0 || reel.pStart < 0)
        return -1
    percent := ProgressSpeed()
    learned := ""
    if (lrn.fill > 0) {
        share := (reel.onMs + 2000 * lrn.share) / (reel.onMs + reel.offMs + 2000)
        faster := Max(0.05, 1 + (percent = "" ? 0 : percent) / 100)
        learned := share * lrn.fill * faster - (1 - share) * lrn.drain
    }
    ran := (now - reel.pStartAt) / 1000
    watched := ran >= 1.5 ? (level - reel.pStart) / ran : ""
    if (learned = "" && watched = "")
        return -1
    if (learned = "")
        pace := watched
    else if (watched = "")
        pace := learned
    else {
        ; trust what this reel is actually doing more as it goes on
        weight := Max(0, Min(1, (ran - 1.5) / (percent = "" ? 2 : 5)))
        pace := learned * (1 - weight) + watched * weight
    }
    if (pace <= 0.008)
        return -2
    return Min(999, (1 - level) / pace)
}

; Learns how fast the bar fills (while on the fish) and drains (while off it),
; for a fish with no speed bonus
LearnEta() {
    if (reel.onMs + reel.offMs > 2000)
        lrn.share := lrn.share * 0.9 + 0.1 * reel.onMs / (reel.onMs + reel.offMs)
    if (reel.speed = "" || !reel.marks.Length)
        return
    faster := Max(0.05, 1 + reel.speed / 100)
    sums := lrn.eta
    Loop 5
        sums[A_Index] *= 0.97
    for row in reel.marks {
        up := faster * row[1]
        down := -row[2]
        sums[1] += up * up
        sums[2] += up * down
        sums[3] += down * down
        sums[4] += up * row[3]
        sums[5] += down * row[3]
    }
    det := sums[1] * sums[3] - sums[2] * sums[2]
    fill := 0
    drain := 0
    if (det > 1.0e-6) {
        fill := (sums[4] * sums[3] - sums[2] * sums[5]) / det
        drain := (sums[1] * sums[5] - sums[2] * sums[4]) / det
    }
    if (fill <= 0 || drain < 0) {         ; hardly ever off the fish, so judge the filling alone
        if (sums[1] <= 0)
            return
        fill := sums[4] / sums[1]
        drain := fill
    }
    if (fill > 0) {
        lrn.fill := fill
        lrn.drain := drain
    }
}

; ---------- Reading the progress speed ----------
; Positions are for a 1919x1079 window: the picture starts at 869, 1000 and is 53x19
SpeedStart() {
    if (!GameRect(&cx, &cy, &w, &h) || Abs(w - 1919) > 20 || Abs(h - 1079) > 20)
        return
    if !Grab(speedImg, cx + 869 + (w - 1919) // 2, cy + 1000 + (h - 1079), 53, 19)
        return
    grey := Buffer(53 * 19)
    counts := []
    Loop 256
        counts.Push(0)
    Loop 53 * 19 {
        c := NumGet(speedImg.bits, (A_Index - 1) * 4, "UInt")
        shade := ((c >> 16 & 255) + (c >> 8 & 255) + (c & 255)) // 3
        NumPut("UChar", shade, grey, A_Index - 1)
        counts[shade + 1] += 1
    }
    ; how strongly lettering could stand out: the bright end minus the middle
    middle := LevelAt(counts, 503)
    bright := LevelAt(counts, 956)
    reel.speedJob := {stage: 1, grey: grey, strength: Max(30, bright - middle), scores: [], order: [], pick: 1,
        digits: 0, sign: 0, spots: [], spot: 1, at: 1, text: "", worst: 1, lead: 1, best: "", bestWorst: -1,
        which: 0, top: -2, runnerUp: -2, digit: 0}
}

LevelAt(counts, wanted) {
    total := 0
    for n in counts {
        total += n
        if (total >= wanted)
            return A_Index - 1
    }
    return 255
}

; Where the sign, the digits and the % sit, for each sign and number of digits
SpeedLayout(minus, digits) {
    static plus := [[880.83, [889.95], 899.06], [876.28, [885.40, 894.50], 903.61],
        [871.73, [880.85, 889.95, 899.06], 908.16]]
    static dash := [[882.55, [888.24], 897.34], [878.00, [883.68, 892.79], 901.89],
        [873.45, [879.13, 888.24, 897.34], 906.44]]
    return minus ? dash[digits] : plus[digits]
}

SpeedStep() {
    job := reel.speedJob
    if (job.stage = 1) {
        ; how many digits? Look for the % sign where each would put it, one at a time
        n := job.scores.Length + 1
        job.scores.Push(Max(GlyphAt(job.grey, SpeedLayout(false, n)[3], 11),
            GlyphAt(job.grey, SpeedLayout(true, n)[3], 11)))
        if (n < 3)
            return
        scores := job.scores
        first := scores[1] >= scores[2] ? (scores[1] >= scores[3] ? 1 : 3) : (scores[2] >= scores[3] ? 2 : 3)
        second := 0
        Loop 3 {
            if (A_Index != first && (!second || scores[A_Index] > scores[second]))
                second := A_Index
        }
        for choice in [first, second] {
            if (scores[choice] >= 0.55)
                job.order.Push(choice)
        }
        job.stage := 2
    } else if (job.stage = 2) {
        if (job.pick > job.order.Length) {
            reel.speedJob := 0            ; not readable in this picture
            return
        }
        n := job.order[job.pick]
        ; a plus sign has an upright above and below its bar; a minus has neither
        x := SpeedLayout(false, n)[1]
        up := Standing(job.grey, job.strength, x, [4, 5, 6], [4, 5], [1, 2])
        down := Standing(job.grey, job.strength, x, [11, 12], [3, 4, 5], [0, 1])
        if (up >= 0.45 && down >= 0.25) {
            job.sign := 1
            job.spots := [SpeedLayout(false, n)]
        } else if (up < 0.2) {
            job.sign := -1
            job.spots := [SpeedLayout(true, n), SpeedLayout(false, n)]
        } else {
            job.pick += 1
            return
        }
        job.digits := n
        job.spot := 1
        job.at := 1
        job.text := ""
        job.worst := 1
        job.lead := 1
        job.best := ""
        job.bestWorst := -1
        job.stage := 3
    } else {
        ; part of one digit per step: up to three of the ten shapes
        x := job.spots[job.spot][2][job.at]
        Loop 3 {
            score := GlyphAt(job.grey, x, job.which + 1)
            if (score > job.top) {
                job.runnerUp := job.top
                job.top := score
                job.digit := job.which
            } else if (score > job.runnerUp)
                job.runnerUp := score
            job.which += 1
            if (job.which = 10)
                break
        }
        if (job.which < 10)
            return
        digit := job.digit
        top := job.top
        runnerUp := job.runnerUp
        job.which := 0
        job.top := -2
        job.runnerUp := -2
        job.text .= digit
        job.worst := Min(job.worst, top)
        job.lead := Min(job.lead, top - runnerUp)
        job.at += 1
        if (job.at <= job.digits)
            return
        if (job.worst >= 0.55 && job.lead >= 0.05 && !(job.digits > 1 && SubStr(job.text, 1, 1) = "0")
            && job.worst > job.bestWorst) {
            job.best := Integer(job.text) * job.sign
            job.bestWorst := job.worst
        }
        job.spot += 1
        if (job.spot <= job.spots.Length) {
            job.at := 1
            job.text := ""
            job.worst := 1
            job.lead := 1
        } else if (job.best != "") {
            reel.speedJob := 0
            SpeedFound(job.best)
        } else {
            job.pick += 1
            job.stage := 2
        }
    }
}

; Two looks must agree before it is relied on
SpeedFound(percent) {
    if (percent <= -100 || percent > 500)
        return
    if (reel.speedSeen != "" && reel.speedSeen = percent)
        reel.speed := percent
    else
        reel.speedSeen := percent
}

; How like a glyph (1-10 are the digits 0-9, 11 is %) the picture is at screen position x
GlyphAt(grey, x, which) {
    static shapes := 0
    if !shapes
        shapes := SpeedShapes()
    left := Floor(x) - 869
    part := x - Floor(x)
    shape := shapes[(which - 1) * 2 + ((part < 0.25 || part > 0.75) ? 1 : 2)]
    if (part > 0.75)
        left += 1
    best := -1
    for dy in [0, -1, 1] {
        for dx in [0, -1, 1] {
            sum := 0
            squares := 0
            cross := 0
            Loop 15 {
                row := A_Index - 1
                at := (2 + dy + row) * 53 + left + dx
                Loop 11 {
                    shade := NumGet(grey, at + A_Index - 1, "UChar")
                    sum += shade
                    squares += shade * shade
                    cross += shade * shape.cells[row * 11 + A_Index]
                }
            }
            spread := squares - sum * sum / 165
            if (spread > 0)
                best := Max(best, cross / Sqrt(spread * shape.norm))
        }
    }
    return best
}

; How far the given columns stand out from their neighbours, 0 to about 1
Standing(grey, strength, x, rows, columns, sides) {
    left := Floor(x) - 869 + (x - Floor(x) > 0.75 ? 1 : 0)
    best := -1
    for dy in [0, -1, 1] {
        for dx in [0, -1, 1] {
            total := 0
            for row in rows {
                at := (2 + row + dy) * 53 + left + dx
                high := 0
                for column in columns
                    high := Max(high, NumGet(grey, at + column, "UChar"))
                beside := 0
                for column in sides
                    beside += NumGet(grey, at + column, "UChar")
                total += high - beside / sides.Length
            }
            best := Max(best, total / rows.Length / strength)
        }
    }
    return best
}

; Each digit and the % sign, drawn two ways (half a pixel apart), 11 across by 15 down
SpeedShapes() {
    shapes := []
    lines := [
        "0000000000000000000000000005872000000773691000058100850001930006700058000057000750000660009300007500192000093002920003910019200076000085004910000495693000000466200000",
        "0000000000000000000000000002785000000395385000019400390000670001920009400019200391000192005800003910067000058000660000850006700039200049001860000087487000000167400000",
        "1000000000000000000000000001460000000699700000002285000000001940000000029200000000490000000006700000000085000000001930000000029200000000490000002668966100025555551000",
        "1000000000000000000000000000263000000289930000001249100000000580000000007600000000094000000001930000000039100000000580000000007600000000094000000567976500004555553000",
        "2000000000000000000000000047862000006843791000020000950000000008500000000193000000005800000000392000000039300000004930000000593000000068200000007976666300055555552000",
        "2000000000000000000000000016875000002963496000002000590000000003910000000058000000001940000000077000000017710000001771000000286000000039500000003986666600035555554000",
        "3000000000000000000000000047873000005843693000000000860000000008600000000392000003478300000068940000000002950000000005800000000058000730001860004964587100002576400000",
        "3000000000000000000000000026885100001963487000001000491000000003910000000177000001458610000037971000000001681000000001940000000009400370000591001885479400000467520000",
        "4000000000000000000000000000016400000001894000000076920000005739100000481480000039206600002930084000185111931005999999960011111581100000006600000000084000000000420000",
        "4000000000000000000000000000004610000000499000000028670000001837500000185093000007602910000670049000058111671001999999991001111194100000002920000000039000000000240000",
        "5000000000000000000000000046666500000865554000029100000000470000000007511000000099998200000410288000000000491000000003910000000058000640002940003964596000002576300000",
        "5000000000000000000000000016666630000485555200006500000000093000000002912100000059999500000230159300000000085000000000850000000019400271000681000785479200000466510000",
        "6000000000000000000000000002687200000496359100029400010000860000000039100000000673786100008873388000096000292000930001930009400029100067000770000297478100000267510000",
        "6000000000000000000000000000478500000178438500007710010000392000000007600000000193587400003985259300049200076000580000570004800007600029300292000068559500000047630000",
        "7000000000000000000000000455555540005666679400000000750000000067000000003810000000184000000005800000000194000000004900000000076000000001930000000049100000000340000000",
        "7000000000000000000000000255555551002666668810000000381000000029300000000850000000048000000001930000000058000000000840000000039100000000680000000008500000000152000000",
        "8000000000000000000000000015775000001873386000048000490000570003900003910066000007835600000476970000057002860002910003910039000019200292000490000685469300000466510000",
        "8000000000000000000000000003786200000494269100008400084000092000740000850029100002952830000276893000018300591000660000750008400006600077000184000297448700000157630000",
        "9000000000000000000000000037861000005943780000293001930005700007500066000076000580002850002964579400002664292000000004800000000185000120006800004955881000003664000000",
        "9000000000000000000000000016873000001873593000067000580000930003910019200029100194000691000684477900000476267000000000840000000049100020002940000874695000001576200000",
        "p000000000000001320000000386930000019203800050560029002707400280181083004606300740083360604847618166003640721910000045037000002700560000072004700005400019300160000037",
        "p000000000000000330000000077770000005600830010091006400702800073045037000822700280037072300854825418001552270550000017108200000630091000036000920001700006600052000005"
    ]
    for line in lines {
        cells := []
        total := 0
        Loop 165 {
            amount := Integer(SubStr(line, A_Index + 1, 1))
            cells.Push(amount)
            total += amount
        }
        norm := 0
        Loop 165 {
            cells[A_Index] -= total / 165
            norm += cells[A_Index] * cells[A_Index]
        }
        shapes.Push({cells: cells, norm: norm})
    }
    return shapes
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

; Presses the rod's equip key. Such a key may also unequip, so if the outline
; doesn't appear, press once more to leave things as they were.
ReEquipRod() {
    key := StrLower(cfg.EquipKey)
    if !RegExMatch(key, "^[a-z0-9]$")
        return false
    Loop 2 {
        if !Active()
            return false
        Tap(key)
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
    global blindCasts, enterStreak, enterDuds, warning, rodSpot
    seen := false              ; has a SHAKE button appeared for this cast?
    lastSign := A_TickCount
    useClick := (cfg.ShakeMode = 2)
    enterFails := 0
    spotX := -999
    spotY := -999
    spotSince := 0
    clicked := false
    lastClick := 0
    dud := false               ; Enter had its chance with this button and failed
    excused := false           ; this button doesn't count against Enter
    TimedReadings()
    lastSign := A_TickCount
    firstWait := FirstShakeWait()
    while Active() {
        if ReelShowing() {
            blindCasts := 0
            if dud
                enterDuds += 1       ; the click got past a button Enter couldn't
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
            if !seen
                stats.pace.firstAt := now
            seen := true
            blindCasts := 0
            lastSign := now
            if (Abs(x - spotX) > 30 || Abs(y - spotY) > 30) {
                ; a new button. If we never had to click the last one, Enter works.
                if dud
                    enterDuds += 1
                else if (!useClick && spotX >= 0 && !clicked) {
                    enterFails := 0
                    enterStreak := 0
                    enterDuds := 0
                    if InStr(warning, "Enter")
                        warning := ""
                }
                spotX := x
                spotY := y
                spotSince := now
                clicked := false
                dud := false
                excused := false
                if (enterDuds >= 3 && cfg.AutoNav) {
                    enterDuds := 0           ; navigation may have gone off mid-shake
                    if KeepNavigation(false) {
                        useClick := false    ; give Enter another go
                        excused := true      ; but not on the button already showing
                        enterFails := 0
                    }
                    spotSince := A_TickCount
                    now := spotSince
                }
            }
            ; click mode clicks at once; Enter mode gives Enter a chance first
            due := !clicked || now - lastClick >= cfg.ShakeRepeatMs
            if (!useClick && now - spotSince < cfg.EnterGiveUpMs)
                due := false
            if due {
                if (!useClick && !clicked && !excused) {
                    dud := true
                    enterFails += 1
                    enterStreak += 1
                    ; with automatic checking on, give that a chance first
                    if (enterStreak = (cfg.AutoNav ? 8 : 3)) {
                        warning := "Enter isn't working. Press \ (# on a UK keyboard) to turn on UI navigation."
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
        limit := seen ? cfg.NoShakeMs : firstWait
        if (!seen && blindCasts >= 3)
            limit := 20000     ; can't see SHAKE here, so don't keep recasting
        if (A_TickCount - lastSign > limit) {
            if (!seen && limit = firstWait)
                stats.pace.saved += cfg.FirstShakeMs - firstWait
            if !seen
                blindCasts += 1
            return false
        }
        Sleep cfg.ShakeGapMs
    }
    return false
}

; ---------- UI navigation ----------
; Where the white words "UI Navigation Enabled" sit in Roblox's box: some points
; that are part of a letter, and some in the gaps between letters
NavShape(&ink, &gaps) {
    static letters := "11,9 48,9 78,4 97,10 119,6 140,7 1,2 3,9 5,9 18,4 18,7 19,2 22,8 24,2"
        . " 24,5 24,9 28,8 32,5 32,9 36,6 37,9 39,9 40,6 44,5 44,9 50,10 51,10 52,10"
        . " 56,8 59,6 60,7 63,3 64,4 64,7 65,4 69,5 69,9 70,4 70,8 73,7 74,6 78,7"
        . " 79,7 82,6 86,5 86,8 87,6 87,9 94,3 94,7 94,10 95,6 96,1 96,9 97,2 98,5"
        . " 102,4 102,7 106,5 106,9 107,5 107,9 113,3 114,6 114,9 115,8 118,1 118,5 118,8 119,2"
        . " 119,9 121,9 123,4 123,8 124,7 127,3 127,6 128,0 128,3 128,7 131,7 132,7 133,4 133,10"
        . " 139,5 139,8 141,4 143,4 144,2 144,6"
    static spaces := "1,11 3,2 3,12 4,5 6,11 8,9 10,12 13,2 13,7 13,12 14,4 14,9 15,2 15,7"
        . " 15,12 16,5 16,10 19,12 21,12 22,12 26,2 26,7 26,12 28,1 30,12 33,1 35,1 35,12"
        . " 37,1 38,12 41,1 42,6 42,11 46,2 46,7 46,12 50,1 54,1 57,1 60,12 62,6 62,11"
        . " 65,12 67,7 71,12 72,11 73,11 75,12 77,1 79,2 80,3 81,12 84,1 84,11 86,12 88,2"
        . " 89,4 89,9 90,3 90,8 91,1 91,6 91,11 92,4 92,8 96,12 100,2 100,7 100,12 103,1"
        . " 104,9 105,12 108,1 109,12 112,1 114,12 116,2 119,12 121,12 124,1 125,2 126,11 129,12 131,1"
        . " 133,12 136,12 137,10 138,10 139,11 141,12"
    static inkPoints := 0
    static gapPoints := 0
    if !inkPoints {
        inkPoints := []
        for pair in StrSplit(letters, " ")
            inkPoints.Push([Integer(StrSplit(pair, ",")[1]), Integer(StrSplit(pair, ",")[2])])
        gapPoints := []
        for pair in StrSplit(spaces, " ")
            gapPoints.Push([Integer(StrSplit(pair, ",")[1]), Integer(StrSplit(pair, ",")[2])])
    }
    ink := inkPoints
    gaps := gapPoints
}

; How white a pixel is: the darkest of its three colours
Whiteness(offset) {
    c := NumGet(navImg.bits, offset, "UInt")
    return Min(c >> 16 & 255, c >> 8 & 255, c & 255)
}

; Is the "UI Navigation Enabled" box in the bottom right corner? Other Roblox
; messages can push it upwards, so a strip above the usual place is searched too.
NavBoxShowing() {
    if !GameRect(&cx, &cy, &w, &h)
        return false
    wide := 153          ; the words are 145 x 14, with 4 pixels spare each side
    tall := 446
    if (w < 200 || h < 560)
        return false
    if !Grab(navImg, cx + w - 180, cy + h - 551, wide, tall)
        return false
    NavShape(&ink, &gaps)
    row := tall - 14
    while (row >= 0) {
        Loop 9 {
            start := (row * wide + A_Index - 1) * 4
            ; most places fail one of the first six points straight away
            quick := true
            Loop 6 {
                if (Whiteness(start + (ink[A_Index][2] * wide + ink[A_Index][1]) * 4) < 190) {
                    quick := false
                    break
                }
            }
            if !quick
                continue
            hits := 0
            for point in ink {
                if (Whiteness(start + (point[2] * wide + point[1]) * 4) >= 190)
                    hits += 1
            }
            if (hits < ink.Length * 0.9)
                continue
            bright := 0
            for point in gaps {
                if (Whiteness(start + (point[2] * wide + point[1]) * 4) >= 215)
                    bright += 1
            }
            if (bright <= gaps.Length * 0.08)
                return true
        }
        row -= 1
    }
    return false
}

; Waits for the box to appear (wanted true) or to be gone (false)
WaitNavBox(wanted, longest) {
    deadline := A_TickCount + longest
    while Active() {
        if (NavBoxShowing() = wanted)
            return true
        if (A_TickCount >= deadline || ReelShowing())
            return false
        Sleep 40
    }
    return false
}

; Makes sure UI navigation is on. Roblox shows a box when the key switches it on
; and nothing when it switches it off: so press, and give the box time to show.
; If it never does, that press switched it off, so press once more.
; Two presses with no box leave things exactly as they were.
KeepNavigation(beforeShake) {
    global navMisses, navKey, warning
    if (!cfg.AutoNav || cfg.ShakeMode != 1 || navMisses >= 3 || !Active())
        return false
    if beforeShake {
        ; a box left over from last time would look like a new one
        if !WaitNavBox(false, 8000)
            return false
        ReadWeather()            ; now, as the box covers the weather icons
    } else if NavBoxShowing()
        return false             ; it has only just been switched on
    Loop 2 {
        if !Active()
            return false
        Tap(navKey)
        if WaitNavBox(true, cfg.NavWaitMs) {
            navMisses := 0
            if InStr(warning, "UI Navigation Enabled")
                warning := ""
            return true
        }
        if (!Active() || ReelShowing())
            return false
    }
    navMisses += 1
    ; try the other backslash key next time (UK keyboards have two candidates)
    navKey := navKey = "sc02B" ? "sc056" : "sc02B"
    if (navMisses = 3) {
        warning := "Couldn't see 'UI Navigation Enabled', so the key is left alone now. "
            . "Check UI navigation is on in Roblox."
        PlayTune("warn")
        SaveShot("no-navigation-box")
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
CurrentTheme() => ColourFor("Theme")          ; the status panel
PopupColours() => ColourFor("PopupTheme")     ; pop-up windows and the reel graph

BuildPanel() {
    global panel
    wasCritical := A_IsCritical
    Critical
    theme := CurrentTheme()
    ; always on top, no title bar, never takes focus
    panel := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x08000000")
    panel.BackColor := theme.bg
    ui.rows := []         ; lines of text
    ui.tiles := []        ; boxes with a big figure and a caption
    ui.keys := 0
    if cfg.CompactPanel {
        panel.SetFont(FontSize(9) " norm c" theme.good, "Segoe UI")
        ui.dot := panel.AddText("x10 y7 w" Sized(13), Chr(0x25CF))
        panel.SetFont(FontSize(9) " bold c" theme.good, "Segoe UI")
        ui.state := panel.AddText("x" (10 + Sized(14)) " y7 w" Sized(118), "")
        panel.SetFont(FontSize(9) " norm c" theme.text, "Segoe UI")
        width := Sized(400)
        left := 12 + Sized(132)
        ids := ChosenStats(["Caught", "Perfect", "RodPerfect", "Why", "Lost", "Rate", "Last20", "Recasts", "Streak", "PerHour", "Time",
            "ReelTime", "BiteWait", "Profile"], "Mini")
        if ids.Length {
            ; size the line to fit the longest values it is likely to hold
            control := panel.AddText("x" left " y7", SampleLine(ids))
            control.GetPos(, , &textWidth)
            ui.rows.Push({control: control, ids: ids})
            width := Max(width, left + textWidth + 12)
        }
        y := 7 + Sized(20)
        if cfg.MiniKeys {
            panel.SetFont(FontSize(8) " norm c" theme.muted, "Segoe UI")
            ui.keys := panel.AddText("x12 y" y, KeyLine())
            ui.keys.GetPos(, , &keyWidth)
            width := Max(width, keyWidth + 24)
            y += Sized(18)
        }
    } else {
        full := Sized(344)
        width := full + 24
        panel.SetFont(FontSize(11) " norm c" theme.good, "Segoe UI")
        ui.dot := panel.AddText("x12 y9 w" Sized(15), Chr(0x25CF))
        panel.SetFont(FontSize(11) " bold c" theme.good, "Segoe UI")
        ui.state := panel.AddText("x" (12 + Sized(17)) " y9 w" (full - Sized(17)), "")
        y := 9 + Sized(25)
        for group in [["Caught", "Lost", "Rate"], ["Perfect", "RodPerfect", "Last20"], ["Why"], ["Recasts", "Streak", "PerHour"],
            ["Time", "ReelTime", "BiteWait"], ["Profile"]] {
            ids := ChosenStats(group, "Full")
            if !ids.Length
                continue          ; nothing ticked on this line, so leave it out
            if (ids[1] = "Why" || ids[1] = "Profile") {
                panel.SetFont(FontSize(9) " norm c" theme.text, "Segoe UI")
                ui.rows.Push({control: panel.AddText("x12 y" y " w" full " h" Sized(19) " Center 0x200 Background"
                    . theme.field, ""), ids: ids})
                y += Sized(19) + 3
                continue
            }
            tile := (full - 3 * (ids.Length - 1)) // ids.Length
            for id in ids {
                x := 12 + (A_Index - 1) * (tile + 3)
                panel.SetFont(FontSize(11) " bold c" theme.text, "Segoe UI")
                value := panel.AddText("x" x " y" y " w" tile " h" Sized(20) " Center Background" theme.field, "")
                panel.SetFont(FontSize(8) " norm c" theme.muted, "Segoe UI")
                caption := panel.AddText("x" x " y" (y + Sized(20)) " w" tile " h" Sized(15)
                    . " Center Background" theme.field, "")
                ui.tiles.Push({id: id, value: value, caption: caption})
            }
            y += Sized(35) + 3
        }
        if cfg.FullKeys {
            panel.SetFont(FontSize(8) " norm c" theme.muted, "Segoe UI")
            y += 2
            ui.keys := panel.AddText("x12 y" y " w" full, "")
            y += Sized(18)
        }
    }
    panel.SetFont(FontSize(8) " norm c" theme.warn, "Segoe UI")
    ui.warn := panel.AddText("x12 y" y " w" (width - 24) " h" Sized(30), "")
    ui.edge := panel.AddText("x0 y0 w" width " h3 Background" theme.good, "")      ; coloured top edge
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
    samples := Map("Caught", "Caught 8888", "Perfect", "Perfect 8888", "Why", "Lost perfect: never on the fish",
        "Lost", "Lost 888", "Rate", "100%", "Last20", "Last 20: 100%", "RodPerfect", RodShortName() " perfect 88,888",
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
        case "Perfect": return "Perfect " stats.perfect (compact || !stats.caught ? ""
            : " (" Round(100 * stats.perfect / stats.caught) "% of catches)")
        case "RodPerfect": return RodShortName() " perfect " Commas(RodTally().perfect)
        case "Why": return (compact ? "Lost perfect: " : "Last lost perfect: ") WhyShort(stats.lastWhy)
        case "Rate": return (compact ? "" : "Rate ") Rate()
        case "Last20": return "Last 20: " LastRate()
        case "Recasts": return "Recasts " stats.recasts
        case "Streak": return "Streak " stats.streak (compact ? "" : " (best " stats.best ")")
        case "PerHour": return compact ? PerHour() "/h" : "Per hour " PerHour()
        case "Time": return (compact ? "" : "Time ") Clock(SessionMs())
        case "ReelTime": return "Reel " AverageSeconds(stats.reelMs, stats.reelCount)
        case "BiteWait": return "Bite wait " AverageSeconds(stats.waitMs, stats.waitCount)
    }
    return cfg.ActiveProfile ", " (cfg.CastStyle = 2 ? "Long" : "Quick") ", "
        . (UsingSmart() ? "smart reel" : "lead " cfg.LeadMs)
}

; With "hide when Roblox isn't in front" on, it also shows while a macro window is in use
PanelWanted() => ((cfg.ShowStatus && !cfg.MiniMode) || preview.Has("Theme")) && (!cfg.HideAway || WinActive(Game) || WinActive("ahk_pid " myPid)) ? true : false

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
    BuildStreak()
    BuildRodBox()
    BuildPill()
    Critical wasCritical
}

ShowPanel() {
    if !panel
        return
    if !PanelWanted() {
        panel.Hide()
        Vanish("panel")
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
    KeepOnScreen(&x, &y, width, height)
    Appear("panel", panel, "NoActivate x" x " y" y " w" width " h" height)
}

; Clicks pass through while fishing; the rest of the time you can drag them
SetClickThrough() {
    for window in [panel, live.win, earn.win, combo.win, rodBox.win, pill.win] {
        if window
            WinSetExStyle((running && !paused) ? "+0x20" : "-0x20", window)
    }
}

PanelMouseDown(wParam, lParam, msg, hwnd) {
    for window in [panel, live.win, earn.win, combo.win, rodBox.win, pill.win] {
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
    if (combo.win && hwnd = combo.win.Hwnd) {
        WinGetPos &x, &y, , , combo.win
        cfg.StreakX := x
        cfg.StreakY := y
        IniWrite x, iniPath, "Settings", "StreakX"
        IniWrite y, iniPath, "Settings", "StreakY"
    }
    if (rodBox.win && hwnd = rodBox.win.Hwnd) {
        WinGetPos &x, &y, , , rodBox.win
        cfg.RodBoxX := x
        cfg.RodBoxY := y
        IniWrite x, iniPath, "Settings", "RodBoxX"
        IniWrite y, iniPath, "Settings", "RodBoxY"
    }
    if (pill.win && hwnd = pill.win.Hwnd) {
        WinGetPos &x, &y, , , pill.win
        cfg.MiniX := x
        cfg.MiniY := y
        IniWrite x, iniPath, "Settings", "MiniX"
        IniWrite y, iniPath, "Settings", "MiniY"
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
    ui.dot.SetFont(size " norm c" theme.%kind%, "Segoe UI")
    ui.state.SetFont(size " bold c" theme.%kind%, "Segoe UI")    ; full font, or it shrinks
    ui.state.Value := text
    Critical wasCritical
}

; Update the "press X" wording after the keys change
RefreshStateText() {
    if (paused && !mouseWatch.on)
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
    for box in ui.tiles {
        parts := TileParts(box.id)
        SetText(box.value, parts[1])
        SetText(box.caption, parts[2])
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
    live.canvas := 0
    if live.win {
        live.win.Destroy()
        live.win := 0
    }
    live.lines := []
    if (cfg.LiveView || preview.Has("LiveTheme")) {
        theme := ColourFor("LiveTheme")
        window := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x08000000")
        window.BackColor := theme.bg
        full := Sized(360)
        window.SetFont(FontSize(10) " bold c" theme.good, "Segoe UI")
        window.AddText("x12 y8 w" full, "Live view")
        y := 8 + Sized(23)
        if cfg.ReelTrack {
            ; painted over by PaintTrack
            live.canvas := window.AddText("x12 y" y " w" full " h" Sized(44) " Background" theme.bg, "")
            y += Sized(44) + 6
        }
        ; one pair of controls per line, so only the lines that change are redrawn
        names := Sized(84)
        Loop 12 {
            window.SetFont(FontSize(9) " norm c" theme.muted, "Segoe UI")
            label := window.AddText("x12 y" y " w" names " h" Sized(18), "")
            window.SetFont(FontSize(9) " norm c" theme.text, "Segoe UI")
            value := window.AddText("x" (12 + names) " y" y " w" (full - names) " h" Sized(18), "")
            live.lines.Push({label: label, value: value})
            y += Sized(18)
        }
        window.SetFont(FontSize(8) " norm c" theme.muted, "Segoe UI")
        window.AddText("x12 y" (y + 2) " w" full " h" Sized(17), "Drag me while stopped or paused.")
        live.edge := window.AddText("x0 y0 w" (full + 24) " h3 Background" theme.good, "")
        live.win := window
        live.width := full + 24
        live.height := y + Sized(17) + 8
        live.painted := 0
        ShowLive()
        SetClickThrough()
        UpdateLive()
    } else {
        Vanish("live")
    }
    Critical wasCritical
}

LiveWanted() => ((cfg.LiveView && !cfg.MiniMode) || preview.Has("LiveTheme")) && !testWin
    && (!cfg.HideAway || WinActive(Game) || WinActive("ahk_pid " myPid)) ? true : false

ShowLive() {
    if !live.win
        return
    if !LiveWanted() {
        live.win.Hide()
        Vanish("live")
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
    KeepOnScreen(&x, &y, live.width, live.height)
    live.painted := 0
    Appear("live", live.win, "NoActivate x" x " y" y " w" live.width " h" live.height)
}

UpdateLive() {
    if (!live.win || BeingDragged())
        return
    wasCritical := A_IsCritical
    Critical
    if (LiveWanted() != (DllCall("IsWindowVisible", "Ptr", live.win.Hwnd) ? true : false))
        ShowLive()
    if LiveWanted() {
        for index, text in LiveText() {
            parts := SplitLine(text, "Reel")
            SetText(live.lines[index].label, parts[1])
            SetText(live.lines[index].value, parts[2])
        }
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
        if reelPlan.smart && !reel.fell
            position .= ",  smart"
        percent := ProgressSpeed()
        if (reel.progress >= 0)
            gauge := "Progress:  " Round(reel.progress * 100) "%" (reel.eta = "" ? "" : ",  " reel.eta)
                . (percent = "" ? "" : "  (" (percent > 0 ? "+" : "") percent "%)")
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
    earn.goals := []
    earn.goalsAt := 0
    if (cfg.EarnPanel || preview.Has("EarnTheme")) {
        theme := ColourFor("EarnTheme")
        window := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x08000000")
        window.BackColor := theme.bg
        full := Sized(256)
        window.SetFont(FontSize(10) " bold c" theme.good, "Segoe UI")
        window.AddText("x12 y8 w" full, "Earnings")
        y := 8 + Sized(23)
        names := Sized(108)
        for item in EarnList() {
            key := "Earn" item[1]
            if !cfg.%key%
                continue
            window.SetFont(FontSize(9) " norm c" theme.muted, "Segoe UI")
            label := window.AddText("x12 y" y " w" names " h" Sized(19) " 0x200 Background" theme.field, "")
            window.SetFont(FontSize(9) " bold c" theme.text, "Segoe UI")
            value := window.AddText("x" (12 + names) " y" y " w" (full - names) " h" Sized(19)
                . " Right 0x200 Background" theme.field, "")
            earn.rows.Push({id: item[1], label: label, value: value})
            y += Sized(19) + 2
        }
        if cfg.GoalsBox {
            for kind in GoalList() {
                y += 4
                window.SetFont(FontSize(9) " norm c" theme.muted, "Segoe UI")
                label := window.AddText("x12 y" y " w" Sized(150) " h" Sized(17), "")
                window.SetFont(FontSize(9) " bold c" theme.good, "Segoe UI")
                value := window.AddText("x" (12 + Sized(150)) " y" y " w" (full - Sized(150)) " h" Sized(17) " Right", "")
                bar := window.AddProgress("x12 y" (y + Sized(18)) " w" full " h" Sized(5) " Range0-1000 c" theme.good
                    . " Background" theme.field, 0)
                earn.goals.Push({kind: kind, label: label, value: value, bar: bar})
                y += Sized(18) + Sized(5) + 2
            }
        }
        window.SetFont(FontSize(8) " norm c" theme.muted, "Segoe UI")
        window.AddText("x12 y" (y + 2) " w" full " h" Sized(17), "C$ goes up when you sell fish.")
        earn.edge := window.AddText("x0 y0 w" (full + 24) " h3 Background" theme.good, "")
        earn.win := window
        earn.width := full + 24
        earn.height := y + Sized(17) + 8
        ShowEarn()
        SetClickThrough()
        UpdateEarn()
    } else {
        Vanish("earn")
    }
    Critical wasCritical
}

EarnWanted() => ((cfg.EarnPanel && !cfg.MiniMode) || preview.Has("EarnTheme")) && !testWin
    && (!cfg.HideAway || WinActive(Game) || WinActive("ahk_pid " myPid)) ? true : false

ShowEarn() {
    if !earn.win
        return
    if !EarnWanted() {
        earn.win.Hide()
        Vanish("earn")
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
    KeepOnScreen(&x, &y, earn.width, earn.height)
    Appear("earn", earn.win, "NoActivate x" x " y" y " w" earn.width " h" earn.height)
}

UpdateEarn() {
    if (!earn.win || BeingDragged())
        return
    wasCritical := A_IsCritical
    Critical
    if (EarnWanted() != (DllCall("IsWindowVisible", "Ptr", earn.win.Hwnd) ? true : false))
        ShowEarn()
    if EarnWanted() {
        for row in earn.rows {
            parts := SplitLine(EarnText(row.id), "")
            SetText(row.label, "  " parts[1])
            SetText(row.value, parts[2] "  ")
        }
        if (earn.goals.Length && A_TickCount >= earn.goalsAt) {
            earn.goalsAt := A_TickCount + 2000
            for goal in earn.goals {
                info := GoalInfo(goal.kind)
                SetText(goal.label, goal.kind = "Level" ? "Goal: level " Commas(info.target)
                    : goal.kind = "Money" ? "Goal: " Commas(info.target) " C$" : "Goal: " Commas(info.target) " fish")
                SetText(goal.value, info.short)
                goal.bar.Value := Round(1000 * info.part)
            }
        }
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
    if (!WinActive(Game) || (cfg.AutoNav && NavBoxShowing()))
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
    roles := Map()
    ; three columns. The longest is added last, so what follows sits just under it.
    ; Each entry: column, heading, how far across, how wide.
    for column in [["luck", "Luck boosts", 0, 250], ["plain", "Everyday weather", 550, 140],
        ["other", "Other bonuses", 260, 280]] {
        weatherWin.SetFont("s9 bold")
        heading := weatherWin.AddText((A_Index = 1 ? "xm y+12 Section" : "xs+" column[3] " ys") " w" column[4], column[2])
        roles[heading.Hwnd] := "title"
        weatherWin.SetFont("s9 norm")
        for item in WeatherList() {
            if (item[4] != column[1])
                continue
            key := "Wx" item[1]
            ; everyday weather needs no note, they give no bonus
            label := item[2] (column[1] = "plain" ? "" : " - " EffectText(item)) (known.Has(item[1]) ? "" : "  *")
            tick := AddTick(weatherWin, "xs+" column[3] " y+6", cfg.%key%, label, 0, column[4] - 22)
            ticks[key] := tick.box
        }
    }
    footnote := weatherWin.AddText("xm y+14 w690", "* The macro hasn't learned this icon yet. The first time it appears "
        . "you'll be asked to name it here, and it is recognised from then on.")
    roles[footnote.Hwnd] := "muted"
    tick := AddTick(weatherWin, "xm y+10", cfg.WxNew, "Tell me when an icon it doesn't know appears", 0)
    ticks["WxNew"] := tick.box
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
    PaintWindow(weatherWin, book.colours, roles)
    PopIn(weatherWin)
}

CloseWeather() {
    global weatherWin
    if weatherWin {
        ForgetClicks(weatherWin.Hwnd)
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
    theme := PopupColours()
    win := Gui(options, title)
    win.BackColor := theme.bg
    win.SetFont("s10 norm c" theme.text, "Segoe UI")
    themedWins[win.Hwnd] := theme
    return win
}

CloseWindows() {
    CloseSummary()
    CloseHelp()
    CloseSettings()
    CloseChecklist()
    CloseSelfTest()
    CloseRare()
    CloseActivity()
    CloseNews()
}

SummaryText() {
    text := "Time fishing:  " Clock(SessionMs())
        . "`nCaught:  " stats.caught
        . "`nPerfect catches:  " stats.perfect
        . (stats.caught ? "  (" Round(100 * stats.perfect / stats.caught) "% of catches)" : "")
        . (MainReason() != "" ? "`nPerfect mostly lost to:  " MainReason() : "")
        . "`nPerfect with " cfg.ActiveProfile " (all time):  " Commas(RodTally().perfect)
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
        . "`nLead " cfg.LeadMs ", fish prediction " cfg.FishLeadMs ", hover " cfg.HoverPx
        . "`n`n" LearningText()
    changes := TuneText("`n  ")
    if (changes != "")
        text .= "`n`nChanges kept this session:`n  " changes
    else if stats.tuneTried
        text .= "`n`nTried " stats.tuneTried " setting changes and kept none."
    return text
}

; page 1 is this session, 2 the records, 3 the top 15
; The stats window. Pages: 1 this session, 2 records, 3 top 15, 4 Exp efficiency, 5 perfect
; catches, 6 over time, 7 rods and days, 8 goals, 9 cycle times, 10 rare catches
ShowSummary(page := 1, options := "NoActivate") {
    global summaryWin
    CloseSummary()
    summaryWin := ThemedWindow("Stats and progress")
    theme := PopupColours()
    view := {page: page, theme: theme, parts: [], navs: Map(), titles: [], texts: [], bottoms: [],
        bars: [], spot: Map(), targets: Map()}
    Loop 10 {
        view.parts.Push([])
        view.titles.Push("")
        view.texts.Push("")
        view.bottoms.Push(0)
    }
    ; the list of pages down the left
    summaryWin.AddText("x0 y3 w132 h7 Background" theme.side, "")
    navY := 10
    for entry in [[1, "This session"], [6, "Over time"], [7, "Rods and days"], [8, "Goals"], [9, "Cycle times"],
        [2, "Records"], [3, "Top 15"], [4, "Exp efficiency"], [5, "Perfect catches"], [10, "Rare catches"]] {
        summaryWin.SetFont("s9 norm c" theme.muted, "Segoe UI")
        bar := summaryWin.AddText("x0 y" navY " w3 h30 Background" theme.side, "")
        item := summaryWin.AddText("x3 y" navY " w129 h30 0x200 Background" theme.side, "    " entry[2])
        view.navs[entry[1]] := {bar: bar, item: item}
        view.bars.Push(bar)
        view.spot[entry[1]] := view.bars.Length
        Clickable(summaryWin, item, 0, ShowPage.Bind(view, entry[1]))
        navY += 30
    }
    summaryWin.SetFont("s13 bold c" theme.good, "Segoe UI")
    view.heading := summaryWin.AddText("x148 y12 w440 h28 0x80", "")
    HubSession(view)
    HubRecords(view)
    HubTop(view)
    HubExp(view)
    HubPerfect(view)
    HubTime(view)
    HubRods(view)
    HubGoals(view)
    HubCycle(view)
    HubRare(view)
    ; the buttons go below the tallest page
    bottom := navY
    for each in view.bottoms
        bottom := Max(bottom, each)
    summaryWin.AddText("x0 y" navY " w132 h" (bottom + 48 - navY) " Background" theme.side, "")
    summaryWin.SetFont("s9 norm c" theme.text, "Segoe UI")
    copy := summaryWin.AddButton("x148 y" (bottom + 10) " w100 h28", "Copy")
    copy.OnEvent("Click", (*) => CopySummary(copy, "Fisch - " view.titles[view.page] "`n" view.texts[view.page]))
    summaryWin.AddButton("x+8 yp w100 h28", "Close").OnEvent("Click", (*) => DismissSummary())
    if (IsProblem(stopReason) && !running)
        summaryWin.AddButton("x+8 yp w100 h28", "Stop alarm").OnEvent("Click", (*) => StopAlarm())
    view.copy := copy
    ; how full each bar should end up, for the growing animation
    for parts in view.parts {
        for part in parts {
            if (part.Type = "Progress")
                view.targets[part.Hwnd] := part.Value
        }
    }
    ShowPage(view, page)
    summaryWin.OnEvent("Close", (*) => DismissSummary())
    PopIn(summaryWin, options " w602 h" (bottom + 48))
    StartGrow(view)
}

ShowPage(view, page, *) {
    previous := view.page
    onScreen := DllCall("IsWindowVisible", "Ptr", summaryWin.Hwnd)
    changed := onScreen && previous != page
    glide := changed && cfg.GlideMenu
    FinishGrow()
    view.page := page
    theme := view.theme
    view.heading.Value := view.titles[page]
    view.copy.Text := "Copy"
    for index, parts in view.parts {
        for part in parts
            part.Visible := (index = page)
    }
    for index, nav in view.navs {
        chosen := index = page
        nav.bar.Opt("Background" ((chosen && !glide) ? theme.good : theme.side))
        nav.item.Opt("Background" (chosen ? theme.field : theme.side))
        nav.item.SetFont("s9 " (chosen ? "bold c" theme.text : "norm c" theme.muted), "Segoe UI")
        nav.bar.Redraw()
        nav.item.Redraw()
    }
    if glide
        StartGlide(summaryWin, view.bars, view.spot[previous], view.spot[page], theme.side, theme.good)
    else
        StopGlide()
    if changed
        StartGrow(view)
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
        ForgetClicks(summaryWin.Hwnd)
        StopGlide()
        StopGrow()
        summaryWin.Destroy()
        summaryWin := 0
    }
}

; A plain window rather than a message box, so it never holds up the macro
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
    theme := PopupColours()
    helpWin.SetFont("s12 bold c" theme.good, "Segoe UI")
    helpWin.AddText("x14 y12 w460 h24", "Keys")
    y := CardAt(helpWin, [], 14, 40, 460, PrettyKey(cfg.KeyStart) "  -  start a session, or end it and see the summary`n"
        . PrettyKey(cfg.KeyPause) "  -  pause or resume (keeps your counts and clock)`n"
        . PrettyKey(cfg.KeySettings) "  -  settings and rod profiles`n"
        . PrettyKey(cfg.KeyMini) "  -  mini mode: swap the boxes for one small pill, and back`n"
        . PrettyKey(cfg.KeyHelp) "  -  this help`n"
        . PrettyKey(cfg.KeyQuit) "  -  close the macro", theme)
    helpWin.SetFont("s12 bold c" theme.good, "Segoe UI")
    helpWin.AddText("x14 y" (y + 10) " w460 h24", "Good to know")
    y := CardAt(helpWin, [], 14, y + 38, 460, "Before starting: equip your rod and press \ (# on a UK keyboard) to turn on UI navigation.`n"
        . "Clicking away from Roblox pauses. Click back in and press " PrettyKey(cfg.KeyPause) ".`n"
        . "Pressing / to chat pauses too. Send your message, then press " PrettyKey(cfg.KeyPause) ".`n"
        . "Drag the status panel, live view, earnings box, streak counter, rod counter or mini pill while stopped or paused to move them.`n"
        . "All-time totals are kept in fisch_totals.ini, history in fisch_history.csv.`n"
        . "What it learns about reeling is kept in fisch_learning.ini, one part for each rod profile.`n"
        . "Failure screenshots are saved in the fisch_failures folder, new highest weights in fisch_catches.`n"
        . "The activity log (tray menu, or Settings, Data) lists what the macro did lately. Backups are kept in fisch_backups.", theme)
    y := CardAt(helpWin, [], 14, y + 10, 460, TotalsText() "`n" RodTotalsText() "`n`nVersion " version, theme)
    helpWin.SetFont("s9 norm c" theme.text, "Segoe UI")
    helpWin.AddButton("x14 y" (y + 12) " w100 h28", "Checklist").OnEvent("Click", (*) => ShowChecklist())
    helpWin.AddButton("x+8 yp w100 h28", "Self-test").OnEvent("Click", (*) => StartSelfTest())
    helpWin.AddButton("x+8 yp w100 h28", "Records").OnEvent("Click", (*) => ShowRecords())
    helpWin.AddButton("x+8 yp w100 h28 Default", "Close").OnEvent("Click", (*) => CloseHelp())
    helpWin.OnEvent("Close", (*) => CloseHelp())
    helpWin.OnEvent("Escape", (*) => CloseHelp())
    PopIn(helpWin, "w488 h" (y + 52))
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
    field := PopupColours().field
    checkWin.SetFont("s12 bold c" PopupColours().good)
    checkWin.AddText("xm w430", "Before you start")
    checkWin.SetFont("s10 norm c" PopupColours().text)
    rows.open := checkWin.AddText("xm w430 h26 0x200 Background" field, "")
    rows.size := checkWin.AddText("xm y+4 w430 h26 0x200 Background" field, "")
    rows.rod := checkWin.AddText("xm y+4 w430 h26 0x200 Background" field, "")
    tick := AddTick(checkWin, "xm", 0, "I pressed \ (# on UK) in Roblox and UI navigation is on (tick this)", 0, 408)
    rows.nav := tick.box
    checkWin.AddText("xm w430 c" PopupColours().muted, "Check now briefly switches to Roblox to look at the screen.")
    checkWin.AddButton("xm w100 Default", "Check now").OnEvent("Click", (*) => CheckNow(rows))
    checkWin.AddButton("x+8 yp w100", "Done").OnEvent("Click", (*) => CloseChecklist())
    checkWin.OnEvent("Close", (*) => CloseChecklist())
    FillChecklist(rows, -2)
    PopIn(checkWin)
}

; spot: where the hotbar outline is, -1 if none, -2 if not looked yet
FillChecklist(rows, spot) {
    open := WinExist(Game)
    rows.open.Value := (open ? "   [OK]  " : "   [  ]  ") "Roblox is open"
    w := 0
    h := 0
    if open
        WinGetClientPos ,, &w, &h, Game
    good := Abs(w - 1920) <= 8 && Abs(h - 1080) <= 8
    rows.size.Value := (good ? "   [OK]  " : "   [  ]  ") "Game window is 1920x1080"
        . (w > 400 ? " (it is " w "x" h ")" : " (can't tell while minimised)")
    if (spot = -2)
        rows.rod.Value := "   [  ]  Rod equipped - press Check now"
    else if (spot < 0)
        rows.rod.Value := "   [  ]  Rod equipped - no hotbar slot looks selected"
    else
        rows.rod.Value := "   [OK]  A hotbar slot is selected (make sure it's your rod)"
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
    testWin.SetFont("s12 bold c" PopupColours().good)
    testWin.AddText("xm w380", "Self-test")
    testWin.SetFont("s10 norm c" PopupColours().text)
    testText := testWin.AddText("xm w380 h470 Background" PopupColours().field, "Starting...")
    testWin.AddText("xm w380", "Outlines: red = fish line, green = bar, blue = progress,`n"
        . "yellow = SHAKE, pink = selected hotbar slot.")
    testWin.AddText("xm w380 c" PopupColours().muted, "Click on Roblox so it can look. It never clicks or types.")
    testWin.AddButton("xm w100", "Close").OnEvent("Click", (*) => CloseSelfTest())
    testWin.OnEvent("Close", (*) => CloseSelfTest())
    PopIn(testWin, "NoActivate x20 y150")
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
    global settingsWin, book
    StopAlarm()
    SetPaused(true)
    if settingsWin {
        settingsWin.Show()
        return
    }
    settingsWin := Gui("+AlwaysOnTop", "Fisch macro settings")
    settingsWin.SetFont("s9 norm", "Segoe UI")
    controls := Map()
    titles := ["Reeling", "Learning", "Casting", "Stops", "Display", "Appearance", "Sounds", "Voice",
        "Extras", "Catches", "Rods", "Discord", "Keys", "Advanced", "Data", "Earnings", "Progress", "Auto-pause"]
    ; everything the window needs to switch pages, search and change colour
    book := {titles: titles, pages: [], index: [], navs: [], bars: [], samples: [], hits: []}
    book.role := Map()        ; how to colour each control
    book.seen := Map()        ; controls already given to a page
    book.pageOf := Map()
    book.page := 0            ; the page being built
    book.shown := 0           ; the page on screen
    book.results := titles.Length + 1
    book.lit := 0             ; a search result being pointed at
    book.colours := MenuColours()

    ; ---------- Along the top: the rod profile, and the search box on the right ----------
    profiles := ProfileList()
    chosen := 1
    for index, entry in profiles {
        if (entry = cfg.ActiveProfile)
            chosen := index
    }
    settingsWin.AddText("x14 y16", "Rod profile")
    picker := settingsWin.AddDropDownList("x+8 yp-4 w160 Choose" chosen, profiles)
    picker.OnEvent("Change", (*) => PickProfile(picker, controls, before))
    settingsWin.AddButton("x+8 yp-1 w58", "New").OnEvent("Click", (*) => NewProfile(controls, before))
    settingsWin.AddButton("x+6 yp w58", "Rename").OnEvent("Click", (*) => RenameProfile(controls, before))
    settingsWin.AddButton("x+6 yp w58", "Delete").OnEvent("Click", (*) => DeleteProfile())
    book.search := settingsWin.AddEdit("x476 y12 w200 h23", "")
    hint := "Search settings"
    SendMessage(0x1501, 1, StrPtr(hint), book.search.Hwnd)     ; the grey words in the empty box
    book.search.OnEvent("Change", (*) => SearchTyped())
    Findable(picker, "Rod profile (top of the window)", "switch new rename delete")
    note := AddNote("x14 y44 w662", "Settings marked * are saved for the rod profile (switching saves your "
        . "changes). You can click a slider's number to type your own.")
    note.GetPos(, &noteTop, , &noteHigh)
    top := noteTop + noteHigh + 9
    AddBlock("x0 y" (top - 1) " w690 h1", "line")

    ; ---------- Down the left: the pages ----------
    AddBlock("x0 y" top " w150 h6", "side")
    y := top + 6
    for index, title in titles {
        bar := settingsWin.AddText("x0 y" y " w3 h28", "")
        item := settingsWin.AddText("x3 y" y " w147 h28 +0x200", "     " title)
        book.role[bar.Hwnd] := "keep"
        book.role[item.Hwnd] := "keep"
        book.bars.Push(bar)
        book.navs.Push(item)
        Clickable(settingsWin, item, 0, GoToPage.Bind(index))
        y += 28
    }
    navBottom := y
    book.marker := AddBlock("x158 y" top " w4 h18 Hidden", "accent")
    for hwnd, ctl in settingsWin
        book.seen[hwnd] := true

    PageStart(1, top)
    AddSliderRow(controls, "LeadMs", "Reel lead *", 40, 300,
        "How early the bar starts braking. Bar overshoots the fish: raise it. Bar lags behind: lower it.")
    AddSliderRow(controls, "FishLeadMs", "Fish prediction *", 0, 200,
        "How far ahead it guesses where the fish is going. Lower it for fish that change direction a lot.")
    AddSliderRow(controls, "HoverPx", "Hover zone *", 0, 30,
        "How close (in pixels) counts as on target. Inside this it taps to hold the bar still.")
    AddSliderRow(controls, "EdgePercent", "End-of-track pinning *", 0, 150,
        "When the fish is near either end, push the bar fully into that end. Higher starts sooner.")
    AddCheckRow(controls, "HasSlash", "This rod has slash *",
        "The rod, or an enchant on it, can slash the progress bar for a boost. The reel-finished wait is still shortened, but more carefully.")
    AddNote("xs y+20 w460", "The macro can improve these itself: see the Learning page. "
        . "While smart reeling is in use, only end-of-track pinning (and fish prediction, if learning how "
        . "the fish moves is off) apply.")
    PageEnd()

    PageStart(2, top)
    AddCheckRow(controls, "LearnBar", "Smart reeling: learn how the bar moves",
        "Steers using what it learns about your bar. Only used once it does better on your own reels.")
    AddCheckRow(controls, "LearnFish", "Learn how the fish moves",
        "Smart reeling learns how far ahead to aim, and adjusts to each fish.")
    AddCheckRow(controls, "TuneSmart", "Fine-tune smart reeling", "")
    AddCheckRow(controls, "TuneLead", "Tune reel lead", "")
    AddCheckRow(controls, "TuneFish", "Tune fish prediction", "")
    AddCheckRow(controls, "TuneHover", "Tune hover zone", "")
    AddCheckRow(controls, "TuneEdge", "Tune end-of-track pinning",
        "Tuning tries a change on every other reel and keeps it only if it does better.")
    AddSliderRow(controls, "TestReels", "Longest test (reels each way)", 8, 100,
        "For the tuning tests. More gives a fairer test but learns more slowly.")
    AddCheckRow(controls, "CatchEta", "Estimate the time to catch",
        "Uses the progress bar and the Progress Speed line. Shown on the status panel.")
    AddCheckRow(controls, "RecordReels", "Keep recent reel recordings (used by the report)", "")
    status := settingsWin.AddText("xs y+12 w460 h80", LearningText())
    Findable(status, "What has been learned so far", "status smart reeling")
    AddAction("xs y+6 w170 h26", "Undo last change", (*) => UndoTune(controls, before), "tuning")
    AddAction("x+8 yp w170 h26", "Forget this rod's learning", (*) => ForgetPressed(controls, before), "reset")
    AddAction("x+8 yp w100 h26", "Recordings", (*) => OpenRecordings(), "reel data folder")
    AddAction("xs y+8 w170 h26", "Pack a report to send", (*) => PackReport(), "recordings file claude check reeling")
    AddCheckRow(controls, "AutoSpeed", "Shorten waits automatically",
        "Trims fixed waits between catches; goes back if casts get missed.")
    for row in [["SpeedRecast", "Pause before recast"], ["SpeedFirst", "Giving up on a cast with no bite"],
        ["SpeedReel", "Deciding a reel has finished"]] {
        name := row[1]
        tick := AddTick(settingsWin, "xs+22 y+6", cfg.%name%, row[2], book.page)
        controls[name] := tick.box
        Findable(tick.words, "Shorten: " row[2], "waits automatically faster speed")
    }
    AddAction("xs y+10 w170 h26", "Start the waits over", (*) => PaceStartOver(), "reset shorten faster")
    AddAction("x+8 yp w170 h26", "See the cycle times", (*) => ShowRecords(9), "waits speed time saved")
    PageEnd()

    PageStart(3, top)
    words := settingsWin.AddText("xs y+14 w170", "Cast style *")
    controls["CastStyle"] := settingsWin.AddDropDownList("x+6 yp-3 w220 Choose" (cfg.CastStyle = 2 ? 2 : 1), ["Quick", "Long"])
    Findable(words, "Cast style", "quick long")
    AddSliderRow(controls, "CastHoldMs", "Quick cast hold (ms) *", 30, 600,
        "How long the mouse is held for a quick cast.")
    AddSliderRow(controls, "LongCastMs", "Long cast hold (ms) *", 200, 2000,
        "How long the mouse is held when cast style is Long.")
    AddSliderRow(controls, "RecastDelayMs", "Pause before recast (ms)", 0, 3000,
        "Wait after a reel ends before casting again. Raise it if casts get missed.")
    AddSliderRow(controls, "FirstShakeMs", "Wait for first SHAKE (ms) *", 1000, 20000,
        "If no SHAKE appears in this time, the line is cast again.")
    AddNote("xs y+14 w460", "Shortening waits automatically is on the Learning page.")
    words := settingsWin.AddText("xs y+14 w170", "Shake method")
    controls["ShakeMode"] := settingsWin.AddDropDownList("x+6 yp-3 w220 Choose" (cfg.ShakeMode = 2 ? 2 : 1),
        ["Enter, click as backup", "Click only"])
    Findable(words, "Shake method", "enter click")
    AddCheckRow(controls, "AutoNav", "Keep UI navigation on",
        "Checks before each shake, using the \ key (# on UK) and Roblox's box in the bottom right.")
    AddSliderRow(controls, "ZoomOutSteps", "Camera zoom steps", 0, 30,
        "How many times O is tapped after going into first person.")
    redo := AddAction("xs y+14 w170 h26", "Redo camera setup", (*) => RedoCamera(redo), "zoom first person")
    AddNote("x+8 yp+5 w280", "Happens next time you start or resume.")
    PageEnd()

    PageStart(4, top)
    AddSliderRow(controls, "SafetyRecasts", "Safety stop after", 0, 50,
        "Stops after this many casts in a row with no reel. 0 turns it off.")
    AddSliderRow(controls, "StopAfterMinutes", "Stop after minutes", 0, 720,
        "Ends the session after this much fishing time. 0 turns it off.")
    AddSliderRow(controls, "StopAfterCatches", "Stop after catches", 0, 5000,
        "Ends the session after this many fish. 0 turns it off.")
    AddCheckRow(controls, "BaitStop", "Stop when bait gets low", "")
    AddSliderRow(controls, "BaitStopAt", "Stop at this much bait", 0, 100,
        "Ends the session when this many or fewer are left. 0 = fish until it runs out.")
    AddCheckRow(controls, "AutoRecast", "Keep fishing", "Untick to stop after a single cast.")
    AddCheckRow(controls, "RodCheck", "Check the rod is still equipped",
        "Looks for the white outline on your hotbar. Warns, then stops, if it disappears.")
    words := settingsWin.AddText("xs y+14 w170", "Rod's equip key *")
    controls["EquipKey"] := settingsWin.AddEdit("x+6 yp-3 w40 Limit1 Center",
        StrLen(cfg.EquipKey) = 1 ? StrUpper(cfg.EquipKey) : "")
    AddNote("xs y+3 w460", "If the rod comes off, this key puts it back before giving up. Leave empty to not re-equip.")
    Findable(words, "Rod's equip key", "re-equip hotbar")
    AddCheckRow(controls, "DisconnectCheck", "Stop on a disconnect",
        "Stops on the Disconnected pop-up, the loading screen or the press-any-key screen.")
    PageEnd()

    PageStart(5, top)
    AddCheckRow(controls, "ShowStatus", "Show status panel", "You can drag it while stopped or paused.")
    AddCheckRow(controls, "HideAway", "Hide the panel when Roblox isn't in front", "It comes back when you return.")
    AddCheckRow(controls, "CompactPanel", "Compact one-line panel", "A slim version with the keys and warnings underneath.")
    AddCheckRow(controls, "MiniMode", "Mini mode", "One small pill instead of all the boxes. " PrettyKey(cfg.KeyMini) " swaps any time.")
    AddSliderRow(controls, "PanelOpacity", "Panel solidness (%)", 30, 100, "")
    AddSliderRow(controls, "TextSize", "Panel text size (%)", 80, 160, "")
    ; the rod counter's settings share one line to keep this page short
    tickA := AddTick(settingsWin, "xs y+14", cfg.RodBox, "Rod perfect counter", book.page)
    controls["RodBox"] := tickA.box
    Findable(tickA.words, "Rod perfect counter",
        "A box like the streak counter, for the rod profile in use. Drag it while stopped or paused.")
    tickB := AddTick(settingsWin, "x+22 yp-1", cfg.RodBoxStreak, "Show its streak, not the total", book.page)
    controls["RodBoxStreak"] := tickB.box
    Findable(tickB.words, "Rod counter shows the perfect streak",
        "Perfect catches in a row with this rod, in the streak counter's colours. Each rod keeps its own streak and best.")
    AddAction("x+22 yp-4 w100 h26", "Put it back", (*) => PutRodBoxBack(), "rod perfect streak counter box position reset")
    AddSliderRow(controls, "RodBoxSize", "Rod counter size (%)", 60, 250, "")
    rodSizeRow := controls["RodBoxSize"]
    rodSizeRow.slider.OnEvent("Change", (*) => TryRodBoxSize(rodSizeRow))
    rodSizeRow.box.OnEvent("Change", (*) => TryRodBoxSize(rodSizeRow))
    heading := settingsWin.AddText("xs y+16 w170", "What the panel shows")
    book.role[heading.Hwnd] := "title"
    settingsWin.AddText("x+6 yp w80", "Full panel")
    settingsWin.AddText("x+6 yp w80", "One line")
    for item in statList {
        full := "Full" item[1]
        mini := "Mini" item[1]
        words := settingsWin.AddText("xs y+4 w170", item[2])
        controls[full] := settingsWin.AddCheckbox("x+6 yp w18 h18 Checked" (cfg.%full% ? 1 : 0), "")
        controls[mini] := settingsWin.AddCheckbox("x+68 yp w18 h18 Checked" (cfg.%mini% ? 1 : 0), "")
        Findable(words, "Panel shows: " item[2], "what the panel shows full one line")
    }
    PageEnd()

    PageStart(6, top)
    names := []
    for theme in themes
        names.Push(theme.name)
    for row in [["MenuTheme", "This settings menu"], ["Theme", "Status panel and mini pill"], ["LiveTheme", "Live view"],
        ["EarnTheme", "Earnings box"], ["StreakTheme", "Streak counter"], ["RodBoxTheme", "Rod counter"], ["PopupTheme", "Pop-ups and reel graph"]] {
        name := row[1]
        words := settingsWin.AddText("xs y+18 w170", row[2])
        choice := settingsWin.AddDropDownList("x+6 yp-4 w200 r15 Choose" ThemeNumber(cfg.%name%), names)
        sample := settingsWin.AddText("x+10 yp w46 h23 +0x200 Center Border", "Aa")
        strip := settingsWin.AddText("x+0 yp w8 h23", "")
        book.role[sample.Hwnd] := "keep"
        book.role[strip.Hwnd] := "keep"
        book.samples.Push({choice: choice, sample: sample, strip: strip})
        choice.OnEvent("Change", ColourPicked.Bind(name))
        controls[name] := choice
        Findable(words, "Colour: " row[2], "theme scheme")
    }
    AddNote("xs y+16 w460", "Each one changes as soon as you pick it, and a window that is switched off "
        . "appears while you try it. Press Save to keep your colours, or Cancel to put the old ones back.")
    AddAction("xs y+14 w220 h26", "Match them all to the menu", (*) => MatchColours(controls), "same colour theme")
    AddCheckRow(controls, "SoftWindows", "Rounded corners and gentle fade-ins",
        "For the panel, live view, earnings box, streak and rod counters and pop-ups.")
    heading := settingsWin.AddText("xs y+16 w460", "Animations")
    book.role[heading.Hwnd] := "title"
    ; two to a line
    for index, row in [["GlideMenu", "Gliding highlight in side lists", "glide slide marker menu"],
        ["GrowBars", "Bars grow on the stats pages", "growing charts"],
        ["FxSweep", "Light sweep on top edges", "shine band"], ["FxBreathe", "Breathing background", "fade glow"],
        ["FxPulse", "Pulse for catches and warnings", "flash lost fish"],
        ["FxBubbles", "Bubbles behind the reel track", "live view"]] {
        name := row[1]
        tick := AddTick(settingsWin, Mod(index, 2) ? "xs y+10" : "xs+240 yp-1", cfg.%name%, row[2], book.page)
        controls[name] := tick.box
        Findable(tick.words, row[2], "animation effects " row[3])
    }
    AddNote("xs y+14 w460", "Why the box animations stop while you reel: the macro does one thing at a time, so "
        . "any moment spent drawing is a moment it isn't watching the fish. The sweep, breathing, pulse and "
        . "bubbles stop as a reel starts and carry on when it ends, so they stay out of the way of your perfects. "
        . "The glide and growing bars only play in the settings and stats windows.")
    PageEnd()

    PageStart(7, top)
    AddCheckRow(controls, "Sounds", "Play sounds", "")
    AddSliderRow(controls, "Volume", "Volume (%)", 0, 100,
        "How loud the macro's sounds are. Roblox and your Windows volume aren't changed.")
    AddSoundRow(controls, "SoundStart", "start", "Session starts", "When you start fishing.")
    AddSoundRow(controls, "SoundStop", "stop", "Session ends", "When you stop, or a time or catch limit is reached.")
    AddSoundRow(controls, "SoundWarn", "warn", "Warning", "Rod, window size or Enter not working.")
    AddSoundRow(controls, "SoundAlarm", "alarm", "Problem stop", "Disconnect, rod not equipped or safety stop.")
    AddAction("xs y+18 w110 h26", "Stop sound", (*) => StopSound(), "quiet silence alarm")
    AddNote("xs y+10 w460", "You can use your own .wav or .mp3 files. A file plays once, all the "
        . "way through, so short clips work best. Test works even before you save.")
    PageEnd()

    PageStart(8, top)
    AddCheckRow(controls, "Speak", "Spoken alerts (Windows voice)", "Says when a quest or target fish is caught, "
        . "bait is low, or fishing stops with a problem. Uses the volume on the Sounds page; Play sounds must be ticked.")
    AddSliderRow(controls, "SpeakEvery", "Count out every (fish)", 0, 1000,
        "For example, 100 says '100 fish caught', then '200 fish caught'. 0 turns it off.")
    AddSliderRow(controls, "HeavyKg", "Announce fish over (kg)", 0, 2000,
        "Reads the catch message and calls out heavy fish by name. 0 turns it off.")
    AddSliderRow(controls, "StrongSeconds", "Strong fish after (seconds)", 0, 90,
        "Says 'strong fish on the line' when a reel lasts this long. 0 turns it off.")
    AddAction("xs y+18 w110 h26", "Test voice",
        (*) => Say("100 fish caught. Strong fish on the line.", controls["Volume"].Value), "speak")
    PageEnd()

    PageStart(9, top)
    AddCheckRow(controls, "ReelGraph", "Live progress graph while reeling", "A small graph to the right of the reel bar.")
    AddCheckRow(controls, "LiveView", "Live view window",
        "Shows what the macro sees while it fishes. Drag it while stopped or paused.")
    AddCheckRow(controls, "ReelTrack", "Moving reel track in the live view", "The bar, the fish and its trail.")
    AddCheckRow(controls, "StreakCounter", "Perfect streak counter",
        "Perfect catches in a row. The number changes colour at 150, 300, 750, 1500 and 5000. Drag it while stopped or paused.")
    AddSliderRow(controls, "StreakSize", "Counter size (%)", 60, 250, "")
    sizeRow := controls["StreakSize"]
    sizeRow.slider.OnEvent("Change", (*) => TryStreakSize(sizeRow))
    sizeRow.box.OnEvent("Change", (*) => TryStreakSize(sizeRow))
    AddAction("xs y+10 w230 h26", "Put the counter back", (*) => PutStreakBack(), "streak position reset")
    AddCheckRow(controls, "Confetti", "Confetti for a new record streak", "A short burst when you beat your longest perfect streak.")
    AddAction("xs y+8 w230 h26", "Try the confetti", (*) => Celebrate(true), "celebration burst test")
    AddCheckRow(controls, "Wallet", "Track level and C$",
        "Shows them in the summary and live view.")
    AddCheckRow(controls, "XpTrack", "Track XP gained",
        "Reads the +xp figure and the XP bar at the top of the screen after each catch.")
    AddCheckRow(controls, "BaitWarn", "Warn when bait is low", "Checks the 'Current Bait' count on every cast.")
    AddSliderRow(controls, "BaitLow", "Low bait means", 0, 1000, "Warns once when this many or fewer are left.")
    AddAction("xs y+18 w230 h26", "Save and test screen reading", (*) => SaveAndTest(controls, before), "self-test ocr")
    AddNote("xs y+4 w460", "Text is read by the reader built into Windows, on your PC only.")
    PageEnd()

    PageStart(10, top)
    AddCheckRow(controls, "TopList", "Keep a top 15 of my heaviest catches",
        "Shown on the Top 15 page of the stats window.")
    AddCheckRow(controls, "BestiaryAlert", "Alert on 'Bestiary: New Highest Weight'",
        "A warning, a sound and the voice when the game shows that message.")
    AddCheckRow(controls, "BestiaryShot", "Screenshot each new highest weight",
        "Saved in the fisch_catches folder (newest 50). Works with the alert on or off.")
    AddCheckRow(controls, "QuestAlert", "Alert on my Angler Quest fish",
        "Reads the quest in the top left, and tells you when you catch that fish.")
    AddCheckRow(controls, "StopOnFish", "Stop when I catch one of these fish", "")
    controls["StopFish"] := settingsWin.AddEdit("xs y+4 w460", cfg.StopFish)
    AddNote("xs y+3 w460", "Separate names with commas. Part of a name works: 'shark' matches any shark.")
    AddCheckRow(controls, "RareOn", "Track rare catches", "")
    words := settingsWin.AddText("xs y+8", "Rare means  1/")
    controls["RareOdds"] := settingsWin.AddEdit("x+2 yp-3 w150 Number Limit18", cfg.RareOdds)
    settingsWin.AddText("x+6 yp+3", "or rarer")
    Findable(words, "How rare counts as rare (1 in ...)", "rare odds chance")
    AddNote("xs y+6 w460", "Warns you, sends Discord if 'Special catches' is ticked, and lists "
        . "them when the session ends. The list isn't saved to a file.")
    AddCheckRow(controls, "RareShot", "Screenshot each rare catch", "Saved in the fisch_catches folder.")
    PageEnd()

    PageStart(11, top)
    AddCheckRow(controls, "AutoProfile", "Switch profile to match the rod I'm holding",
        "Checked when you start or resume. While this is on, a matching rod "
        . "decides the profile; if nothing matches, your chosen profile stays.")
    words := settingsWin.AddText("xs y+16 w460", "Rods that use the '" cfg.ActiveProfile "' profile")
    controls["RodNames"] := settingsWin.AddEdit("xs y+4 w460", BoundRods(cfg.ActiveProfile))
    Findable(words, "Rods that use this profile", "rod names bind")
    AddNote("xs y+3 w460", "Separate names with commas. A profile named after a rod matches it "
        . "without being listed here. Choose another profile at the top to list rods for it.")
    AddAction("xs y+10 w170 h26", "Read my rod now", (*) => ReadRodNow(controls["RodNames"]), "detect name")
    words := settingsWin.AddText("xs y+16 w460", BindingsText())
    Findable(words, "Which rods use which profile", "list")
    PageEnd()

    PageStart(12, top)
    AddCheckRow(controls, "DiscordOn", "Send alerts to my Discord channel", "")
    words := settingsWin.AddText("xs y+16 w460", "Webhook link")
    controls["DiscordUrl"] := settingsWin.AddEdit("xs y+4 w460 Password", cfg.DiscordUrl)
    Findable(words, "Discord webhook link", "url address")
    AddNote("xs y+3 w460", "In Discord: channel settings, Integrations, Webhooks, New Webhook, "
        . "Copy Webhook URL. Keep it private, as anyone with it can post in your channel.")
    AddCheckRow(controls, "DiscordShot", "Attach a screenshot of the game",
        "It can show your username and chat. Only the Roblox window is captured.")
    AddCheckRow(controls, "DiscordProblems", "Problems", "Disconnect, safety stop, rod not equipped or Roblox closed.")
    AddCheckRow(controls, "DiscordCatches", "Special catches", "New highest weight, rare catches, and your quest or target fish.")
    AddCheckRow(controls, "DiscordBait", "Low bait", "The low bait warning (Extras page) and stopping for bait (Stops page).")
    AddSliderRow(controls, "DiscordEvery", "Progress update (minutes)", 0, 120,
        "Sends your catches, bait and C$ this often while fishing. 0 turns it off.")
    weathers := ""
    for item in WeatherList()
        weathers .= " " item[2]
    AddAction("xs y+14 w170 h26", "Weather alerts", (*) => OpenWeather(), weathers)
    AddNote("x+8 yp+5 w280", "Choose which weathers send a message.")
    AddAction("xs y+14 w170 h26", "Send test message", (*) => TestDiscord(controls, before), "webhook check")
    PageEnd()

    PageStart(13, top)
    for row in [["KeyStart", "Start / end session"], ["KeyPause", "Pause / resume"], ["KeySettings", "Settings"],
        ["KeyHelp", "Help"], ["KeyQuit", "Close the macro"], ["KeyMini", "Mini mode on / off"]] {
        name := row[1]
        words := settingsWin.AddText("xs y+14 w170", row[2])
        controls[name] := settingsWin.AddHotkey("x+6 yp-3 w220", cfg.%name%)
        Findable(words, "Key: " row[2], "hotkey")
    }
    AddNote("xs y+16 w460", "Click a box and press the new key. These keys are paused while this "
        . "window is open. Enter, I, O and \ can't be used. Pick keys you don't play or chat with: "
        . "F keys and Ctrl combinations work well.")
    AddNote("xs y+8 w460", "/ is watched too: pressing it pauses the macro while you chat.")
    PageEnd()

    PageStart(14, top)
    AddSliderRow(controls, "SinkWaitMs", "Wait after casting (ms)", 0, 1000,
        "Pause between letting go of a cast and starting to shake.")
    AddSliderRow(controls, "ShakeGapMs", "Gap between shakes (ms)", 0, 50,
        "Time between checks while shaking. Lower is faster.")
    AddSliderRow(controls, "EnterGiveUpMs", "Enter before clicking (ms)", 100, 2000,
        "How long a SHAKE button may survive Enter before it gets clicked.")
    AddSliderRow(controls, "NavWaitMs", "Wait for navigation box (ms)", 500, 4000,
        "How long to wait for Roblox's box before pressing the navigation key again.")
    AddSliderRow(controls, "ShakeRepeatMs", "Click again after (ms)", 100, 1000,
        "How soon to click the same button again if it is still there.")
    AddSliderRow(controls, "NoShakeMs", "Give up after SHAKE (ms)", 1000, 15000,
        "Recast if no new button or reel appears for this long.")
    AddSliderRow(controls, "ReelEndMs", "Reel finished after (ms) *", 100, 1000,
        "How long the reel must be gone before it counts as finished.")
    AddSliderRow(controls, "Tolerance", "Colour tolerance", 2, 30,
        "How close colours must be for the reel. Change only if the self-test misses it.")
    PageEnd()

    PageStart(15, top)
    AddAction("xs y+14 w170 h26", "Reset all-time totals", (*) => ResetTotals(totalsLabel), "clear")
    AddAction("xs y+16 w170 h26", "Open history file", (*) => OpenHistory(), "sessions")
    AddAction("x+8 yp w170 h26", "Start new history file", (*) => NewHistory(), "sessions")
    AddAction("xs y+8 w170 h26", "Open screenshot folder", (*) => OpenShots(), "failures")
    AddAction("x+8 yp w170 h26", "Open settings folder", (*) => OpenPath(A_ScriptDir), "files ini")
    AddAction("xs y+8 w170 h26", "Open catch screenshots", (*) => OpenCatches(), "pictures")
    AddCheckRow(controls, "SaveFailShots", "Save failure screenshots", "Keeps the newest 20 in the fisch_failures folder.")
    heading := settingsWin.AddText("xs y+18 w460", "Backups and sharing")
    book.role[heading.Hwnd] := "title"
    AddAction("xs y+8 w170 h26", "Back up now", (*) => BackupNow(), "copy save safe")
    AddAction("x+8 yp w170 h26", "Open backups folder", (*) => OpenBackups(), "restore folder")
    AddAction("xs y+8 w170 h26", "Export settings", (*) => ExportSettings(), "share save file")
    AddAction("x+8 yp w170 h26", "Import settings", (*) => ImportSettings(), "load restore share")
    AddSliderRow(controls, "BackupKeep", "Backups to keep", 1, 20,
        "Older ones are deleted. The automatic ones (made before a new version) and the ones you make are counted separately.")
    AddNote("xs y+6 w460", "To go back to a backup, use Import settings and pick fisch_v2_settings.ini from its folder.")
    heading := settingsWin.AddText("xs y+18 w460", "Activity log and updates")
    book.role[heading.Hwnd] := "title"
    AddAction("xs y+8 w170 h26", "Open activity log", (*) => ShowActivity(true), "events warnings problems what happened")
    AddAction("x+8 yp w170 h26", "What's new", (*) => ShowNews("", true), "changes version updates")
    AddCheckRow(controls, "ActLog", "Record the activity log", "Keeps the last 100 catches and the last 100 warnings, pauses and other changes in memory.")
    AddCheckRow(controls, "WhatsNew", "Show what's new after an update", "")
    PageEnd()

    PageStart(16, top)
    AddCheckRow(controls, "EarnPanel", "Show earnings box", "A separate box for C$ and levels. Drag it while "
        . "stopped or paused. Its colour is on the Appearance page; solidness and text size are on the Display page.")
    heading := settingsWin.AddText("xs y+16 w460", "What the box shows")
    book.role[heading.Hwnd] := "title"
    for item in EarnList() {
        key := "Earn" item[1]
        tick := AddTick(settingsWin, "xs y+8", cfg.%key%, item[2], book.page)
        controls[key] := tick.box
        Findable(tick.words, "Earnings box shows: " item[2], "")
    }
    AddNote("xs y+16 w460", "C$ and level are read about once a minute, XP after each catch. "
        . "Per hour figures need a few minutes. C$ only goes up when you sell fish.")
    PageEnd()

    PageStart(17, top)
    heading := settingsWin.AddText("xs y+6 w460", "Goals")
    book.role[heading.Hwnd] := "title"
    for row in [["GoalLevel", "Reach level", cfg.GoalLevel, "Number Limit7"], ["GoalMoney", "Have this much C$", cfg.GoalMoney, "Limit18"],
        ["GoalCatches", "Catch this many more fish", cfg.GoalCatches, "Number Limit7"]] {
        words := settingsWin.AddText("xs y+10 w170", row[2])
        controls[row[1]] := settingsWin.AddEdit("x+6 yp-3 w140 " row[4], row[3] ? (row[1] = "GoalMoney" ? Commas(row[3]) : row[3]) : "")
        Findable(words, "Goal: " row[2], "target")
    }
    AddNote("xs y+6 w460", "Leave a box empty for no goal. C$ can be typed as 500k or 1.5m.")
    AddCheckRow(controls, "GoalsBox", "Show goals in the earnings box", "A progress bar for each one.")
    heading := settingsWin.AddText("xs y+14 w460", "Stats")
    book.role[heading.Hwnd] := "title"
    AddAction("xs y+8 w170 h26", "Open stats and progress", (*) => ShowRecords(1), "summary session charts")
    AddAction("x+8 yp w140 h26", "Over time", (*) => ShowRecords(6), "charts graphs history")
    AddAction("x+8 yp w140 h26", "Rods and days", (*) => ShowRecords(7), "compare best")
    AddAction("xs y+6 w170 h26", "Cycle times", (*) => ShowRecords(9), "speed waits faster")
    AddAction("x+8 yp w140 h26", "View records", (*) => ShowRecords(), "summary")
    AddAction("x+8 yp w140 h26", "View top 15", (*) => ShowRecords(3), "heaviest records")
    AddAction("xs y+6 w170 h26", "Exp efficiency", (*) => ShowRecords(4), "xp experience")
    AddAction("x+8 yp w140 h26", "Perfect catches", (*) => ShowRecords(5), "rate trend history")
    AddAction("x+8 yp w140 h26", "Why perfects are lost", (*) => ShowRecords(5), "perfect catch trend history")
    AddAction("xs y+6 w220 h26", "View this session's rare catches", (*) => ShowRare(true), "list")
    byRod := RodTotalsText()
    totalsLabel := settingsWin.AddText("xs y+14 w480", TotalsText() (byRod = "" ? "" : "`n" byRod))
    Findable(totalsLabel, "All-time totals", "caught lost statistics")
    PageEnd()

    PageStart(18, top)
    AddCheckRow(controls, "AutoPause", "Pause when I use my mouse",
        "Stands back while you use the mouse, then carries on by itself once you have been still for a while.")
    AddCheckRow(controls, "AutoKeys", "Also pause when I press a key",
        "Typing counts too. The macro's own keys (start, pause and so on) never do.")
    AddCheckRow(controls, "AutoAway", "Treat clicking away from Roblox the same way",
        "Carries on by itself after you click away. When off, clicking away is an ordinary pause.")
    AddCheckRow(controls, "AutoResume", "Carry on by itself",
        "When off, an automatic pause is an ordinary one and you press the pause key to carry on.")
    AddSliderRow(controls, "AutoWait", "Carry on after (seconds)", 2, 300,
        "How long you must be still first. Raise it if it jumps back in while you are still reading.")
    AddSliderRow(controls, "AutoMove", "Ignore small moves (pixels)", 0, 100,
        "A nudge smaller than this doesn't count. 0 means any movement counts. Clicks and the wheel always count.")
    AddCheckRow(controls, "AutoFront", "Bring Roblox to the front when carrying on",
        "When off, it waits until you go back to Roblox yourself.")
    AddCheckRow(controls, "AutoSound", "Beep when pausing and carrying on", "Uses the warning and start sounds.")
    AddSliderRow(controls, "AutoGiveUp", "Give up after (minutes)", 0, 240,
        "Ends the session if it has been paused like this for this long. 0 means never.")
    AddAction("xs y+14 w230 h26", "Try it for 10 seconds", (*) => AutoTry(), "check test mouse keyboard detection")
    AddNote("xs y+8 w460", "Auto-pause only works with Roblox on your own screen: Roblox ignores clicks sent to "
        . "a window in the background, so the macro needs the mouse while it fishes. Pauses you make yourself "
        . "(pause key, chat, settings) are never carried on by this.")
    PageEnd()

    ; the page that search results appear on
    PageStart(book.results, top)
    book.found := AddNote("xs y+10 w480", "")
    book.list := settingsWin.AddListBox("xs y+8 w490 r18", [])
    PageEnd()

    ; ---------- Along the bottom ----------
    bottom := navBottom + 6
    for page in book.pages {
        for ctl in page {
            ctl.GetPos(, &ctlTop, , &ctlHigh)
            bottom := Max(bottom, ctlTop + ctlHigh + 14)
        }
    }
    book.page := 0
    AddBlock("x0 y" navBottom " w150 h" (bottom - navBottom), "side")
    AddBlock("x0 y" bottom " w690 h1", "line")
    ; remember what each control started with, so Save only writes real changes
    before := Map()
    for name, control in controls
        before[name] := control.Value
    book.save := settingsWin.AddButton("x168 y" (bottom + 13) " w90 h27 Default", "Save")
    book.save.OnEvent("Click", (*) => SavePressed(controls, before))
    settingsWin.AddButton("x+8 yp w90 h27", "Cancel").OnEvent("Click", (*) => CloseSettings())
    AddAction("x+8 yp w140 h27", "Save and self-test", (*) => SaveAndTest(controls, before), "check screen")
    AddAction("x+8 yp w140 h27", "Reset to defaults", (*) => ResetDefaults(), "restore settings")
    settingsWin.OnEvent("Close", (*) => CloseSettings())
    settingsWin.OnEvent("Escape", (*) => MenuEscape())
    PaintMenu(book.colours)
    TurnToPage(Max(1, Min(book.titles.Length, settingsPage)))
    settingsWin.Show("w690 h" (bottom + 52))
}

; ---------- Building pages ----------
; Each page is a heading and a set of controls. Only one page's controls are shown at a time.
PageStart(which, top) {
    book.page := which
    heading := settingsWin.AddText("x168 y" (top + 10) " w500 h30",
        which > book.titles.Length ? "Search results" : book.titles[which])
    book.role[heading.Hwnd] := "head"
    settingsWin.AddText("x168 y" (top + 40) " w1 h1 Section", "")     ; rows line up under this
}

PageEnd() {
    added := []
    for hwnd, ctl in settingsWin {
        if !book.seen.Has(hwnd) {
            book.seen[hwnd] := true
            book.pageOf[hwnd] := book.page
            added.Push(ctl)
        }
    }
    book.pages.Push(added)
}

; A plain strip of colour
AddBlock(options, role) {
    block := settingsWin.AddText(options, "")
    book.role[block.Hwnd] := role
    return block
}

; Small grey explanation
AddNote(options, text) {
    note := settingsWin.AddText(options, text)
    book.role[note.Hwnd] := "muted"
    return note
}

; A button that search can find
AddAction(options, label, action, extra) {
    button := settingsWin.AddButton(options, label)
    button.OnEvent("Click", action)
    Findable(button, label, extra)
    return button
}

; A tick box with its words as separate text, so the words can be any colour.
; Clicking the words ticks the box too.
AddTick(win, options, checked, label, page, wide := 0) {
    box := win.AddCheckbox(options " w18 h18 Checked" (checked ? 1 : 0), "")
    words := win.AddText("x+4 yp+1" (wide ? " w" wide : ""), label)
    Clickable(win, words, page, ToggleTick.Bind(box))
    return {box: box, words: words}
}

ToggleTick(box) {
    box.Value := box.Value ? 0 : 1
    try box.Focus()
}

; Text that can be clicked. (Done this way because Windows copies the words to the
; clipboard when ordinary clickable text is double-clicked.)
Clickable(win, ctl, page, action) {
    clickables[ctl.Hwnd] := {win: win.Hwnd, page: page, action: action}
}

ForgetClicks(winHwnd) {
    gone := []
    for hwnd, entry in clickables {
        if (entry.win = winHwnd)
            gone.Push(hwnd)
    }
    for hwnd in gone
        clickables.Delete(hwnd)
}

MenuClick(wParam, lParam, msg, hwnd) {
    MouseGetPos(, , &win, &under, 2)
    if (!under || !clickables.Has(under))
        return
    entry := clickables[under]
    if (entry.win != win || (entry.page && entry.page != book.shown))
        return
    action := entry.action
    action()
    return 0
}

; ---------- Moving between pages ----------
GoToPage(which) {
    if !settingsWin
        return
    if (book.search.Value != "")
        book.search.Value := ""
    TurnToPage(which)
}

TurnToPage(which) {
    global settingsPage
    if !settingsWin
        return
    if (which <= book.titles.Length)
        settingsPage := which         ; where to be next time the window opens
    ; hold off drawing while controls swap over, so it doesn't flicker
    onScreen := DllCall("IsWindowVisible", "Ptr", settingsWin.Hwnd)
    focused := settingsWin.FocusedCtrl
    if onScreen
        SendMessage(0xB, 0, 0, , settingsWin)
    previous := book.shown
    book.shown := which
    glide := onScreen && cfg.GlideMenu && previous >= 1 && previous != which
        && previous <= book.navs.Length && which <= book.navs.Length
    for index, page in book.pages {
        for ctl in page
            ctl.Visible := (index = which)
    }
    book.marker.Visible := false
    if book.lit {
        PaintControl(book.lit, book.role.Has(book.lit.Hwnd) ? book.role[book.lit.Hwnd] : "", book.colours,
            IsDarkColour(book.colours.bg))
        book.lit := 0
    }
    PaintNav(glide)
    if onScreen {
        SendMessage(0xB, 1, 0, , settingsWin)
        DllCall("RedrawWindow", "Ptr", settingsWin.Hwnd, "Ptr", 0, "Ptr", 0, "UInt", 0x185)
    }
    if glide
        StartGlide(settingsWin, book.bars, previous, which, book.colours.side, book.colours.good)
    ; don't leave the keyboard on something that is now hidden
    if (focused && book.pageOf.Has(focused.Hwnd) && book.pageOf[focused.Hwnd] != which)
        book.save.Focus()
}

PaintNav(glide := false) {
    if !glide
        StopGlide()
    colours := book.colours
    for index, item in book.navs {
        current := (index = book.shown)
        item.Opt("Background" (current ? colours.field : colours.side))
        item.SetFont("s9 " (current ? "bold c" colours.text : "norm c" colours.muted), "Segoe UI")
        item.Redraw()
        bar := book.bars[index]
        bar.Opt("Background" ((current && !glide) ? colours.good : colours.side))
        bar.Redraw()
    }
}

; ---------- Search ----------
; Remembers a setting so that search can list it and jump to it
Findable(ctl, label, extra) {
    label := StrReplace(label, " *")
    title := book.page ? book.titles[book.page] : ""
    book.index.Push({ctl: ctl, page: book.page, label: label,
        words: label " " extra " " title " " PageWords(title)})
}

; Other words people might type for a page
PageWords(title) {
    static other := Map("Reeling", "reel bar slash enchant", "Learning", "auto tune learn shorten waits faster speed", "Casting", "cast shake",
        "Stops", "limit end", "Display", "status panel overlay", "Appearance", "theme colour animation",
        "Sounds", "audio noise beep", "Voice", "speak speech spoken", "Extras", "tracking",
        "Catches", "fish", "Rods", "rod profile", "Discord", "webhook message notification",
        "Keys", "hotkey keybind shortcut", "Advanced", "timing", "Data", "history records files",
        "Earnings", "money cash level xp", "Progress", "goals stats statistics records",
        "Auto-pause", "mouse keyboard idle still away resume touch use computer")
    return other.Has(title) ? other[title] : ""
}

; Every word typed has to be there. Names that start with what was typed come first,
; then names that contain it, then matches in the explanations.
FindSettings(entries, query) {
    query := StrReplace(query, "color", "colour")
    typed := []
    for word in StrSplit(query, " ") {
        if (word != "")
            typed.Push(word)
    }
    first := []
    named := []
    others := []
    if typed.Length {
        for entry in entries {
            inName := true
            anywhere := true
            for word in typed {
                if !InStr(entry.label, word)
                    inName := false
                if !InStr(entry.words, word)
                    anywhere := false
            }
            if (InStr(entry.label, Trim(query)) = 1)
                first.Push(entry)
            else if inName
                named.Push(entry)
            else if anywhere
                others.Push(entry)
        }
    }
    for group in [named, others] {
        for entry in group
            first.Push(entry)
    }
    return first
}

SearchTyped() {
    if !settingsWin
        return
    query := Trim(book.search.Value)
    if (query = "") {
        if (book.shown = book.results)
            TurnToPage(settingsPage)
        return
    }
    book.hits := FindSettings(book.index, query)
    lines := []
    for entry in book.hits
        lines.Push(entry.label (entry.page ? "     -  " book.titles[entry.page] : ""))
    book.list.Delete()
    if lines.Length
        book.list.Add(lines)
    book.found.Value := lines.Length ? "Click one to go to it, or press Enter for the first."
        : "No settings match that. Try a shorter word."
    if (book.shown != book.results)
        TurnToPage(book.results)
}

; A click on a line of the results
ResultClicked(wParam, lParam, msg, hwnd) {
    if (!settingsWin || book.shown != book.results || hwnd != book.list.Hwnd)
        return
    spot := SendMessage(0x1A9, 0, lParam, book.list.Hwnd)     ; which line is under the mouse
    if !(spot >> 16)
        SetTimer(OpenHit.Bind((spot & 0xFFFF) + 1), -10)
}

OpenHit(which) {
    if (!settingsWin || book.shown != book.results || which < 1 || which > book.hits.Length)
        return
    OpenFound(book.hits[which])
}

; Goes to a search result and points at it
OpenFound(entry) {
    book.search.Value := ""
    TurnToPage(entry.page ? entry.page : settingsPage)
    if !entry.page {
        entry.ctl.Focus()             ; it is along the top or bottom, which is always showing
        return
    }
    entry.ctl.GetPos(, &ctlTop, , &ctlHigh)
    book.marker.Move(, ctlTop, , Min(ctlHigh, 40))
    book.marker.Visible := true
    if (entry.ctl.Type = "Text") {
        entry.ctl.SetFont("s9 norm c" book.colours.good, "Segoe UI")
        entry.ctl.Redraw()
        book.lit := entry.ctl
    } else
        entry.ctl.Focus()
}

; Esc leaves the search first, and closes the window if there isn't one
MenuEscape() {
    if !settingsWin
        return
    if (book.search.Value != "" || book.shown = book.results) {
        book.search.Value := ""
        TurnToPage(settingsPage)
        return
    }
    CloseSettings()
}

; ---------- Colours ----------
ThemeNumber(which) => Max(1, Min(themes.Length, Round(which)))
ThemeAt(which) => themes[ThemeNumber(which)]
MenuColours() => ThemeAt(cfg.MenuTheme)

IsDarkColour(hex) {
    value := Integer("0x" hex)
    return (((value >> 16) & 255) * 0.299 + ((value >> 8) & 255) * 0.587 + (value & 255) * 0.114) < 128
}

PaintMenu(colours) {
    book.colours := colours
    PaintWindow(settingsWin, colours, book.role)
    PaintNav()
    ShowSamples()
}

PaintWindow(win, colours, roles) {
    win.BackColor := colours.bg
    dark := IsDarkColour(colours.bg)
    DarkTitle(win.Hwnd, dark)
    for hwnd, ctl in win
        PaintControl(ctl, roles.Has(hwnd) ? roles[hwnd] : "", colours, dark)
}

PaintControl(ctl, role, colours, dark) {
    if (role = "keep")
        return
    try {
        kind := ctl.Type
        if (kind = "Text") {
            if (role = "side")
                ctl.Opt("Background" colours.side)
            else if (role = "line")
                ctl.Opt("Background" colours.field)
            else if (role = "accent")
                ctl.Opt("Background" colours.good)
            else if (role = "head")
                ctl.SetFont("s15 bold c" colours.text, "Segoe UI")
            else if (role = "title")
                ctl.SetFont("s9 bold c" colours.good, "Segoe UI")
            else if (role = "muted")
                ctl.SetFont("s9 norm c" colours.muted, "Segoe UI")
            else
                ctl.SetFont("s9 norm c" colours.text, "Segoe UI")
        } else if (kind = "Button" || kind = "CheckBox") {
            VisualStyle(ctl, dark ? "DarkMode_Explorer" : "")
        } else if (kind = "Edit" || kind = "DDL") {
            VisualStyle(ctl, dark ? "DarkMode_CFD" : "")
            ctl.SetFont("s9 norm c" colours.text, "Segoe UI")
            ctl.Opt("Background" colours.field)
        } else if (kind = "ListBox") {
            VisualStyle(ctl, dark ? "DarkMode_Explorer" : "")
            ctl.SetFont("s10 norm c" colours.text, "Segoe UI")
            ctl.Opt("Background" colours.field)
        } else if (kind = "Slider") {
            ctl.Opt("Background" colours.bg)
        }
        ctl.Redraw()
    }
}

; Windows' own dark look for buttons, tick boxes and lists. "" puts the usual look back.
VisualStyle(ctl, style) {
    if (style = "")
        DllCall("uxtheme\SetWindowTheme", "Ptr", ctl.Hwnd, "Ptr", 0, "Ptr", 0)
    else
        DllCall("uxtheme\SetWindowTheme", "Ptr", ctl.Hwnd, "Str", style, "Ptr", 0)
}

DarkTitle(winHwnd, dark) {
    try {
        ; 20 on current Windows, 19 on some older versions of Windows 10
        if DllCall("dwmapi\DwmSetWindowAttribute", "Ptr", winHwnd, "Int", 20, "Int*", dark ? 1 : 0, "Int", 4)
            DllCall("dwmapi\DwmSetWindowAttribute", "Ptr", winHwnd, "Int", 19, "Int*", dark ? 1 : 0, "Int", 4)
    }
}

; The little preview beside each colour list
ShowSamples() {
    for entry in book.samples {
        colours := ThemeAt(entry.choice.Value)
        entry.sample.Opt("Background" colours.bg)
        entry.sample.SetFont("s10 bold c" colours.text, "Segoe UI")
        entry.sample.Redraw()
        entry.strip.Opt("Background" colours.good)
        entry.strip.Redraw()
    }
}

ColourPicked(name, choice, *) {
    if (name = "MenuTheme") {
        PaintMenu(ThemeAt(choice.Value))
        DllCall("RedrawWindow", "Ptr", settingsWin.Hwnd, "Ptr", 0, "Ptr", 0, "UInt", 0x185)
    } else {
        ShowSamples()
        TryColour(name, choice.Value)
    }
}

MatchColours(controls) {
    chosen := controls["MenuTheme"].Value
    for name in ["Theme", "LiveTheme", "EarnTheme", "StreakTheme", "RodBoxTheme", "PopupTheme"] {
        controls[name].Choose(chosen)
        TryColour(name, chosen)
    }
    ShowSamples()
}

; ---------- Trying a colour before saving it ----------
; "preview" holds the colours being tried. They are only saved by the Save button.
ColourFor(name) => ThemeAt(preview.Has(name) ? preview[name] : cfg.%name%)

TryColour(name, chosen) {
    preview[name] := chosen
    RecolourWindow(name)
    if (name = "PopupTheme")
        ShowPopupPreview()
}

; Remakes one window so that it picks up its colour
RecolourWindow(name) {
    global panel
    wasCritical := A_IsCritical
    Critical
    if (name = "Theme") {
        if panel
            panel.Destroy()
        panel := 0
        BuildPanel()
        BuildPill()
    } else if (name = "LiveTheme") {
        BuildLive()
    } else if (name = "EarnTheme") {
        BuildEarn()
    } else if (name = "StreakTheme" || name = "StreakSize") {
        BuildStreak()
    } else if (name = "RodBoxTheme" || name = "RodBoxSize") {
        BuildRodBox()
    } else if (name = "PopupTheme") {
        GraphDestroy()        ; remade at the next reel
    }
    Critical wasCritical
}

; Forgets the colours being tried and puts each window back to its saved one
EndPreview() {
    ClosePopupPreview()
    tried := []
    for name, chosen in preview
        tried.Push(name)
    preview.Clear()
    for name in tried
        RecolourWindow(name)
}

; Pop-ups and the reel graph aren't normally open, so this shows an example of them
ShowPopupPreview() {
    global previewWin
    if previewWin {
        WinGetPos(&x, &y, , , previewWin)      ; stay where it was
        ClosePopupPreview()
    } else {
        ; beside the settings window, or on its other side if there isn't room
        WinGetPos(&menuX, &menuY, &menuWide, , settingsWin)
        wide := Round(290 * A_ScreenDPI / 96)
        x := menuX + menuWide + 8
        if (x + wide > SysGet(76) + SysGet(78))
            x := Max(SysGet(76), menuX - wide - 8)
        y := menuY + 80
    }
    theme := PopupColours()
    window := ThemedWindow("Pop-up preview", "+AlwaysOnTop +ToolWindow +Owner" settingsWin.Hwnd)
    window.AddText("x0 y0 w274 h3 Background" theme.good, "")
    window.SetFont("s12 bold c" theme.good, "Segoe UI")
    window.AddText("x12 y10 w250 h24", "Session finished")
    for tile in [["212", "Caught"], ["71%", "Perfect"], ["355", "Per hour"]] {
        left := 12 + (A_Index - 1) * 85
        window.SetFont("s13 bold c" theme.text, "Segoe UI")
        window.AddText("x" left " y40 w80 h26 Center Background" theme.field, tile[1])
        window.SetFont("s8 norm c" theme.muted, "Segoe UI")
        window.AddText("x" left " y66 w80 h16 Center Background" theme.field, tile[2])
    }
    window.SetFont("s9 norm c" theme.text, "Segoe UI")
    window.AddText("x12 y90 w250 h50 Background" theme.field, "  Time fishing:  1:24:10`n  Lost:  1`n  Best streak:  164")
    window.SetFont("s14 bold c" theme.good, "Segoe UI")
    window.AddText("x12 y148 w66 h27", "100%")
    window.SetFont("s8 norm c" theme.muted, "Segoe UI")
    window.AddText("x80 y157 w120 h16", "reel progress")
    for level in [18, 20, 22, 25, 27, 30, 33, 32, 31, 35, 38, 41, 44, 47, 50, 49, 47, 51, 55, 58, 61, 64, 66, 65, 64, 68, 72, 75, 78, 81, 84, 87, 90, 95, 100]
        window.AddProgress("x" (12 + (A_Index - 1) * 7) " y178 w7 h48 Vertical Range0-100 c" theme.good
            . " Background" theme.field, level)
    window.SetFont("s9 norm c" theme.text, "Segoe UI")
    button := window.AddButton("x12 y234 w80 h26", "Close")
    button.OnEvent("Click", (*) => ClosePopupPreview())
    DarkTitle(window.Hwnd, IsDarkColour(theme.bg))
    VisualStyle(button, IsDarkColour(theme.bg) ? "DarkMode_Explorer" : "")
    themedWins.Delete(window.Hwnd)
    window.OnEvent("Close", (*) => ClosePopupPreview())
    window.Show("NoActivate x" x " y" y " w274 h268")
    ; kept out of screen captures, like the other macro windows
    DllCall("SetWindowDisplayAffinity", "Ptr", window.Hwnd, "UInt", 0x11)
    previewWin := window
}

ClosePopupPreview() {
    global previewWin
    if previewWin {
        previewWin.Destroy()
        previewWin := 0
    }
}

; A labelled slider, its number (which can be typed over) and a plain explanation underneath
AddSliderRow(controls, name, label, low, high, explain) {
    words := settingsWin.AddText("xs y+14 w170", label)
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
        AddNote("xs y+3 w460", explain)
    controls[name] := row
    Findable(words, label, explain)
}

; The largest number that can be typed. A slider stops sooner than most of these.
; Where a larger number would mean nothing, or would stall the macro, it is limited.
TypedLimit(name) {
    static limits := Map("Volume", 100, "PanelOpacity", 100, "TextSize", 160, "StreakSize", 250, "RodBoxSize", 250,
        "Tolerance", 255, "ZoomOutSteps", 100, "ReelEndMs", 5000, "ShakeGapMs", 5000,
        "CastHoldMs", 60000, "LongCastMs", 60000, "RecastDelayMs", 60000, "SinkWaitMs", 60000,
        "EnterGiveUpMs", 60000, "NavWaitMs", 10000, "ShakeRepeatMs", 60000, "FirstShakeMs", 600000, "NoShakeMs", 600000,
        "AutoWait", 3600, "AutoMove", 2000, "AutoGiveUp", 1440, "BackupKeep", 99)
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

ForgetPressed(controls, before) {
    win := settingsWin
    win.Opt("+OwnDialogs")
    if (MsgBox("Forget everything learned about reeling for the '" cfg.ActiveProfile "' profile?`n`n"
        . "Your slider settings stay as they are.", "Forget learning", "YesNo Icon! Default2") != "Yes"
        || settingsWin != win)
        return
    if !ApplySettings(controls, before)
        return
    CloseSettings()
    ForgetLearning(cfg.ActiveProfile)
    RenameTuneLog(cfg.ActiveProfile, "")
    OpenSettings()
}

OpenRecordings() {
    try DirCreate recordFolder
    OpenPath(recordFolder)
}

AddCheckRow(controls, name, label, explain) {
    tick := AddTick(settingsWin, "xs y+14", cfg.%name%, label, book.page)
    controls[name] := tick.box
    if (explain != "")
        AddNote("xs+22 y+3 w440", explain)
    ; the three Discord choices have short names, so search says what they belong to
    Findable(tick.words, (name = "DiscordProblems" || name = "DiscordCatches" || name = "DiscordBait")
        ? "Discord: " label : label, explain)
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
    words := settingsWin.AddText("xs y+18 w130", label)
    list := settingsWin.AddDropDownList("x+6 yp-4 w230 Choose" chosen, labels)
    choice := SoundChoice(list, labels, values, chosen)
    list.OnEvent("Change", SoundPicked.Bind(choice))
    settingsWin.AddButton("x+6 yp-1 w60", "Test").OnEvent("Click", TestSound.Bind(choice, kind, controls))
    AddNote("xs y+3 w460", explain)
    controls[name] := choice
    Findable(words, label " sound", explain)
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
    order := ["KeyStart", "KeyPause", "KeyHelp", "KeySettings", "KeyQuit", "KeyMini"]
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
        if (name = "EquipKey") {
            value := StrLower(Trim(value))
            if !RegExMatch(value, "^[a-z0-9]$")
                value := "off"       ; empty, or not a letter or number
        }
        if (name = "RareOdds" && !IsInteger(value))
            value := 0           ; an empty box turns tracking off
        if ((name = "GoalLevel" || name = "GoalCatches") && !IsInteger(value))
            value := 0           ; an empty box means no goal
        if (name = "GoalMoney")
            value := ParseAmount(value)
        cfg.%name% := value
        SaveKey(name, value)
        if (name = "ZoomOutSteps")
            cameraSet := false     ; apply the new zoom on the next start
        if (name = "Theme" || name = "CompactPanel" || name = "ShowStatus" || name = "HideAway"
            || name = "PanelOpacity" || name = "TextSize" || name = "LiveView" || SubStr(name, 1, 4) = "Earn"
            || name = "LiveTheme" || name = "PopupTheme" || SubStr(name, 1, 6) = "Streak" || SubStr(name, 1, 6) = "RodBox"
            || name = "SoftWindows" || name = "ReelTrack" || SubStr(name, 1, 4) = "Goal"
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
    EndPreview()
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
        ; Enter in the search box or its results goes to a result, and saves nothing
        if (focused.Hwnd = book.search.Hwnd || focused.Hwnd = book.list.Hwnd) {
            if (book.shown = book.results && book.hits.Length)
                OpenHit(Max(1, book.list.Value))
            return
        }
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
    MovePerfect(old, name)
    RenameTuneLog(old, name)
    MoveLearning(old, name)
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
    ForgetLearning(name)
    OpenSettings()
}

ResetDefaults() {
    global cameraSet
    win := settingsWin
    win.Opt("+OwnDialogs")
    answer := MsgBox("Reset settings to their defaults?`n`nThis includes the hotkeys, the panel position and the "
        . "learned reeling for the '" cfg.ActiveProfile "' profile.`n`nYour all-time totals, other rod "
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
    cfg.StreakX := ""
    cfg.StreakY := ""
    IniDelete iniPath, "Settings", "StreakX"
    IniDelete iniPath, "Settings", "StreakY"
    cfg.RodBoxX := ""
    cfg.RodBoxY := ""
    IniDelete iniPath, "Settings", "RodBoxX"
    IniDelete iniPath, "Settings", "RodBoxY"
    cfg.MiniX := ""
    cfg.MiniY := ""
    IniDelete iniPath, "Settings", "MiniX"
    IniDelete iniPath, "Settings", "MiniY"
    ForgetLearning(cfg.ActiveProfile)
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
        EndPreview()
        ForgetClicks(settingsWin.Hwnd)
        StopGlide()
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
    theme := PopupColours()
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
            . " -Multi Background" theme.field " c" theme.text, ["Time", "Fish", "Weight", "Chance"])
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
    PopIn(rareWin, (fromMenu ? "" : "NoActivate") place)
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
;  The look of the macro's own windows
; ============================================================
; "Bait left:  40" becomes ["Bait left", "40"]
SplitLine(text, fallback) {
    at := InStr(text, ":  ")
    return at ? [SubStr(text, 1, at - 1), SubStr(text, at + 3)] : [fallback, text]
}

; The big figure and the caption of one box on the status panel
TileParts(id) {
    switch id {
        case "Caught": return [stats.caught, "Caught"]
        case "Lost": return [stats.lost, "Lost"]
        case "Rate": return [Rate(), "Catch rate"]
        case "Perfect": return [stats.perfect, "Perfect" (stats.caught
            ? " (" Round(100 * stats.perfect / stats.caught) ((cfg.FullRodPerfect && cfg.FullLast20) ? "%)" : "% of catches)") : "")]
        case "RodPerfect": return [Commas(RodTally().perfect), RodShortName() " perfect"]
        case "Last20": return [LastRate(), "Last 20"]
        case "Recasts": return [stats.recasts, "Recasts"]
        case "Streak": return [stats.streak, "Streak (best " stats.best ")"]
        case "PerHour": return [PerHour(), "Per hour"]
        case "Time": return [Clock(SessionMs()), "Time"]
        case "ReelTime": return [AverageSeconds(stats.reelMs, stats.reelCount), "Average reel"]
    }
    return [AverageSeconds(stats.waitMs, stats.waitCount), "Bite wait"]
}

PanelSolid() => Round(255 * Max(30, Min(100, cfg.PanelOpacity)) / 100)

; Keeps a window wholly on the screen, whatever size it now is
KeepOnScreen(&x, &y, wide, tall) {
    scale := A_ScreenDPI / 96
    minX := SysGet(76)
    minY := SysGet(77)
    x := Max(minX, Min(x, minX + SysGet(78) - Round(wide * scale)))
    y := Max(minY, Min(y, minY + SysGet(79) - Round(tall * scale)))
}

; Shows one of the see-through windows, rounded, fading in if it wasn't already there
Appear(kind, win, options) {
    fade := cfg.SoftWindows && !appeared.Has(kind)
    appeared[kind] := true
    if fade
        try WinSetTransparent(0, win)
    win.Show(options)
    RoundOff(win)
    if fade
        FadeIn(win, PanelSolid())
    else if !fades.Has(win.Hwnd)
        WinSetTransparent(PanelSolid(), win)
    ; kept out of screen captures, so the macro and its screenshots can't see it
    DllCall("SetWindowDisplayAffinity", "Ptr", win.Hwnd, "UInt", 0x11)
}

Vanish(kind) {
    if appeared.Has(kind)
        appeared.Delete(kind)
}

; Rounded corners for a window with no title bar
RoundOff(win) {
    if !cfg.SoftWindows
        return
    try {
        WinGetPos(, , &wide, &tall, win)
        corner := Round(18 * A_ScreenDPI / 96)
        WinSetRegion("0-0 W" wide " H" tall " R" corner "-" corner, win)
    }
}

; Brings a window up over about a sixth of a second. It runs on a timer, so nothing
; waits for it. "restore" makes the window ordinary again at the end.
FadeIn(win, solid, restore := false) {
    fades[win.Hwnd] := {level: 0, solid: solid, restore: restore}
    SetTimer FadeStep, 15
}

FadeStep() {
    done := []
    for handle, fading in fades {
        fading.level := Min(fading.solid, fading.level + Max(1, fading.solid // 10))
        try {
            WinSetTransparent((fading.restore && fading.level >= fading.solid) ? "Off" : fading.level, handle)
            if (fading.level >= fading.solid)
                done.Push(handle)
        } catch {
            done.Push(handle)          ; closed while fading
        }
    }
    for handle in done
        fades.Delete(handle)
    if !fades.Count
        SetTimer FadeStep, 0
}

; Shows an ordinary pop-up window, fading it in
PopIn(win, options := "") {
    soft := cfg.SoftWindows && !DllCall("IsWindowVisible", "Ptr", win.Hwnd)
    if soft
        try WinSetTransparent(0, win)
    dress := themedWins.Has(win.Hwnd)
    if dress
        DressUp(win)
    win.Show(options)
    if dress {
        ; the same coloured top edge as the other boxes
        theme := themedWins[win.Hwnd]
        themedWins.Delete(win.Hwnd)
        try {
            WinGetClientPos(, , &across, , win)
            win.AddText("x0 y0 w" Round(across * 96 / A_ScreenDPI) " h3 Background" theme.good, "")
        }
    }
    if soft
        FadeIn(win, 255, true)
}

; ============================================================
;  Perfect streak counter: perfect catches in a row
; ============================================================
LoadStreak() {
    combo.count := ReadCount("Streak", "Now")
    combo.best := Max(combo.count, ReadCount("Best", "PerfectStreak"))
    combo.cheered := ReadCount("Streak", "Cheered") ? true : false
}

; Called once for every finished reel
NoteStreak(perfect) {
    previous := combo.best
    combo.count := perfect ? combo.count + 1 : 0
    try IniWrite combo.count, totalsPath, "Streak", "Now"
    if (combo.count > combo.best) {
        combo.best := combo.count
        try IniWrite combo.best, totalsPath, "Best", "PerfectStreak"
        try IniWrite FormatTime(, "d MMM yyyy"), totalsPath, "Best", "PerfectStreakDate"
        if !combo.cheered {
            ; once for each record run, as it goes one past the old record
            combo.cheered := true
            try IniWrite 1, totalsPath, "Streak", "Cheered"
            if (previous > 0)
                Celebrate()
        }
    }
    if (!perfect && combo.cheered) {
        combo.cheered := false
        try IniWrite 0, totalsPath, "Streak", "Cheered"
    }
    if perfect
        combo.flashUntil := A_TickCount + ((IsMilestone(combo.count) || StreakTier(combo.count) != StreakTier(combo.count - 1)) ? 1500 : 250)
    UpdateStreak()
}

IsMilestone(count) => count = 25 || count = 50 || (count >= 100 && Mod(count, 100) = 0)

; 0-149 light grey, 150-299 the theme's own text, 300-749 green, 750-1499 yellow, 1500-4999 pink, 5000 and up red
StreakTier(count) => count < 150 ? 1 : count < 300 ? 2 : count < 750 ? 3 : count < 1500 ? 4 : count < 5000 ? 5 : 6

; Where the colour in use began, and where the next colour begins (the same number twice once it is red)
Milestones(count) {
    tier := StreakTier(count)
    starts := [0, 150, 300, 750, 1500, 5000]
    return [starts[tier], tier = 6 ? 5000 : starts[tier + 1]]
}

StreakColour(count, theme) {
    dark := IsDarkColour(theme.bg)
    tier := StreakTier(count)
    if (tier = 1)
        return dark ? "B4BAC6" : "8A909C"
    if (tier = 2)
        return theme.text
    if (tier = 3)
        return dark ? "5CE07A" : "126B2D"
    if (tier = 4)
        return dark ? "FFD24A" : "A67800"
    if (tier = 5)
        return dark ? "FF66D9" : "A0148C"
    return dark ? "FF5C5C" : "B3261E"
}

StreakSizeNow() => Max(60, Min(250, preview.Has("StreakSize") ? preview["StreakSize"] : cfg.StreakSize))

StreakOn() => cfg.StreakCounter || preview.Has("StreakTheme") || preview.Has("StreakSize")

StreakWanted() => StreakOn() && (!cfg.MiniMode || preview.Has("StreakTheme") || preview.Has("StreakSize")) && !testWin
    && (!cfg.HideAway || WinActive(Game) || WinActive("ahk_pid " myPid)) ? true : false

BuildStreak() {
    wasCritical := A_IsCritical
    Critical
    if combo.win {
        combo.win.Destroy()
        combo.win := 0
    }
    if StreakOn() {
        theme := ColourFor("StreakTheme")
        scale := StreakSizeNow() / 100
        window := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x08000000")
        window.BackColor := theme.bg
        wide := Round(156 * scale)
        window.SetFont("s" Round(8 * scale) " bold c" theme.muted, "Segoe UI")
        window.AddText("x0 y" Round(8 * scale) " w" wide " h" Round(15 * scale) " Center", "PERFECT STREAK")
        window.SetFont("s" Round(30 * scale) " bold c" theme.text, "Segoe UI")
        combo.number := window.AddText("x0 y" Round(23 * scale) " w" wide " h" Round(54 * scale) " Center", "0")
        combo.gauge := window.AddProgress("x" Round(16 * scale) " y" Round(80 * scale) " w" (wide - Round(32 * scale))
            . " h" Round(6 * scale) " Range0-100 c" theme.good " Background" theme.field, 0)
        window.SetFont("s" Round(8 * scale) " norm c" theme.muted, "Segoe UI")
        combo.foot := window.AddText("x0 y" Round(90 * scale) " w" wide " h" Round(16 * scale) " Center", "")
        combo.edge := window.AddText("x0 y0 w" wide " h" Round(3 * scale) " Background" theme.good, "")
        combo.win := window
        combo.width := wide
        combo.height := Round(112 * scale)
        combo.shown := ""
        ShowStreak()
        SetClickThrough()
        UpdateStreak()
    } else {
        Vanish("streak")
    }
    Critical wasCritical
}

ShowStreak() {
    if !combo.win
        return
    if !StreakWanted() {
        combo.win.Hide()
        Vanish("streak")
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
    ; usual spot: against the right side, above the earnings box (higher up when made big)
    x := left + wide - Round(combo.width * A_ScreenDPI / 96) - 10
    y := top + Max(50, Min(Round(tall * 170 / 1079)
        , Round(tall * 360 / 1079) - Round(combo.height * A_ScreenDPI / 96) - 8))
    if (IsNumber(cfg.StreakX) && IsNumber(cfg.StreakY)) {
        minX := SysGet(76)
        minY := SysGet(77)
        if (cfg.StreakX > minX - 200 && cfg.StreakX < minX + SysGet(78) - 30
            && cfg.StreakY > minY - 20 && cfg.StreakY < minY + SysGet(79) - 30) {
            x := cfg.StreakX
            y := cfg.StreakY
        }
    }
    KeepOnScreen(&x, &y, combo.width, combo.height)
    Appear("streak", combo.win, "NoActivate x" x " y" y " w" combo.width " h" combo.height)
}

UpdateStreak() {
    if (!combo.win || BeingDragged())
        return
    wasCritical := A_IsCritical
    Critical
    if (StreakWanted() != (DllCall("IsWindowVisible", "Ptr", combo.win.Hwnd) ? true : false))
        ShowStreak()
    theme := ColourFor("StreakTheme")
    count := combo.count
    flashing := A_TickCount < combo.flashUntil
    ; a new number flashes, and a milestone blinks for a moment
    bright := flashing && Mod((combo.flashUntil - A_TickCount) // 250, 2) = 0
    colour := bright ? (IsDarkColour(theme.bg) ? "FFFFFF" : "000000") : StreakColour(count, theme)
    state := count " " combo.best " " colour
    if (state != combo.shown) {
        combo.shown := state
        combo.number.SetFont("s" Round(30 * StreakSizeNow() / 100) " bold c" colour, "Segoe UI")
        combo.number.Value := count
        marks := Milestones(count)
        combo.gauge.Opt("c" StreakColour(count, theme))
        combo.gauge.Value := marks[2] = marks[1] ? 100 : Round(100 * (count - marks[1]) / (marks[2] - marks[1]))
        combo.foot.Value := "Best " combo.best (marks[2] = marks[1] ? "   Top colour" : "   Next " marks[2])
    }
    Critical wasCritical
}

; The size slider shows its effect straight away; Save keeps it
TryStreakSize(row) {
    if !settingsWin
        return
    preview["StreakSize"] := row.Value
    BuildStreak()
}

PutStreakBack() {
    cfg.StreakX := ""
    cfg.StreakY := ""
    try IniDelete iniPath, "Settings", "StreakX"
    try IniDelete iniPath, "Settings", "StreakY"
    ShowStreak()
}

; ============================================================
;  The moving reel track in the live view. It is drawn with the graphics
;  library built into Windows, from what the macro has already read.
; ============================================================
GraphicsReady() {
    static token := 0, tried := false
    if !tried {
        tried := true
        try {
            DllCall("LoadLibrary", "Str", "gdiplus", "Ptr")
            startup := Buffer(24, 0)
            NumPut("UInt", 1, startup)
            DllCall("gdiplus\GdiplusStartup", "Ptr*", &token, "Ptr", startup, "Ptr", 0)
        }
    }
    return token != 0
}

; A hidden picture to draw on before copying it to the window
MakeCanvas(img, width, height) {
    if (width != img.w || height != img.h) {
        if img.dc {
            DllCall("DeleteDC", "Ptr", img.dc)
            DllCall("DeleteObject", "Ptr", img.bmp)
        }
        info := Buffer(40, 0)
        NumPut("UInt", 40, info, 0)
        NumPut("Int", width, info, 4)
        NumPut("Int", -height, info, 8)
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
    return img.bits != 0
}

PaintTrack() {
    if (!live.win || !live.canvas || BeingDragged())
        return
    now := A_TickCount
    reeling := running && !paused && now - live.at < 600
    ; bubbles keep the track moving between reels
    if (!reeling && now - live.painted < ((cfg.FxBubbles && !fxState.reeling) ? 60 : 400))
        return                  ; nothing is moving
    wasCritical := A_IsCritical
    Critical
    try {
        if (live.canvas && DllCall("IsWindowVisible", "Ptr", live.win.Hwnd) && GraphicsReady()) {
            live.painted := now
            rect := Buffer(16, 0)
            DllCall("GetClientRect", "Ptr", live.canvas.Hwnd, "Ptr", rect)
            wide := NumGet(rect, 8, "Int")
            tall := NumGet(rect, 12, "Int")
            if (wide > 0 && tall > 0 && MakeCanvas(trackImg, wide, tall)) {
                pen := 0
                DllCall("gdiplus\GdipCreateFromHDC", "Ptr", trackImg.dc, "Ptr*", &pen)
                if pen {
                    DrawTrack(pen, wide, tall, reeling)
                    DllCall("gdiplus\GdipDeleteGraphics", "Ptr", pen)
                    target := DllCall("GetDC", "Ptr", live.canvas.Hwnd, "Ptr")
                    DllCall("BitBlt", "Ptr", target, "Int", 0, "Int", 0, "Int", wide, "Int", tall
                        , "Ptr", trackImg.dc, "Int", 0, "Int", 0, "UInt", 0x00CC0020)
                    DllCall("ReleaseDC", "Ptr", live.canvas.Hwnd, "Ptr", target)
                }
            }
        }
    }
    Critical wasCritical
}

; The track, the bar with its glow, the fish with a short trail, and the progress underneath
DrawTrack(pen, wide, tall, reeling) {
    theme := ColourFor("LiveTheme")
    unit := tall / 44
    top := 4 * unit
    high := 28 * unit
    middle := top + high / 2
    DllCall("gdiplus\GdipSetSmoothingMode", "Ptr", pen, "Int", 4)
    DllCall("gdiplus\GdipGraphicsClear", "Ptr", pen, "UInt", Argb(theme.bg))
    FillRound(pen, Argb(theme.field), 0, top, wide, high, 9 * unit)
    FillRound(pen, Argb(theme.field), 0, tall - 7 * unit, wide, 5 * unit, 2.5 * unit)
    if !reeling {
        live.trail := []
        if (cfg.FxBubbles && !fxState.reeling)
            DrawBubbles(pen, wide, tall, unit, theme.good)
        FillRound(pen, Argb(theme.muted, 55), wide * 0.3, top + 4 * unit, wide * 0.4, high - 8 * unit, 7 * unit)
        return
    }
    fishX := live.fish * wide
    if (live.bar >= 0) {
        colour := live.inside ? theme.good : theme.warn
        long := Max(10 * unit, 2 * live.half * wide)
        start := live.bar * wide - long / 2
        for glow in [[6, 20], [4, 34], [2, 60]] {
            spread := glow[1] * unit
            FillRound(pen, Argb(colour, glow[2]), start - spread, top + 3 * unit - spread, long + 2 * spread
                , high - 6 * unit + 2 * spread, 7 * unit + spread)
        }
        FillRound(pen, Argb(colour, 165), start, top + 3 * unit, long, high - 6 * unit, 7 * unit)
        FillRound(pen, Argb("FFFFFF", 75), start + 4 * unit, top + 5 * unit, long - 8 * unit, 3 * unit, 1.5 * unit)
    }
    if live.trail.Length {
        moved := fishX - live.trail[live.trail.Length]
        if (Abs(moved) > unit)
            live.way := moved > 0 ? 1 : -1
    }
    live.trail.Push(fishX)
    while (live.trail.Length > 10)
        live.trail.RemoveAt(1)
    for index, spot in live.trail {
        if (index = live.trail.Length)
            break
        size := (1.2 + 3 * index / live.trail.Length) * unit
        FillOval(pen, Argb(theme.text, 10 + 11 * index), spot - size, middle - size, 2 * size, 2 * size)
    }
    ; the fish, facing the way it last moved
    way := live.way
    FillTriangle(pen, Argb(theme.text), fishX - way * 4 * unit, middle, fishX - way * 13 * unit, middle - 6 * unit
        , fishX - way * 13 * unit, middle + 6 * unit)
    FillOval(pen, Argb(theme.text), fishX - 8 * unit, middle - 5 * unit, 16 * unit, 10 * unit)
    FillOval(pen, Argb(theme.bg), fishX + way * 4 * unit - 1.5 * unit, middle - 2.5 * unit, 3 * unit, 3 * unit)
    if (reel.progress > 0)
        FillRound(pen, Argb(theme.good), 0, tall - 7 * unit, Max(5 * unit, wide * Min(1, reel.progress))
            , 5 * unit, 2.5 * unit)
}

; "5CE07A" with how solid it should be (0-255)
Argb(hex, solid := 255) => (solid << 24) | Integer("0x" hex)

FillRound(pen, colour, x, y, w, h, corner) {
    if (w <= 0 || h <= 0)
        return
    size := Max(0.5, 2 * Min(corner, w / 2, h / 2))
    outline := 0
    brush := 0
    DllCall("gdiplus\GdipCreatePath", "Int", 0, "Ptr*", &outline)
    for turn in [[x, y, 180], [x + w - size, y, 270], [x + w - size, y + h - size, 0], [x, y + h - size, 90]]
        DllCall("gdiplus\GdipAddPathArc", "Ptr", outline, "Float", turn[1], "Float", turn[2], "Float", size
            , "Float", size, "Float", turn[3], "Float", 90)
    DllCall("gdiplus\GdipClosePathFigure", "Ptr", outline)
    DllCall("gdiplus\GdipCreateSolidFill", "UInt", colour, "Ptr*", &brush)
    DllCall("gdiplus\GdipFillPath", "Ptr", pen, "Ptr", brush, "Ptr", outline)
    DllCall("gdiplus\GdipDeleteBrush", "Ptr", brush)
    DllCall("gdiplus\GdipDeletePath", "Ptr", outline)
}

FillOval(pen, colour, x, y, w, h) {
    brush := 0
    DllCall("gdiplus\GdipCreateSolidFill", "UInt", colour, "Ptr*", &brush)
    DllCall("gdiplus\GdipFillEllipse", "Ptr", pen, "Ptr", brush, "Float", x, "Float", y, "Float", w, "Float", h)
    DllCall("gdiplus\GdipDeleteBrush", "Ptr", brush)
}

FillTriangle(pen, colour, x1, y1, x2, y2, x3, y3) {
    points := Buffer(24, 0)
    for part in [x1, y1, x2, y2, x3, y3]
        NumPut("Int", Round(part), points, (A_Index - 1) * 4)
    brush := 0
    DllCall("gdiplus\GdipCreateSolidFill", "UInt", colour, "Ptr*", &brush)
    DllCall("gdiplus\GdipFillPolygon2I", "Ptr", pen, "Ptr", brush, "Ptr", points, "Int", 3)
    DllCall("gdiplus\GdipDeleteBrush", "Ptr", brush)
}

; ============================================================
;  The stats window
; ============================================================
; A block of text on a raised background, with a little space round it
CardAt(win, parts, x, y, wide, text, theme) {
    win.SetFont("s9 norm c" theme.text, "Segoe UI")
    body := win.AddText("x" (x + 10) " y" (y + 8) " w" (wide - 20) " 0x80 Background" theme.field, text)
    body.GetPos(, , , &tall)
    parts.Push(body)
    for edge in [[x, y, wide, 8], [x, y + 8, 10, tall], [x + wide - 10, y + 8, 10, tall], [x, y + 8 + tall, wide, 8]]
        parts.Push(win.AddText("x" edge[1] " y" edge[2] " w" edge[3] " h" edge[4] " Background" theme.field, ""))
    return y + tall + 16
}

HubCard(view, page, y, text) => CardAt(summaryWin, view.parts[page], 148, y, 440, text, view.theme)

HubAdd(view, page, options, text) {
    control := summaryWin.AddText(options, text)
    view.parts[page].Push(control)
    return control
}

; A row of big figures with a caption under each
HubTiles(view, page, y, items) {
    theme := view.theme
    wide := (440 - 4 * (items.Length - 1)) // items.Length
    for item in items {
        left := 148 + (A_Index - 1) * (wide + 4)
        summaryWin.SetFont("s14 bold c" theme.text, "Segoe UI")
        HubAdd(view, page, "x" left " y" y " w" wide " h28 Center 0x80 Background" theme.field, item[1])
        summaryWin.SetFont("s8 norm c" theme.muted, "Segoe UI")
        HubAdd(view, page, "x" left " y" (y + 28) " w" wide " h17 Center Background" theme.field, item[2])
    }
    return y + 54
}

; One bar for each value, oldest on the left. "" means there's no figure for that one.
HubChart(view, page, y, title, values) {
    theme := view.theme
    top := 0
    latest := ""
    for value in values {
        if (value != "") {
            top := Max(top, value)
            latest := value
        }
    }
    summaryWin.SetFont("s9 bold c" theme.text, "Segoe UI")
    HubAdd(view, page, "x148 y" y " w180 h17", title)
    summaryWin.SetFont("s9 norm c" theme.muted, "Segoe UI")
    HubAdd(view, page, "x328 y" y " w260 h17 Right", latest = "" ? "nothing yet"
        : "latest " Commas(Round(latest)) "      best " Commas(Round(top)))
    for value in values {
        level := (value = "" || top <= 0) ? 0 : Round(1000 * Max(0, value) / top)
        bar := summaryWin.AddProgress("x" (148 + (A_Index - 1) * 18) " y" (y + 19) " w16 h50 Vertical Range0-1000 c"
            . theme.good " Background" theme.field, level)
        view.parts[page].Push(bar)
    }
    return y + 80
}

; rows: each is an array of texts, the first column on the left and the rest on the right
HubTable(view, page, y, heads, widths, rows, best) {
    theme := view.theme
    summaryWin.SetFont("s8 norm c" theme.muted, "Segoe UI")
    left := 148
    for index, head in heads {
        HubAdd(view, page, "x" left " y" y " w" widths[index] " h16" (index > 1 ? " Right" : ""), head)
        left += widths[index]
    }
    y += 18
    for line, row in rows {
        summaryWin.SetFont("s9 " (line = best ? "bold c" theme.good : "norm c" theme.text), "Segoe UI")
        left := 148
        for index, cell in row {
            HubAdd(view, page, "x" left " y" y " w" widths[index] " h20 0x200 0x80 Background" theme.field
                . (index > 1 ? " Right" : ""), index > 1 ? cell "  " : "  " cell)
            left += widths[index]
        }
        y += 22
    }
    return y
}

HubSession(view) {
    if (stats.started = "") {
        view.titles[1] := "No session yet since the macro was opened"
        view.texts[1] := "Press " PrettyKey(cfg.KeyStart) " in Roblox to start one."
        view.bottoms[1] := HubCard(view, 1, 48, view.texts[1])
        return
    }
    view.titles[1] := running ? "Session so far" : stopReason = "" ? "Session finished" : stopReason
    view.texts[1] := SummaryText()
    y := HubTiles(view, 1, 48, [[stats.caught, "Caught"], [stats.caught ? PercentOf(stats.perfect, stats.caught) "%" : "-",
        "Perfect"], [PerHour(), "Per hour"], [Clock(SessionMs()), "Time"]])
    view.bottoms[1] := HubCard(view, 1, y, view.texts[1])
}

HubRecords(view) {
    total := NowTotals()
    view.titles[2] := "Personal bests and all-time stats"
    view.texts[2] := RecordsText()
    y := HubTiles(view, 2, 48, [[combo.best, "Longest perfect streak"], [total.BestStreak, "Longest catch streak"],
        [Commas(total.Caught), "Fish caught"]])
    view.bottoms[2] := HubCard(view, 2, y, view.texts[2])
}

HubTop(view) {
    view.titles[3] := "Heaviest catches"
    view.texts[3] := TopText()
    view.bottoms[3] := HubCard(view, 3, 48, view.texts[3])
}

HubExp(view) {
    view.titles[4] := "Exp efficiency by rod"
    view.texts[4] := ExpText()
    view.bottoms[4] := HubCard(view, 4, 48, view.texts[4])
}

HubPerfect(view) {
    trend := PerfectTrend(HistorySessions(), cfg.ActiveProfile)
    view.titles[5] := "Perfect catches"
    view.texts[5] := PerfectPageText(trend)
    y := HubCard(view, 5, 48, view.texts[5])
    if trend.bars.Length {
        theme := view.theme
        y += 8
        for level in trend.bars {
            bar := summaryWin.AddProgress("x" (148 + (A_Index - 1) * 18) " y" y " w16 h60 Vertical Range0-100 c"
                . theme.good " Background" theme.field, level)
            view.parts[5].Push(bar)
        }
        y += 64
    }
    view.bottoms[5] := y
}

HistoryField(fields, spot) => (fields.Length >= spot && IsNumber(fields[spot])) ? Number(fields[spot]) : ""

; Every saved session with 5 or more catches, and the one still going
ChartSessions() {
    sessions := []
    if FileExist(historyPath) {
        try {
            Loop Read historyPath {
                fields := []
                Loop Parse A_LoopReadLine, "CSV"
                    fields.Push(A_LoopField)
                if (fields.Length < 7 || !IsNumber(fields[5]) || !IsNumber(fields[6]) || fields[6] < 5)
                    continue
                sessions.Push({date: fields[1], rod: fields[4], minutes: Number(fields[5]), caught: Number(fields[6]),
                    perfect: HistoryField(fields, 18), xp: HistoryField(fields, 20), money: HistoryField(fields, 21)})
            }
        }
    }
    if (running && !stats.written && stats.caught >= 5) {
        rods := ""
        for name in stats.rods
            rods .= (rods = "" ? "" : " + ") name
        sessions.Push({date: FormatTime(stats.started, "yyyy-MM-dd"), rod: rods = "" ? cfg.ActiveProfile : rods,
            minutes: SessionMs() / 60000, caught: stats.caught, perfect: stats.perfect,
            xp: stats.xpCatches ? Round(stats.xp) : "",
            money: (stats.money >= 0 && stats.moneyStart >= 0) ? stats.money - stats.moneyStart : ""})
    }
    return sessions
}

DayName(date) {
    plain := StrReplace(date, "-")
    return RegExMatch(plain, "^\d{8}$") ? FormatTime(plain, "ddd d MMM") : date
}

HubTime(view) {
    view.titles[6] := "Over time"
    sessions := ChartSessions()
    if !sessions.Length {
        view.texts[6] := "A bar appears here for each session with 5 or more catches."
        view.bottoms[6] := HubCard(view, 6, 48, view.texts[6])
        return
    }
    fishRate := []
    perfect := []
    xp := []
    money := []
    for session in sessions {
        if (A_Index <= sessions.Length - 24)
            continue
        fishRate.Push(session.minutes >= 1 ? session.caught * 60 / session.minutes : "")
        perfect.Push(session.perfect = "" ? "" : 100 * session.perfect / session.caught)
        xp.Push((session.xp = "" || session.minutes < 1) ? "" : session.xp * 60 / session.minutes)
        money.Push(session.money)
    }
    y := HubChart(view, 6, 48, "Fish per hour", fishRate)
    y := HubChart(view, 6, y, "Perfect %", perfect)
    y := HubChart(view, 6, y, "XP per hour", xp)
    y := HubChart(view, 6, y, "C$ gained", money)
    shown := fishRate.Length
    first := DayName(sessions[sessions.Length - shown + 1].date)
    last := DayName(sessions[sessions.Length].date)
    view.texts[6] := "One bar per session with 5 or more catches, " first " to " last " (" shown " shown)."
        . "`nPerfect % starts from version 4.05, XP and C$ from 4.08."
    view.bottoms[6] := HubCard(view, 6, y, view.texts[6])
    for index, value in fishRate
        view.texts[6] .= "`n" index ":  " (value = "" ? "-" : Round(value)) " fish/h,  "
            . (perfect[index] = "" ? "-" : Round(perfect[index]) "%") " perfect,  "
            . (xp[index] = "" ? "-" : Commas(Round(xp[index]))) " XP/h,  "
            . (money[index] = "" ? "-" : Commas(money[index])) " C$"
}

; Adds sessions together under one name
GroupSessions(sessions, key) {
    groups := []
    spots := Map()
    for session in sessions {
        name := key = "rod" ? (InStr(session.rod, " + ") ? "Mixed rods" : session.rod) : session.date
        if !spots.Has(name) {
            groups.Push({name: name, minutes: 0, caught: 0, perfect: 0, judged: 0, xp: 0, xpMinutes: 0, money: ""})
            spots[name] := groups.Length
        }
        group := groups[spots[name]]
        group.minutes += session.minutes
        group.caught += session.caught
        if (session.perfect != "") {
            group.perfect += session.perfect
            group.judged += session.caught
        }
        if (session.xp != "") {
            group.xp += session.xp
            group.xpMinutes += session.minutes
        }
        if (session.money != "")
            group.money := (group.money = "" ? 0 : group.money) + session.money
    }
    return groups
}

GroupCells(group, name) => [name, Format("{:.1f}", group.minutes / 60), Commas(group.caught),
    group.minutes >= 1 ? Round(group.caught * 60 / group.minutes) : "-",
    group.judged ? PercentOf(group.perfect, group.judged) "%" : "-",
    group.xpMinutes >= 1 ? Commas(Round(group.xp * 60 / group.xpMinutes)) : "-"]

HubRods(view) {
    view.titles[7] := "Rods and days"
    sessions := ChartSessions()
    if !sessions.Length {
        view.texts[7] := "Your rods and days are compared here after a session with 5 or more catches."
        view.bottoms[7] := HubCard(view, 7, 48, view.texts[7])
        return
    }
    heads := ["Rod", "Hours", "Fish", "Fish/h", "Perfect", "XP/h"]
    widths := [150, 52, 60, 54, 56, 68]
    ; most used rods first
    rods := []
    for group in GroupSessions(sessions, "rod") {
        place := 1
        while (place <= rods.Length && rods[place].minutes >= group.minutes)
            place += 1
        rods.InsertAt(place, group)
    }
    rows := []
    best := 0
    top := 0
    bestRod := ""
    for group in rods {
        if (A_Index > 6)
            break
        rows.Push(GroupCells(group, group.name))
        speed := group.minutes >= 10 ? group.caught * 60 / group.minutes : 0
        if (speed > top && group.name != "Mixed rods") {
            top := speed
            best := rows.Length
            bestRod := group.name
        }
    }
    y := HubTable(view, 7, 48, heads, widths, rows, best)
    text := ""
    for row in rows
        text .= "`n" row[1] ":  " row[2] " h,  " row[3] " fish,  " row[4] " per hour,  " row[5] " perfect,  " row[6] " XP/h"
    ; the last 7 days fished, newest first
    days := GroupSessions(sessions, "date")
    dayRows := []
    bestDay := 0
    most := 0
    mostName := ""
    mostFish := 0
    Loop Min(7, days.Length) {
        group := days[days.Length - A_Index + 1]
        dayRows.Push(GroupCells(group, DayName(group.name)))
        if (group.caught > mostFish) {
            mostFish := group.caught
            bestDay := dayRows.Length
        }
    }
    for group in days {
        if (group.caught > most) {
            most := group.caught
            mostName := DayName(group.name)
        }
    }
    heads := ["Day", "Hours", "Fish", "Fish/h", "Perfect", "XP/h"]
    y := HubTable(view, 7, y + 12, heads, widths, dayRows, bestDay)
    for row in dayRows
        text .= "`n" row[1] ":  " row[2] " h,  " row[3] " fish,  " row[4] " per hour,  " row[5] " perfect,  " row[6] " XP/h"
    words := (bestRod = "" ? "Fastest rod: needs 10 minutes with one rod."
        : "Fastest rod:  " bestRod " (" Round(top) " fish an hour)")
        . "`nBiggest day:  " mostName " (" Commas(most) " fish)"
    view.texts[7] := words text
    view.bottoms[7] := HubCard(view, 7, y + 10, words)
}

HubGoals(view) {
    theme := view.theme
    view.titles[8] := "Goals"
    y := 48
    text := ""
    for kind in GoalList() {
        info := GoalInfo(kind)
        summaryWin.SetFont("s11 bold c" theme.text, "Segoe UI")
        HubAdd(view, 8, "x148 y" y " w330 h22", info.title)
        summaryWin.SetFont("s11 bold c" theme.good, "Segoe UI")
        HubAdd(view, 8, "x478 y" y " w110 h22 Right", info.short)
        bar := summaryWin.AddProgress("x148 y" (y + 25) " w440 h10 Range0-1000 c" theme.good " Background" theme.field,
            Round(1000 * info.part))
        view.parts[8].Push(bar)
        summaryWin.SetFont("s9 norm c" theme.muted, "Segoe UI")
        HubAdd(view, 8, "x148 y" (y + 39) " w440 h34", info.detail "`n" info.eta)
        text .= "`n" info.title ":  " info.short ".  " info.detail ".  " info.eta
        y += 82
    }
    if (text = "") {
        text := "`nNo goals set. Add a level, C$ or catch target and a progress bar with the time left appears here "
            . "and in the earnings box."
        y := HubCard(view, 8, y, SubStr(text, 2))
    }
    view.texts[8] := SubStr(text, 2)
    summaryWin.SetFont("s9 norm c" theme.text, "Segoe UI")
    button := summaryWin.AddButton("x148 y" (y + 4) " w140 h28", "Set goals")
    button.OnEvent("Click", (*) => GoToGoals())
    view.parts[8].Push(button)
    view.bottoms[8] := y + 34
}

GoToGoals() {
    OpenSettings()
    GoToPage(17)
}

HubCycle(view) {
    theme := view.theme
    view.titles[9] := "Cycle times"
    times := stats.pace
    rows := [["Casting", times.castMs, times.castN], ["Waiting for SHAKE", times.biteMs, times.biteN],
        ["Shaking", times.shakeMs, times.shakeN], ["Reeling", stats.reelMs, stats.reelCount],
        ["After the catch", times.finishMs, times.finishN]]
    longest := 0
    total := 0
    for row in rows {
        each := row[3] ? row[2] / row[3] : 0
        row.Push(each)
        longest := Max(longest, each)
        total += each
    }
    y := 48
    text := ""
    if !total {
        text := "Fish for a moment and the time each part of a catch takes appears here."
        y := HubCard(view, 9, y, text)
    } else {
        summaryWin.SetFont("s9 norm c" theme.muted, "Segoe UI")
        HubAdd(view, 9, "x148 y" y " w440 h18", "Average for each part of a catch, this session")
        y += 24
        for row in rows {
            summaryWin.SetFont("s9 norm c" theme.text, "Segoe UI")
            HubAdd(view, 9, "x148 y" y " w120 h18", row[1])
            bar := summaryWin.AddProgress("x272 y" (y + 3) " w250 h12 Range0-1000 c" theme.good " Background" theme.field,
                Round(1000 * row[4] / longest))
            view.parts[9].Push(bar)
            HubAdd(view, 9, "x528 y" y " w60 h18 Right", row[3] ? Format("{:.2f}", row[4] / 1000) " s" : "-")
            text .= "`n" row[1] ":  " (row[3] ? Format("{:.2f}", row[4] / 1000) " s" : "-")
            y += 24
        }
        words := "A whole catch takes about " Format("{:.1f}", total / 1000) " s."
            . "`nCasts with no bite:  " times.failN
            . (times.failN ? ",  costing " ShortTime(times.failMs) " altogether" : "")
        text .= "`n" words
        y := HubCard(view, 9, y + 6, words)
    }
    waits := PaceText()
    view.texts[9] := (SubStr(text, 1, 1) = "`n" ? SubStr(text, 2) : text) "`n`n" waits
    view.bottoms[9] := HubCard(view, 9, y + 10, waits)
}

RareText() {
    if !stats.rare.Length
        return RareLimit() ? "None yet this session at 1/" Commas(RareLimit()) " or rarer."
            : "Tracking is off. Turn it on under Settings, Catches."
    sorted := []
    for item in stats.rare {
        place := 1
        while (place <= sorted.Length && sorted[place].chance >= item.chance)
            place += 1
        sorted.InsertAt(place, item)
    }
    text := ""
    for item in sorted {
        if (A_Index > 25) {
            text .= "`n(" sorted.Length - 25 " more not shown)"
            break
        }
        text .= "`n" item.time "   " item.name "   " (item.kg = "" ? "-" : item.kg " kg") "   1/" Commas(item.chance)
    }
    return SubStr(text, 2)
}

HubRare(view) {
    view.titles[10] := "Rare catches this session"
    view.texts[10] := RareText()
    view.bottoms[10] := HubCard(view, 10, 48, view.texts[10])
}

; Matches the pop-up windows to the rest: dark title bar and buttons
DressUp(win) {
    theme := PopupColours()
    dark := IsDarkColour(theme.bg)
    DarkTitle(win.Hwnd, dark)
    for hwnd, control in win {
        kind := control.Type
        if (kind = "Button" || kind = "CheckBox" || kind = "ListView")
            VisualStyle(control, dark ? "DarkMode_Explorer" : "")
    }
}

; ============================================================
;  Goals
; ============================================================
GoalList() {
    list := []
    if (cfg.GoalLevel > 0)
        list.Push("Level")
    if (cfg.GoalMoney > 0)
        list.Push("Money")
    if (cfg.GoalCatches > 0)
        list.Push("Catches")
    return list
}

; The level or C$ now, remembering the last reading for when the macro is idle. -1 if never read.
GoalNow(kind) {
    if (kind = "Catches")
        return NowTotals().Caught
    value := kind = "Level" ? stats.level : stats.money
    stored := ""
    try stored := IniRead(totalsPath, "Goal", kind "Now", "")
    if (value >= 0) {
        if (stored != String(value))
            try IniWrite value, totalsPath, "Goal", kind "Now"
        return value
    }
    return IsNumber(stored) ? Number(stored) : -1
}

; Where you were when the goal was set. "" until it is known.
GoalStart(kind, target, now) {
    saved := ""
    try saved := IniRead(totalsPath, "Goal", kind, "")
    parts := StrSplit(saved, "|")
    if (parts.Length = 2 && parts[1] = String(target) && IsNumber(parts[2])
        && !(kind = "Catches" && now < Number(parts[2])))
        return Number(parts[2])
    if (now < 0)
        return ""
    try IniWrite target "|" now, totalsPath, "Goal", kind
    ; already there when it was set: nothing to announce
    if (kind != "Catches" && now >= target)
        try IniWrite target, totalsPath, "Goal", kind "Done"
    return now
}

GoalInfo(kind) {
    target := kind = "Level" ? cfg.GoalLevel : kind = "Money" ? cfg.GoalMoney : cfg.GoalCatches
    now := GoalNow(kind)
    start := GoalStart(kind, target, now)
    info := {kind: kind, target: target, part: 0, short: "-", detail: "", eta: "", done: false,
        title: kind = "Level" ? "Reach level " Commas(target) : kind = "Money" ? "Have " Commas(target) " C$"
            : "Catch " Commas(target) " more fish"}
    if (start = "") {
        info.detail := "Waiting to read your " (kind = "Level" ? "level" : "C$")
        info.eta := "It's read while fishing, with level and C$ tracking on."
        return info
    }
    left := 0
    speed := 0
    if (kind = "Catches") {
        got := now - start
        info.part := got / target
        info.detail := Commas(Min(got, target)) " of " Commas(target) " caught"
        left := target - got
        ms := SessionMs()
        if (ms >= 120000 && stats.caught) {
            speed := stats.caught * 3600000 / ms
        } else {
            total := NowTotals()
            speed := total.Seconds >= 600 ? total.Caught * 3600 / total.Seconds : 0
        }
    } else if (kind = "Level") {
        through := (stats.level = now && stats.barLevel = now && stats.barFrac >= 0) ? stats.barFrac : 0
        info.part := target > start ? (now + through - start) / (target - start) : 1
        info.detail := "Level " Commas(now) " of " Commas(target)
        left := target - now - through
        if (stats.level >= 0) {
            speed := LevelsFromBar()
            if (speed = "")
                speed := Hourly(stats.level - stats.levelStart, stats.levelFromMs, stats.levelAt)
            if (speed = "")
                speed := 0
        }
    } else {
        info.part := target > start ? (now - start) / (target - start) : 1
        info.detail := Commas(now) " of " Commas(target) " C$"
        left := target - now
        ms := SessionMs()
        if (stats.money >= 0 && stats.moneyStart >= 0 && stats.money > stats.moneyStart && ms >= 600000)
            speed := (stats.money - stats.moneyStart) * 3600000 / ms
    }
    info.done := (kind = "Catches") ? now - start >= target : now >= target
    if info.done {
        info.part := 1
        info.short := "Done"
        info.eta := "Goal reached"
        return info
    }
    info.part := Max(0, Min(1, info.part))
    info.short := Floor(100 * info.part) "%"
    if (speed > 0)
        info.eta := "About " Duration(left / speed * 3600000) " of fishing to go"
    else
        info.eta := kind = "Money" ? "Time left appears once you've sold fish during a session."
            : "Time left appears after a few minutes of fishing."
    return info
}

; Says so once when a goal is reached
CheckGoals() {
    for kind in GoalList() {
        info := GoalInfo(kind)
        if !info.done
            continue
        told := ""
        try told := IniRead(totalsPath, "Goal", kind "Done", "")
        key := String(info.target)
        if (kind = "Catches") {
            saved := ""
            try saved := IniRead(totalsPath, "Goal", kind, "")
            key := saved        ; the same number set again later counts afresh
        }
        if (told = key)
            continue
        try IniWrite key, totalsPath, "Goal", kind "Done"
        Say("Goal reached. " info.title)
        Notify("DiscordCatches", "Goal reached: " info.title)
    }
}

; "1,500,000", "500k" or "1.5m" as a number. Anything else is 0, meaning no goal.
ParseAmount(text) {
    clean := StrLower(RegExReplace(text, "[,\s$]"))
    if !RegExMatch(clean, "^(\d+(?:\.\d+)?)([kmb]?)$", &found)
        return 0
    scale := found[2] = "k" ? 1000 : found[2] = "m" ? 1000000 : found[2] = "b" ? 1000000000 : 1
    return Round(Min(Number(found[1]) * scale, 999999999999))
}

; ============================================================
;  Shorter waits between catches
; ============================================================
; The pause before recasting and the wait for a first SHAKE can be shorter than the settings
; say. Both are only ever shortened, and go straight back if casts start being missed.
PaceProfile() {
    if (waitTrim.profile = cfg.ActiveProfile)
        return
    waitTrim.profile := cfg.ActiveProfile
    waitTrim.trim := ReadCount("Pace." waitTrim.profile, "Trim")
    waitTrim.reelTrim := ReadCount("Pace." waitTrim.profile, "ReelTrim")
    waitTrim.rest := ReadCount("Pace." waitTrim.profile, "Rest")
    waitTrim.casts := 0
    waitTrim.duds := 0
    waitTrim.gaps := []
}

PaceSave() {
    try IniWrite waitTrim.trim, totalsPath, "Pace." waitTrim.profile, "Trim"
    try IniWrite waitTrim.reelTrim, totalsPath, "Pace." waitTrim.profile, "ReelTrim"
    try IniWrite waitTrim.rest, totalsPath, "Pace." waitTrim.profile, "Rest"
}

RecastPause() {
    if (!cfg.AutoSpeed || !cfg.SpeedRecast)
        return cfg.RecastDelayMs
    PaceProfile()
    return Max(Min(cfg.RecastDelayMs, 100), cfg.RecastDelayMs - waitTrim.trim)
}

; The longest the reel screen has been missing in the middle of a recent reel
WorstGap() {
    worst := 0
    for gap in waitTrim.gaps
        worst := Max(worst, gap)
    return worst
}

; A rod with slash gets more care: a slash can hide the reel screen for a moment, so it takes more
; reels to learn from and keeps a wider margin over the longest gap seen.
GapFactor() {
    return cfg.HasSlash ? 3.0 : 2.5
}
ReelsNeeded() {
    return cfg.HasSlash ? 60 : 40
}

; How long the reel screen has to be gone before a reel counts as finished. Never below 150 ms,
; and never less than 2.5 times (3 with slash) the longest gap seen in recent reels.
ReelEndNow() {
    if (!cfg.AutoSpeed || !cfg.SpeedReel)
        return cfg.ReelEndMs
    PaceProfile()
    if (waitTrim.gaps.Length < (cfg.HasSlash ? 30 : 10))
        return cfg.ReelEndMs        ; the first reels of a session are left alone, to see how the screen behaves
    shorter := Max(Min(cfg.ReelEndMs, 150), cfg.ReelEndMs - waitTrim.reelTrim)
    return Min(cfg.ReelEndMs, Max(shorter, Round(GapFactor() * WorstGap())))
}

; The longest gap in one reel is noted when it ends
PaceGap(worst) {
    if (!cfg.AutoSpeed || !cfg.SpeedReel)
        return
    PaceProfile()
    waitTrim.gaps.Push(worst)
    if (waitTrim.gaps.Length > 60)
        waitTrim.gaps.RemoveAt(1)
}

; Room for another 25 ms off the reel wait: enough reels seen, and it stays well clear of any gap
ReelRoom() {
    if (waitTrim.gaps.Length < ReelsNeeded())
        return false
    after := cfg.ReelEndMs - waitTrim.reelTrim - 25
    return after >= 150 && after >= Round(GapFactor() * WorstGap())
}

; A reel the macro thought was over was still on the screen after all
PaceEarly() {
    if (!cfg.AutoSpeed || !cfg.SpeedReel)
        return
    PaceProfile()
    if (waitTrim.reelTrim <= 0)
        return
    waitTrim.reelTrim := Max(0, waitTrim.reelTrim - 75)
    waitTrim.rest := 300
    waitTrim.casts := 0
    waitTrim.duds := 0
    PaceSave()
}

; How the first cast after a catch went. Casting too soon shows up as a cast with no bite.
; The reel wait is only shortened once the pause before recast has gone as far as it will,
; and it is the first to be given back.
PaceCast(bit) {
    if !cfg.AutoSpeed
        return
    PaceProfile()
    waitTrim.casts += 1
    if !bit
        waitTrim.duds += 1
    if (waitTrim.rest > 0)
        waitTrim.rest -= 1
    reelOn := cfg.SpeedReel && waitTrim.reelTrim > 0
    recastOn := cfg.SpeedRecast && waitTrim.trim > 0
    if (waitTrim.duds >= 2 && (reelOn || recastOn)) {
        ; two misses within 30 casts: back off, and leave it alone for a good while
        if reelOn
            waitTrim.reelTrim := Max(0, waitTrim.reelTrim - 50)
        else
            waitTrim.trim := Max(0, waitTrim.trim - 50)
        waitTrim.rest := 300
        waitTrim.casts := 0
        waitTrim.duds := 0
        PaceSave()
    } else if (waitTrim.casts >= 30) {
        if (waitTrim.duds = 0 && !waitTrim.rest) {
            if (cfg.SpeedRecast && cfg.RecastDelayMs - waitTrim.trim > 100)
                waitTrim.trim += 25
            else if (cfg.SpeedReel && ReelRoom())
                waitTrim.reelTrim += 25
        }
        waitTrim.casts := 0
        waitTrim.duds := 0
        PaceSave()
    }
}

; Back to the settings, for the rod profile in use
PaceReset() {
    PaceProfile()
    waitTrim.trim := 0
    waitTrim.reelTrim := 0
    waitTrim.rest := 0
    waitTrim.casts := 0
    waitTrim.duds := 0
    waitTrim.gaps := []
    PaceSave()
}

PaceStartOver() {
    PaceReset()
    settingsWin.Opt("+OwnDialogs")
    MsgBox("The waits are back to your settings for this rod profile. They shorten again as casts keep working.",
        "Shorter waits", "Iconi")
}

; How long to wait for the first SHAKE before casting again
FirstShakeWait() {
    if (!cfg.AutoSpeed || !cfg.SpeedFirst || stats.failed || stats.pace.bites.Length < 20)
        return cfg.FirstShakeMs
    longest := 0
    for bite in stats.pace.bites
        longest := Max(longest, bite)
    return Min(cfg.FirstShakeMs, Max(2000, Round(longest * 1.5 + 400)))
}

PaceBegin() {
    if cfg.AutoSpeed
        PaceProfile()           ; read now, not in the middle of the next reel
    now := A_TickCount
    if (stats.pace.endedAt && now - stats.pace.endedAt < 8000) {
        stats.pace.finishMs += now - stats.pace.endedAt
        stats.pace.finishN += 1
    }
    stats.pace.endedAt := 0
}

PaceShaking(began) {
    stats.pace.shakeFrom := A_TickCount
    stats.pace.firstAt := 0
    stats.pace.castMs += stats.pace.shakeFrom - began
    stats.pace.castN += 1
}

PaceBite(bit, began) {
    now := A_TickCount
    if bit {
        first := stats.pace.firstAt ? stats.pace.firstAt : now
        stats.pace.biteMs += first - stats.pace.shakeFrom
        stats.pace.biteN += 1
        stats.pace.shakeMs += now - first
        stats.pace.shakeN += 1
        stats.pace.bites.Push(first - stats.pace.shakeFrom)
        if (stats.pace.bites.Length > 60)
            stats.pace.bites.RemoveAt(1)
    } else {
        stats.pace.failMs += now - began
        stats.pace.failN += 1
    }
    if stats.pace.afterReel
        PaceCast(bit)
    stats.pace.afterReel := false
}

; A reel has just ended
PaceEnd() {
    stats.pace.endedAt := A_TickCount - ReelEndNow()
    stats.pace.saved += (cfg.RecastDelayMs - RecastPause()) + (cfg.ReelEndMs - ReelEndNow())
}

ShortTime(ms) => ms < 90000 ? Round(ms / 1000) " s" : Duration(ms)

PaceText() {
    if !cfg.AutoSpeed
        return "Shortening waits automatically is off (Learning page)."
    PaceProfile()
    first := FirstShakeWait()
    return "Pause before recast:  " RecastPause() " ms  (your setting " cfg.RecastDelayMs " ms)"
        . "`nReel counts as finished after:  " ReelEndNow() " ms  (your setting " cfg.ReelEndMs " ms)"
        . "`nGiving up on a cast with no bite:  " Format("{:.1f}", first / 1000) " s  (your setting "
        . Format("{:.1f}", cfg.FirstShakeMs / 1000) " s)"
        . "`nTime saved this session:  about " ShortTime(stats.pace.saved)
        . "`nMost of a catch is the game's own time, so expect a small gain."
        . (stats.pace.bites.Length < 20 ? "`nThe give-up time adjusts after 20 bites." : "")
        . (cfg.SpeedReel && cfg.HasSlash ? "`nThis rod has slash, so the reel wait is shortened more carefully." : "")
        . (cfg.SpeedReel && waitTrim.gaps.Length < ReelsNeeded() ? "`nThe reel wait adjusts after " ReelsNeeded() " reels this session." : "")
}

; ============================================================
;  Confetti for a new longest perfect streak
; ============================================================
; A small see-through window near the streak counter, well above the reel bar
Celebrate(trial := false) {
    if (!trial && (!cfg.Confetti || (cfg.HideAway && !WinActive(Game))))
        return
    StopConfetti()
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
    across := Min(460, wide)
    down := Min(380, Round(tall * 0.6))
    middleX := left + wide // 2
    middleY := top + Round(tall * 0.26)
    if (combo.win && DllCall("IsWindowVisible", "Ptr", combo.win.Hwnd)) {
        WinGetPos(&boxX, &boxY, &boxWide, &boxTall, combo.win)
        middleX := boxX + boxWide // 2
        middleY := boxY + boxTall // 2
    }
    x := Max(left, Min(middleX - across // 2, left + wide - across))
    y := Max(top, Min(middleY - Round(down * 0.45), top + Round(tall * 0.74) - down))
    window := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x08000020")
    window.BackColor := "010101"
    try WinSetTransColor("010101", window)
    window.Show("NoActivate x" x " y" y " w" across " h" down)
    WinSetTransColor("010101", window)
    DllCall("SetWindowDisplayAffinity", "Ptr", window.Hwnd, "UInt", 0x11)
    confetti.brushes := []
    for colour in [0x6D4DFF, 0x3FD2FF, 0x84DC3D, 0xFFB23D, 0xFF6BB5, 0x3D8AFF]     ; blue, green, red order
        confetti.brushes.Push(DllCall("CreateSolidBrush", "UInt", colour, "Ptr"))
    confetti.clear := DllCall("CreateSolidBrush", "UInt", 0x010101, "Ptr")
    confetti.bits := []
    Loop 90 {
        angle := Random(0.0, 6.283)
        speed := Random(90.0, 460.0)
        confetti.bits.Push({x: middleX - x + 0.0, y: middleY - y + 0.0, vx: Cos(angle) * speed,
            vy: Sin(angle) * speed - 170, size: Random(6, 11), spin: Random(0.0, 6.283), turn: Random(6.0, 17.0),
            colour: Random(1, 6)})
    }
    confetti.win := window
    confetti.wide := across
    confetti.tall := down
    confetti.from := A_TickCount
    confetti.at := confetti.from
    SetTimer ConfettiStep, 25
}

ConfettiStep() {
    wasCritical := A_IsCritical
    Critical
    now := A_TickCount
    if (!confetti.win || now - confetti.from >= 1600) {
        StopConfetti()
        Critical wasCritical
        return
    }
    step := Min(0.06, (now - confetti.at) / 1000)
    confetti.at := now
    try {
        if MakeCanvas(confettiImg, confetti.wide, confetti.tall) {
            rect := Buffer(16, 0)
            NumPut("Int", confetti.wide, rect, 8)
            NumPut("Int", confetti.tall, rect, 12)
            DllCall("FillRect", "Ptr", confettiImg.dc, "Ptr", rect, "Ptr", confetti.clear)
            for bit in confetti.bits {
                bit.vx *= 1 - 1.4 * step
                bit.vy := bit.vy * (1 - 1.1 * step) + 430 * step
                bit.x += bit.vx * step
                bit.y += bit.vy * step
                bit.spin += bit.turn * step
                across := Max(2, Round(bit.size * Abs(Cos(bit.spin))))
                NumPut("Int", Round(bit.x), rect, 0)
                NumPut("Int", Round(bit.y), rect, 4)
                NumPut("Int", Round(bit.x) + across, rect, 8)
                NumPut("Int", Round(bit.y) + bit.size - 2, rect, 12)
                DllCall("FillRect", "Ptr", confettiImg.dc, "Ptr", rect, "Ptr", confetti.brushes[bit.colour])
            }
            target := DllCall("GetDC", "Ptr", confetti.win.Hwnd, "Ptr")
            DllCall("BitBlt", "Ptr", target, "Int", 0, "Int", 0, "Int", confetti.wide, "Int", confetti.tall
                , "Ptr", confettiImg.dc, "Int", 0, "Int", 0, "UInt", 0x00CC0020)
            DllCall("ReleaseDC", "Ptr", confetti.win.Hwnd, "Ptr", target)
        }
    }
    Critical wasCritical
}

StopConfetti() {
    SetTimer ConfettiStep, 0
    if confetti.win {
        confetti.win.Destroy()
        confetti.win := 0
    }
    for brush in confetti.brushes
        DllCall("DeleteObject", "Ptr", brush)
    confetti.brushes := []
    if confetti.clear {
        DllCall("DeleteObject", "Ptr", confetti.clear)
        confetti.clear := 0
    }
}

; ============================================================
;  Mini mode: one small pill instead of the boxes
; ============================================================
PillWanted() => cfg.MiniMode && !testWin
    && (!cfg.HideAway || WinActive(Game) || WinActive("ahk_pid " myPid)) ? true : false

BuildPill() {
    wasCritical := A_IsCritical
    Critical
    if pill.win {
        pill.win.Destroy()
        pill.win := 0
    }
    if cfg.MiniMode {
        theme := CurrentTheme()
        window := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x08000000")
        window.BackColor := theme.bg
        full := Sized(384)
        window.SetFont(FontSize(10) " norm c" theme.good, "Segoe UI")
        pill.dot := window.AddText("x14 y" Sized(7) " w" Sized(14) " h" Sized(19), Chr(0x25CF))
        window.SetFont(FontSize(10) " bold c" theme.text, "Segoe UI")
        left := 14 + Sized(16)
        pill.state := window.AddText("x" left " y" Sized(7) " w" Sized(144) " h" Sized(19), "")
        window.SetFont(FontSize(10) " norm c" theme.text, "Segoe UI")
        left += Sized(144)
        pill.caught := window.AddText("x" left " y" Sized(7) " w" Sized(96) " h" Sized(19) " Center", "")
        window.SetFont(FontSize(10) " bold c" theme.good, "Segoe UI")
        left += Sized(96)
        pill.streak := window.AddText("x" left " y" Sized(7) " w" (full - left - 14) " h" Sized(19) " Right", "")
        window.SetFont(FontSize(8) " norm c" theme.warn, "Segoe UI")
        pill.note := window.AddText("x16 y" Sized(30) " w" (full - 32) " h" Sized(30) " Center Hidden", "")
        pill.win := window
        pill.width := full
        pill.height := Sized(33)
        pill.shown := ""
        ShowPill()
        SetClickThrough()
        UpdatePill()
    } else {
        Vanish("pill")
    }
    Critical wasCritical
}

ShowPill() {
    if !pill.win
        return
    if !PillWanted() {
        pill.win.Hide()
        Vanish("pill")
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
    ; usual spot: bottom left, where the status panel sits
    x := left + 90
    y := top + tall - Round(pill.height * A_ScreenDPI / 96) - 8
    if (IsNumber(cfg.MiniX) && IsNumber(cfg.MiniY)) {
        minX := SysGet(76)
        minY := SysGet(77)
        if (cfg.MiniX > minX - 200 && cfg.MiniX < minX + SysGet(78) - 60
            && cfg.MiniY > minY - 20 && cfg.MiniY < minY + SysGet(79) - 30) {
            x := cfg.MiniX
            y := cfg.MiniY
        }
    }
    KeepOnScreen(&x, &y, pill.width, pill.height)
    Appear("pill", pill.win, "NoActivate x" x " y" y " w" pill.width " h" pill.height)
    if cfg.SoftWindows {
        try {
            WinGetPos(, , &across, &down, pill.win)
            corner := Round(Sized(33) * A_ScreenDPI / 96)
            WinSetRegion("0-0 W" across " H" down " R" corner "-" corner, pill.win)
        }
    }
}

UpdatePill() {
    if (!pill.win || BeingDragged())
        return
    wasCritical := A_IsCritical
    Critical
    if (PillWanted() != (DllCall("IsWindowVisible", "Ptr", pill.win.Hwnd) ? true : false))
        ShowPill()
    theme := CurrentTheme()
    ; only the first few words fit: "Reeling, about 3 s left" shows as "Reeling"
    words := RegExReplace(stateText, "( - |,).*")
    note := warning
    if (stateKind = "bad" && words != "Stopped") {
        ; why it stopped goes underneath, where there's room for it
        words := "Stopped"
        if (note = "")
            note := stateText
    }
    colour := theme.%stateKind%
    if (pill.shown != colour) {
        pill.shown := colour
        pill.dot.SetFont(FontSize(10) " norm c" colour, "Segoe UI")
    }
    SetText(pill.state, words)
    SetText(pill.caught, stats.caught " caught")
    SetText(pill.streak, combo.count " perfect")
    SetText(pill.note, note)
    tall := note = "" ? Sized(33) : Sized(64)
    if (tall != pill.height) {
        pill.height := tall
        pill.note.Visible := (note != "")
        ShowPill()
    }
    Critical wasCritical
}

ToggleMini() {
    cfg.MiniMode := cfg.MiniMode ? 0 : 1
    IniWrite cfg.MiniMode, iniPath, "Settings", "MiniMode"
    if cfg.MiniMode
        GraphHide()
    BuildPill()
    ShowPanel()
    ShowLive()
    ShowEarn()
    ShowStreak()
    ShowRodBox()
}

MiniKey(*) => ToggleMini()

; An older settings file might already use the mini mode key for something else
FreeMiniKey() {
    for choice in [cfg.KeyMini, "F9", "F10", "F4", "F3", "F2"] {
        used := false
        for key in [cfg.KeyStart, cfg.KeyPause, cfg.KeyHelp, cfg.KeySettings, cfg.KeyQuit] {
            if (key = choice)
                used := true
        }
        if (!used && choice != "") {
            if (choice != cfg.KeyMini) {
                cfg.KeyMini := choice
                IniWrite choice, iniPath, "Settings", "KeyMini"
            }
            return
        }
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
    if (!cfg.ReelGraph || cfg.MiniMode || !GameRect(&cx, &cy, &w, &h))
        return
    if !graph.win {
        theme := PopupColours()
        window := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x08000020")
        window.BackColor := theme.bg
        window.SetFont("s15 bold c" theme.good, "Segoe UI")
        graph.label := window.AddText("x10 y5 w90 h29", "")
        window.SetFont("s8 norm c" theme.muted, "Segoe UI")
        window.AddText("x102 y15 w88 h16", "reel progress")
        window.SetFont("s10 norm c" theme.text, "Segoe UI")
        graph.time := window.AddText("x190 y11 w61 h20 Right", "")
        graph.bars := []
        Loop 60
            graph.bars.Push(window.AddProgress("x" (11 + (A_Index - 1) * 4) " y37 w4 h52 Vertical Range0-100 c"
                . theme.good " Background" theme.field, 0))
        graph.strip := window.AddProgress("x11 y93 w240 h5 Range0-100 c" theme.good " Background" theme.field, 0)
        window.AddText("x0 y0 w262 h3 Background" theme.good, "")
        graph.win := window
        for index, value in graph.values
            graph.bars[index].Value := value
    }
    ; just to the right of the reel bar, clear of everything the macro reads
    graph.win.Show("NoActivate x" (cx + Round(w * 1364 / 1919)) " y" (cy + Round(h * 868 / 1079)) " w262 h106")
    RoundOff(graph.win)
    WinSetTransparent 232, graph.win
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
    graph.label.Value := Round(level * 100) "%"
    graph.time.Value := Format("{:.1f}", ms / 1000) " s"
    graph.strip.Value := Round(level * 100)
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
        . "`nLongest perfect streak:  " BestLine("PerfectStreak")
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
        if (parts.Length = 4 && (parts[2] = "Smart" || tuneList.Has(parts[2]))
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
        MsgBox "There are no learned changes to undo for the '" cfg.ActiveProfile "' profile.", "Undo", "Iconi"
        return
    }
    name := entries[found][2]
    back := Number(entries[found][3])
    now := name = "Smart" ? lrn.smartOn : TuneValue(name)
    answer := MsgBox("Undo the last learned change?`n`n" ChangeName(name) " will go from " ChangeValue(name, now)
        . " back to " ChangeValue(name, back) ".", "Undo", "YesNo Icon? Default2")
    if (answer != "Yes" || settingsWin != win)
        return
    if !ApplySettings(controls, before)       ; keep any other changes made in this window
        return
    CloseSettings()
    lrn.kind := ""
    if (name = "Smart") {
        lrn.smartOn := back ? 1 : 0
        lrn.rest := 300                       ; don't compare again straight away
    } else {
        ; don't try the same change again straight away
        lrn.dirs[name] := Number(entries[found][4]) > back ? -1 : 1
        SetTuneValue(name, back)
    }
    SaveLearning()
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
            . "on the Catches page."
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
        text .= "`nCaught " stats.caught " (" stats.perfect " perfect), lost " stats.lost ", time " Clock(SessionMs())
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
    frame.fresh := false      ; set once a new picture has been taken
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
    frame.fresh := true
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

; Finds the bar in the picture Look has just taken, for when the fish line is missed.
; Without the line, only a bar of the same width close to where it just was is believed.
; "since" is how long ago (ms) it was at lastBar.
LookBar(lastBar, lastSize, since, &bar, &size) {
    if (!frame.fresh || lastBar = "" || !lastSize)
        return false
    mid := Round(frame.screenH * RowY) - Round(frame.screenH * AboveY)
    reach := frame.w * (0.03 + 0.0018 * since)      ; faster than the bar ever moves
    for colour in [IsWhite, IsBrown] {
        if !FindSpan(mid, colour, &l, &r)
            continue
        if (Abs(r - l - lastSize) > lastSize * 0.12 || Abs((l + r) / 2 - lastBar) > reach)
            continue
        bar := (l + r) / 2
        size := r - l
        return true
    }
    return false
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

; Presses or releases the button to bring the bar to the fish.
; "blind" means the fish can't be seen and "fish" is where it was last.
Steer(now, bar, size, fish, fishSpeed, barSpeed, blind := false) {
    wide := frame.w
    ; smart reeling follows the bar all the time, even while an end rule decides
    want := reelPlan.smart ? SmartHold(now, bar / wide, size / 2 / wide, fish / wide,
        fishSpeed / wide, barSpeed / wide, blind) : false
    reach := size / 2 * reelPlan.edge / 100
    if (fish < reach) {
        Hold(false)                  ; fish hugging the left end
        reel.acc := 0
    } else if (fish > wide - reach) {
        Hold(true)                   ; fish hugging the right end
        reel.acc := 0
    } else if (reelPlan.smart && !reel.fell) {
        Hold(want)
    } else {
        aim := (fish - bar) + fishSpeed * reelPlan.fishLead - barSpeed * reelPlan.lead
        if (Abs(aim) <= reelPlan.hover)
            Hold(!holding)           ; tap to stay put
        else
            Hold(aim > 0)
    }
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
    endWait := ReelEndNow()  ; how long the screen must be gone for the reel to be over
    mostGap := 0            ; the longest it went missing in the middle of this reel
    counted := false
    missing := false         ; the fish line is being missed at the moment
    lastFish := ""           ; where the fish was last seen
    fishWhen := 0            ; and when
    lastSize := 0            ; how wide the bar was
    blindBar := ""           ; for measuring the bar's speed while the line is missed
    blindWhen := 0
    steered := false         ; steering without the line at the moment
    started := Millis()
    reel.lastAt := 0         ; the estimate starts afresh after a pause
    reel.pStart := -1
    reel.mark := 0
    reel.speedJob := 0
    reel.etaAt := 0
    while Active() && Millis() - lastSeen < endWait && Millis() - barSeen < 5000 {
        if Look(&bar, &fish, &size, &inside) {
            now := Millis()
            if counted
                mostGap := Max(mostGap, now - lastSeen)
            counted := true
            lastSeen := now
            reel.lineAt := now
            missing := false
            if steered {
                ; back in sight: measure speeds afresh from here
                refBar := ""
                if (now - fishWhen > 200)
                    fishSpeed := 0
                steered := false
            }
            blindBar := ""
            lastFish := fish
            fishWhen := now
            NoteProgress(Progress(), now)
            live.at := A_TickCount
            live.fish := fish / frame.w
            live.bar := bar = "" ? -1 : bar / frame.w
            live.inside := inside
            if (bar != "")
                live.half := size / 2 / frame.w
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
                wide := frame.w
                Steer(now, bar, size, fish, fishSpeed, barSpeed)
                if (reel.samples.Length < 6000)
                    reel.samples.Push([now, bar / wide, size / 2 / wide, fish / wide, fishSpeed / wide, reel.progress])
                lastBar := bar
                lastSize := size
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
            if (bar = "")
                NoteBlind(now, "bar", -1)
            NoteReel(now, bar != "", inside, bar = "" ? 1.5 : Abs(fish - bar) / Max(1, size / 2))
            NoteInput(now)
            EtaTick(now)
        } else if FrameShowing() {
            now := Millis()
            if counted
                mostGap := Max(mostGap, now - lastSeen)
            counted := true
            lastSeen := now
            if !missing {
                missing := true
                reel.gaps += 1
                missedFrom := now
            }
            if (now - missedFrom >= 120)
                reel.gapAt := now          ; a missed picture or two doesn't matter, a longer gap does
            NoteProgress(Progress(), now)
            ; If the bar can still be made out, steer it to where the fish was last
            found := lastFish != "" && now - fishWhen < 1500
                && LookBar(lastBar, lastSize, now - lastTime, &bar, &size)
            if found {
                if (blindBar = "") {
                    blindBar := lastBar
                    blindWhen := lastTime
                }
                if (now - blindWhen >= 25) {
                    barSpeed := (bar - blindBar) / (now - blindWhen)
                    blindBar := bar
                    blindWhen := now
                }
                Steer(now, bar, size, lastFish, 0, barSpeed, true)
                lastBar := bar
                lastTime := now
                steered := true
            } else {
                Hold(!holding)       ; keep the bar about where it is until the line is back
            }
            NoteInput(now)
            NoteBlind(now, "line", found ? bar / frame.w : -1)
        }
        fought := reel.ms + Millis() - started
        GraphUpdate(reel.progress, fought)
        if (!reel.strong && cfg.StrongSeconds > 0 && fought >= cfg.StrongSeconds * 1000
            && Millis() - lastSeen < 100) {
            reel.strong := true          ; a long fight means a strong fish
            stats.strong += 1
            ShowReelState()
            Say("Strong fish on the line")
        }
        Sleep 1
    }
    Hold(false)
    NoteInput(Millis())
    PaceGap(mostGap)
}

; ============================================================
;  Box animations: light sweep, breathing and event pulses
; ============================================================
; They all stop while a fish is being reeled: AutoHotkey does one thing at a time, and the
; reel needs every moment. Cycle calls FxPause before a reel and FxResume after it.

; The on-screen boxes that are there to animate
FxBoxes() {
    list := []
    round18 := Round(18 * A_ScreenDPI / 96)
    if panel
        list.Push({key: "panel", win: panel, edge: ui.edge, theme: CurrentTheme(), corner: round18})
    if live.win
        list.Push({key: "live", win: live.win, edge: live.edge, theme: ColourFor("LiveTheme"), corner: round18})
    if earn.win
        list.Push({key: "earn", win: earn.win, edge: earn.edge, theme: ColourFor("EarnTheme"), corner: round18})
    if combo.win
        list.Push({key: "streak", win: combo.win, edge: combo.edge, theme: ColourFor("StreakTheme"), corner: round18})
    if rodBox.win
        list.Push({key: "rodbox", win: rodBox.win, edge: rodBox.edge, theme: ColourFor("RodBoxTheme"), corner: round18})
    if pill.win        ; the pill has no top edge, and is rounder than the others
        list.Push({key: "pill", win: pill.win, edge: 0, theme: CurrentTheme(),
            corner: Round(Sized(33) * A_ScreenDPI / 96)})
    return list
}

; A glow for something that has just happened: "good", "bad" or "warn"
FxFlash(kind) {
    if !cfg.FxPulse
        return
    ; a warning waits its turn rather than cutting short a catch or a loss
    if (kind = "warn" && fxState.kind != "" && A_TickCount - fxState.from < 900) {
        fxState.waiting := kind
        return
    }
    fxState.kind := kind
    fxState.from := A_TickCount
}

FxTick() {
    if fxState.reeling
        return
    wasCritical := A_IsCritical
    Critical
    if (warning != fxState.warned) {
        fxState.warned := warning
        if (warning != "")
            FxFlash("warn")
    }
    now := A_TickCount
    if (fxState.kind != "" && now - fxState.from >= 900) {
        fxState.kind := ""
        if (fxState.waiting != "") {
            fxState.kind := fxState.waiting
            fxState.from := now
            fxState.waiting := ""
        }
    }
    left := (cfg.FxPulse && fxState.kind != "") ? Max(0, 1 - (now - fxState.from) / 900) : 0
    for box in FxBoxes() {
        try FxBox(box, now, left)
    }
    Critical wasCritical
}

; One frame for one box. "left" is how much of a pulse is still to go, from 1 down to 0.
FxBox(box, now, left) {
    key := box.key
    theme := box.theme
    if (!DllCall("IsWindowVisible", "Ptr", box.win.Hwnd) || BeingDragged()) {
        FxWash(box, "", 0, false)
        return
    }
    kind := fxState.kind
    restore := false
    if (left > 0) {
        PaintFrame(box, FxMix(theme.bg, theme.%kind%, left), theme.bg)
        fxState.framed[key] := true
    } else if fxState.framed.Has(key) {
        fxState.framed.Delete(key)
        PaintFrame(box, theme.bg, theme.bg)
        restore := true
    }
    if box.edge {
        phase := Mod(now, 3600)
        sweeping := cfg.FxSweep && phase < 1300
        if (sweeping || left > 0) {
            PaintEdge(box.edge, left > 0 ? FxMix(theme.good, theme.%kind%, left) : theme.good,
                sweeping ? phase / 1300 : -1)
            fxState.edged[key] := true
        } else if (restore || fxState.edged.Has(key)) {
            if fxState.edged.Has(key)
                fxState.edged.Delete(key)
            box.edge.Redraw()
        }
    }
    if (left > 0)
        FxWash(box, theme.%kind%, Round(30 * left), true)
    else if cfg.FxBreathe
        ; lighter and back on a dark theme, darker and back on a light one
        FxWash(box, IsDarkColour(theme.bg) ? "FFFFFF" : "000000",
            Round(13 * (1 - Cos(6.28318 * Mod(now, 6000) / 6000)) / 2), true)
    else
        FxWash(box, "", 0, false)
}

; A very faint see-through layer lying exactly over a box. Only its strength changes, so
; nothing underneath has to be redrawn and nothing flickers.
FxWash(box, colour, strength, wanted) {
    key := box.key
    wash := fxState.washes.Has(key) ? fxState.washes[key] : 0
    ; the box was remade, which takes its layer with it
    if (wash && (wash.owner != box.win.Hwnd || !DllCall("IsWindow", "Ptr", wash.hwnd))) {
        try wash.win.Destroy()
        fxState.washes.Delete(key)
        wash := 0
    }
    if !wanted {
        if (wash && wash.shown) {
            wash.win.Hide()
            wash.shown := false
        }
        return
    }
    if fxState.noWash
        return
    WinGetPos(&x, &y, &wide, &tall, box.win)
    place := "NoActivate x" x " y" y " w" wide " h" tall
    if !wash {
        window := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x08000020 +Owner" box.win.Hwnd)
        window.BackColor := colour
        WinSetTransparent(0, window)
        window.Show(place)
        ; if Windows can't hide it from screen captures it could confuse the screen
        ; reading, so it isn't used at all
        if !DllCall("SetWindowDisplayAffinity", "Ptr", window.Hwnd, "UInt", 0x11) {
            window.Destroy()
            fxState.noWash := true
            return
        }
        wash := {win: window, hwnd: window.Hwnd, owner: box.win.Hwnd, colour: colour, strength: 0, place: "", shown: true}
        fxState.washes[key] := wash
    }
    if (place != wash.place || !wash.shown) {
        wash.win.Show(place)
        wash.place := place
        wash.shown := true
        if cfg.SoftWindows
            WinSetRegion("0-0 W" wide " H" tall " R" box.corner "-" box.corner, wash.win)
    }
    if (colour != wash.colour) {
        wash.colour := colour
        wash.win.BackColor := colour
    }
    if (strength != wash.strength) {
        wash.strength := strength
        WinSetTransparent(strength, wash.win)
    }
}

; A three pixel glow round the inside edge of a box, following its rounded corners
PaintFrame(box, colour, back) {
    rect := Buffer(16, 0)
    DllCall("GetClientRect", "Ptr", box.win.Hwnd, "Ptr", rect)
    wide := NumGet(rect, 8, "Int")
    tall := NumGet(rect, 12, "Int")
    target := DllCall("GetDCEx", "Ptr", box.win.Hwnd, "Ptr", 0, "UInt", 0x2, "Ptr")
    if !target
        return
    oldPen := DllCall("SelectObject", "Ptr", target, "Ptr", DllCall("GetStockObject", "Int", 19, "Ptr"), "Ptr")
    oldBrush := DllCall("SelectObject", "Ptr", target, "Ptr", DllCall("GetStockObject", "Int", 5, "Ptr"), "Ptr")
    corner := cfg.SoftWindows ? box.corner : 0
    for share in [1, 0.6, 0.3] {
        inset := A_Index - 1
        DllCall("SetDCPenColor", "Ptr", target, "UInt", FxBgr(FxMix(back, colour, share)))
        DllCall("RoundRect", "Ptr", target, "Int", inset, "Int", inset, "Int", wide - inset, "Int", tall - inset
            , "Int", Max(0, corner - 2 * inset), "Int", Max(0, corner - 2 * inset))
    }
    DllCall("SelectObject", "Ptr", target, "Ptr", oldPen, "Ptr")
    DllCall("SelectObject", "Ptr", target, "Ptr", oldBrush, "Ptr")
    DllCall("ReleaseDC", "Ptr", box.win.Hwnd, "Ptr", target)
}

; The coloured top edge, with a soft band of light part-way along it. "part" runs from 0 to 1
; as the band crosses, and is -1 for no band.
PaintEdge(control, colour, part) {
    rect := Buffer(16, 0)
    DllCall("GetClientRect", "Ptr", control.Hwnd, "Ptr", rect)
    wide := NumGet(rect, 8, "Int")
    tall := NumGet(rect, 12, "Int")
    target := DllCall("GetDC", "Ptr", control.Hwnd, "Ptr")
    done := 0
    if (part >= 0) {
        reach := Max(40, wide // 5)
        middle := part * (wide + 2 * reach) - reach
        ; side by side slices, so no pixel is painted twice and nothing flickers
        Loop 12 {
            from := Max(done, Min(wide, Round(middle - reach + (A_Index - 1) * reach / 6)))
            to := Max(from, Min(wide, Round(middle - reach + A_Index * reach / 6)))
            if (to = from)
                continue
            if (from > done)
                FxFill(target, done, 0, from, tall, colour)
            glow := 0.75 * Max(0, 1 - Abs((from + to) / 2 - middle) / reach)
            FxFill(target, from, 0, to, tall, FxMix(colour, "FFFFFF", glow))
            done := to
        }
    }
    if (done < wide)
        FxFill(target, done, 0, wide, tall, colour)
    DllCall("ReleaseDC", "Ptr", control.Hwnd, "Ptr", target)
}

FxFill(target, left, top, right, bottom, colour) {
    rect := Buffer(16, 0)
    NumPut("Int", left, rect, 0)
    NumPut("Int", top, rect, 4)
    NumPut("Int", right, rect, 8)
    NumPut("Int", bottom, rect, 12)
    brush := DllCall("GetStockObject", "Int", 18, "Ptr")      ; Windows' own brush, nothing to free
    DllCall("SetDCBrushColor", "Ptr", target, "UInt", FxBgr(colour))
    DllCall("FillRect", "Ptr", target, "Ptr", rect, "Ptr", brush)
}

; Part of the way from one colour to another: 0 is the first, 1 the second
FxMix(first, second, share) {
    one := Integer("0x" first)
    two := Integer("0x" second)
    share := Max(0, Min(1, share))
    result := ""
    for shift in [16, 8, 0] {
        a := (one >> shift) & 255
        b := (two >> shift) & 255
        result .= Format("{:02X}", Round(a + (b - a) * share))
    }
    return result
}

; Windows drawing wants blue, green, red
FxBgr(colour) {
    value := Integer("0x" colour)
    return ((value & 255) << 16) | (value & 0xFF00) | (value >> 16)
}

; Puts every box back to normal
FxRest() {
    for box in FxBoxes() {
        try {
            redraw := fxState.edged.Has(box.key)
            if fxState.framed.Has(box.key) {
                PaintFrame(box, box.theme.bg, box.theme.bg)
                redraw := true
            }
            if (redraw && box.edge)
                box.edge.Redraw()
            FxWash(box, "", 0, false)
        }
    }
    fxState.framed.Clear()
    fxState.edged.Clear()
    fxState.kind := ""
    fxState.waiting := ""
}

; A reel is starting
FxPause() {
    fxState.reeling := true
    SetTimer FxTick, 0
    FxRest()
}

; The reel is over
FxResume() {
    fxState.reeling := false
    SetTimer FxTick, 33
}

; Faint bubbles drifting up behind the reel track while nothing is being reeled
DrawBubbles(pen, wide, tall, unit, colour) {
    seconds := A_TickCount / 1000
    Loop 14 {
        size := (2 + Mod(A_Index * 7, 6) * 0.5) * unit
        rise := (6 + Mod(A_Index * 5, 9)) * unit
        y := tall + size - Mod(seconds * rise + A_Index * 13.7 * unit, tall + 2 * size)
        x := Mod(A_Index * 0.6180339, 1) * wide + 3 * unit * Sin(seconds * 2 + A_Index)
        FillOval(pen, Argb(colour, 45), x - size, y - size, 2 * size, 2 * size)
        FillOval(pen, Argb(colour, 130), x - size * 0.55, y - size * 0.6, size * 0.55, size * 0.55)
    }
}

; ============================================================
;  Menu animations: the gliding highlight and growing bars
; ============================================================
; Slides the coloured marker down (or up) a side list. "bars" are the thin strips beside
; the entries, top to bottom.
StartGlide(win, bars, from, to, side, accent) {
    spots := []
    for bar in bars {
        bar.GetPos(, &top, , &high)
        spots.Push({bar: bar, top: top, high: high})
    }
    ; already on the move in this window: carry on from where the marker has got to
    start := (glideState.win = win) ? glideState.at : spots[from].top
    if (glideState.win && glideState.win != win)
        StopGlide()
    glideState.win := win
    glideState.spots := spots
    glideState.to := to
    glideState.start := start
    glideState.at := start
    glideState.side := side
    glideState.accent := accent
    glideState.from := A_TickCount
    SetTimer GlideStep, 15
    GlideStep()
}

GlideStep() {
    if !glideState.win {
        SetTimer GlideStep, 0
        return
    }
    part := Min(1, (A_TickCount - glideState.from) / 160)
    try {
        goal := glideState.spots[glideState.to]
        if (part >= 1) {
            StopGlide()
            return
        }
        rest := 1 - part
        glideState.at := glideState.start + (goal.top - glideState.start) * (1 - rest * rest * rest)
        for spot in glideState.spots
            PaintMarker(spot, glideState.at, goal.high, glideState.side, glideState.accent)
    } catch {
        StopGlide()          ; the window went
    }
}

; Paints one strip: the part of it the marker is over, and the rest plain
PaintMarker(spot, at, high, side, accent) {
    rect := Buffer(16, 0)
    DllCall("GetClientRect", "Ptr", spot.bar.Hwnd, "Ptr", rect)
    wide := NumGet(rect, 8, "Int")
    tall := NumGet(rect, 12, "Int")
    first := Max(0, Min(tall, Round((at - spot.top) * tall / spot.high)))
    last := Max(first, Min(tall, Round((at + high - spot.top) * tall / spot.high)))
    target := DllCall("GetDC", "Ptr", spot.bar.Hwnd, "Ptr")
    if (first > 0)
        FxFill(target, 0, 0, wide, first, side)
    if (last > first)
        FxFill(target, 0, first, wide, last, accent)
    if (tall > last)
        FxFill(target, 0, last, wide, tall, side)
    DllCall("ReleaseDC", "Ptr", spot.bar.Hwnd, "Ptr", target)
}

; Puts the marker on the entry it was heading for, as an ordinary coloured strip
StopGlide() {
    SetTimer GlideStep, 0
    if glideState.win {
        for spot in glideState.spots {
            try {
                spot.bar.Opt("Background" (A_Index = glideState.to ? glideState.accent : glideState.side))
                spot.bar.Redraw()
            }
        }
    }
    glideState.win := 0
    glideState.spots := []
}

; The bars on the stats page being shown start empty and fill up
StartGrow(view) {
    FinishGrow()
    if !cfg.GrowBars
        return
    bars := []
    for part in view.parts[view.page] {
        if view.targets.Has(part.Hwnd) {
            part.Value := 0
            bars.Push({bar: part, to: view.targets[part.Hwnd]})
        }
    }
    if !bars.Length
        return
    growState.bars := bars
    growState.from := A_TickCount
    SetTimer GrowStep, 15
}

GrowStep() {
    part := Min(1, (A_TickCount - growState.from) / 450)
    rest := 1 - part
    share := 1 - rest * rest * rest
    for item in growState.bars {
        try item.bar.Value := Round(item.to * share)
    }
    if (part >= 1)
        StopGrow()
}

; Jumps any bars still growing straight to their full height
FinishGrow() {
    for item in growState.bars {
        try item.bar.Value := item.to
    }
    StopGrow()
}

StopGrow() {
    SetTimer GrowStep, 0
    growState.bars := []
}


; ============================================================
;  Auto-pause: stands back while you use the mouse (or a key) and carries on
;  by itself once you have been still for a while.
;  The macro's own clicks and keys are left out of the "idle" times, because the
;  mouse and keyboard hooks are switched on, so only you are counted.
; ============================================================
AutoHooks() {
    static done := false
    if done
        return
    done := true
    try InstallMouseHook()
    try InstallKeybdHook()
    mouseWatch.settle := A_TickCount + 2000      ; the idle times need a moment to start
}

AutoCursor(&x, &y) {
    point := Buffer(8, 0)
    DllCall("GetCursorPos", "Ptr", point)
    x := NumGet(point, 0, "Int")
    y := NumGet(point, 4, "Int")
}

; True while the key last pressed is one of the macro's own, so using them never counts
AutoOwnKey() {
    last := StrLower(A_PriorKey)
    if (last = "")
        return false
    if (last = "/" || last = "slash")
        return true                      ; opening the chat box has its own pause
    for name in ["KeyStart", "KeyPause", "KeyHelp", "KeySettings", "KeyQuit", "KeyMini"] {
        if (StrLower(RegExReplace(cfg.%name%, "^[\^!+#<>*~$]+")) = last)
            return true
    }
    return false
}

; "mouse", "keys" or "": whether you have just used the mouse or a key
AutoSense() {
    mw := mouseWatch
    AutoCursor(&x, &y)
    seen := ""
    if (A_TimeIdleMouse < 250) {
        moved := Sqrt((x - mw.refX) ** 2 + (y - mw.refY) ** 2)
        ; a click or the wheel leaves the pointer where it was; a nudge smaller than the setting is ignored
        if (moved < 1 || moved >= Max(1, cfg.AutoMove))
            seen := "mouse"
    } else {
        mw.refX := x
        mw.refY := y
    }
    if (seen = "" && cfg.AutoKeys && A_TimeIdleKeyboard < 250 && !AutoOwnKey())
        seen := "keys"
    return seen
}

AutoWindowsOpen() => (settingsWin || helpWin || summaryWin || checkWin || testWin || rareWin) ? true : false

AutoReset() {
    mw := mouseWatch
    mw.on := false
    mw.retry := 0
    mw.settle := A_TickCount + 2500
}

AutoWatch() {
    mw := mouseWatch
    if !running {
        mw.on := false
        return
    }
    if !cfg.AutoPause {
        if mw.on {
            mw.on := false           ; switched off while waiting: it stays an ordinary pause
            RefreshStateText()
        }
        return
    }
    AutoHooks()
    now := A_TickCount
    seen := AutoSense()
    if (now < mw.settle)
        return                       ; just started, or just carried on
    if !mw.on {
        ; pauses made by hand (or for chat, settings and so on) are left alone
        if (seen = "" || paused || chatting || !WinActive(Game))
            return
        AutoPauseNow(seen)
        return
    }
    if (!paused || chatting || AutoWindowsOpen()) {
        mw.on := false               ; something else has taken over
        RefreshStateText()
        return
    }
    if (seen != "")
        mw.last := now
    if (cfg.AutoGiveUp > 0 && now - mw.at >= cfg.AutoGiveUp * 60000) {
        mw.on := false
        EndSession("Auto-pause timed out")
        return
    }
    left := Max(1, cfg.AutoWait) * 1000 - (now - mw.last)
    if (left > 0) {
        AutoStatus(left)
        return
    }
    AutoResumeNow()
}

; kind is "mouse", "keys" or "away" (Roblox stopped being the window in front)
AutoPauseNow(kind) {
    mw := mouseWatch
    if (!running || paused)
        return
    SetPaused(true)
    if !paused
        return
    LogEvent("Auto-pause", "Paused: " AutoReason(kind), true)
    now := A_TickCount
    mw.kind := kind
    mw.at := now
    mw.last := now
    mw.retry := 0
    mw.on := cfg.AutoResume ? true : false
    if cfg.AutoSound
        PlayTune("warn")
    if mw.on
        AutoStatus(Max(1, cfg.AutoWait) * 1000)
    else
        SetState("Paused - " AutoReason(kind) ". Press " PrettyKey(cfg.KeyPause) " to carry on", "warn")
}

AutoReason(kind) => kind = "keys" ? "you pressed a key" : kind = "away" ? "you left Roblox" : "you used the mouse"

; left: milliseconds still to wait, or -1 / -2 when it is Roblox that is holding things up
AutoStatus(left) {
    if (left = -1)
        text := "Paused - go back to Roblox to carry on"
    else if (left = -2)
        text := "Paused - couldn't bring Roblox forward, trying again"
    else
        text := "Paused - " AutoReason(mouseWatch.kind) ". Carrying on in " Ceil(left / 1000) "s"
    if (text != stateText)
        SetState(text, "warn")
}

AutoResumeNow() {
    mw := mouseWatch
    if (A_TickCount < mw.retry)
        return
    if !WinActive(Game) {
        if !cfg.AutoFront {
            AutoStatus(-1)
            return
        }
        try WinActivate(Game)
        try WinWaitActive(Game, "", 1.5)
        if !WinActive(Game) {
            mw.retry := A_TickCount + 3000
            AutoStatus(-2)
            return
        }
    }
    mw.on := false
    mw.settle := A_TickCount + 1500
    if cfg.AutoSound
        PlayTune("start")
    LogEvent("Auto-pause", "Carrying on by itself", true)
    SetPaused(false)
}

; ---------- The ten second check on the Auto-pause page ----------
CloseAutoTry() {
    global autoTest, autoTestId
    autoTestId := 0
    if autoTest {
        win := autoTest
        autoTest := 0
        try win.Destroy()
    }
}

AutoTry() {
    global autoTest, autoTestId
    if autoTest {
        try autoTest.Show()
        return
    }
    AutoHooks()
    win := Gui("+AlwaysOnTop", "Auto-pause check")
    win.SetFont("s10", "Segoe UI")
    head := win.AddText("x16 y14 w400 h24", "")
    body := win.AddText("x16 y+8 w400 h110", "")
    win.AddButton("x16 y+10 w90 h28 Default", "Close").OnEvent("Click", (*) => CloseAutoTry())
    win.OnEvent("Close", (*) => CloseAutoTry())
    win.OnEvent("Escape", (*) => CloseAutoTry())
    autoTest := win
    autoTestId := A_TickCount
    mine := autoTestId
    win.Show("w432")
    ; Pressing the button that opened this window is itself a click, and the quiet timers start
    ; from nothing when the hooks are first switched on. So the still part only starts once the
    ; mouse and keyboard have really been left alone for a moment.
    try head.Text := "Let go of the mouse and keyboard..."
    settled := false
    waitBegin := A_TickCount
    while (autoTestId = mine) {
        if (A_TimeIdleMouse >= 700 && A_TimeIdleKeyboard >= 700) {
            settled := true
            break
        }
        if (A_TickCount - waitBegin >= 6000)
            break
        Sleep 50
    }
    if (autoTestId != mine)
        return
    if !settled {
        try head.Text := "The check couldn't start"
        try body.Text := "The mouse or keyboard kept being used.`nPress the button again and then leave them alone."
        return
    }
    AutoSense()            ; notes where the pointer is resting
    begin := A_TickCount
    falseAlarms := 0
    mouseSeen := false
    keysSeen := false
    ownOk := ""            ; whether Windows leaves the macro's own mouse moves out
    while (autoTestId = mine) {
        elapsed := A_TickCount - begin
        if (elapsed >= 11000)
            break
        seen := AutoSense()
        if (elapsed < 4000) {
            if (seen != "")
                falseAlarms += 1
            if (ownOk = "" && elapsed >= 1200) {
                ownOk := "unknown"
                if (A_TimeIdleMouse > 900) {
                    MouseMove(1, 0, 0, "R")
                    MouseMove(-1, 0, 0, "R")
                    Sleep 40
                    ownOk := A_TimeIdleMouse > 300 ? "yes" : "no"
                }
            }
            try head.Text := "Keep your hands off the mouse and keyboard (" Ceil((4000 - elapsed) / 1000) "s)"
        } else {
            if (seen = "mouse")
                mouseSeen := true
            else if (seen = "keys")
                keysSeen := true
            try head.Text := "Now move the mouse, click, and press a key (" Ceil((11000 - elapsed) / 1000) "s)"
        }
        Sleep 100
    }
    if (autoTestId != mine)
        return
    lines := "While you were still: " (falseAlarms ? falseAlarms " false alarms" : "nothing counted - good") "`n"
    lines .= "The macro's own mouse moves left out: " (ownOk = "yes" ? "yes - good" : ownOk = "no" ? "NO" : "couldn't check (you touched something)") "`n"
    lines .= "Your mouse noticed: " (mouseSeen ? "yes" : "no") "`n"
    lines .= "Your keys noticed: " (!cfg.AutoKeys ? "switched off" : keysSeen ? "yes" : "no (keys the macro uses don't count)")
    if (falseAlarms || ownOk = "no")
        outcome := "Auto-pause may stop by itself on this PC, so leave it off."
    else if (!mouseSeen)
        outcome := "Your mouse wasn't noticed. Try the check again."
    else
        outcome := "All good."
    try head.Text := outcome
    try body.Text := lines
}

; ============================================================
;  Perfect catches for each rod profile. The overall counts are kept as well.
; ============================================================
; All-time catches with the rod profile in use. Read from the file when the profile changes,
; and counted up as catches are made, so the status panel never has to read the file.
RodTally() {
    if (rodCounts.name = "" || rodCounts.name != cfg.ActiveProfile) {
        section := "Perfect." cfg.ActiveProfile
        rodCounts.name := cfg.ActiveProfile
        rodCounts.caught := ReadCount(section, "Caught")
        rodCounts.perfect := ReadCount(section, "Perfect")
        rodCounts.streak := ReadCount(section, "StreakNow")      ; perfect catches in a row with this rod
        rodCounts.best := ReadCount(section, "StreakBest")
    }
    return rodCounts
}

RodShortName() {
    name := cfg.ActiveProfile
    return StrLen(name) > 14 ? SubStr(name, 1, 12) ".." : name
}

; Every rod profile with catches counted, most perfect catches first
PerfectByRod() {
    rows := []
    try {
        for section in StrSplit(IniRead(totalsPath), "`n", "`r") {
            if (SubStr(section, 1, 8) != "Perfect.")
                continue
            caught := ReadCount(section, "Caught")
            if (caught > 0)
                rows.Push({name: SubStr(section, 9), caught: caught, perfect: ReadCount(section, "Perfect")})
        }
    }
    index := 2
    while (index <= rows.Length) {
        row := rows[index]
        back := index - 1
        while (back >= 1 && rows[back].perfect < row.perfect) {
            rows[back + 1] := rows[back]
            back -= 1
        }
        rows[back + 1] := row
        index += 1
    }
    return rows
}

; Shown on the Perfect catches page once more than one rod profile has catches
PerfectByRodText() {
    rows := PerfectByRod()
    if (rows.Length < 2)
        return ""
    text := "By rod profile (all time)"
    caught := 0
    good := 0
    for row in rows {
        text .= "`n" row.name ":  " Commas(row.perfect) " of " Commas(row.caught) " (" PercentOf(row.perfect, row.caught) "%)"
        caught += row.caught
        good += row.perfect
    }
    return text "`nAll of them:  " Commas(good) " of " Commas(caught) " (" PercentOf(good, caught) "%)"
}

; ============================================================
;  Perfect catches with the rod profile in use: a box like the streak counter.
;  The number is every perfect catch with this rod (all time), the bar is its perfect rate.
; ============================================================
RodBoxSizeNow() => Max(60, Min(250, preview.Has("RodBoxSize") ? preview["RodBoxSize"] : cfg.RodBoxSize))

RodBoxOn() => cfg.RodBox || preview.Has("RodBoxTheme") || preview.Has("RodBoxSize")

RodBoxWanted() => RodBoxOn() && (!cfg.MiniMode || preview.Has("RodBoxTheme") || preview.Has("RodBoxSize")) && !testWin
    && (!cfg.HideAway || WinActive(Game) || WinActive("ahk_pid " myPid)) ? true : false

BuildRodBox() {
    wasCritical := A_IsCritical
    Critical
    if rodBox.win {
        rodBox.win.Destroy()
        rodBox.win := 0
    }
    if RodBoxOn() {
        theme := ColourFor("RodBoxTheme")
        scale := RodBoxSizeNow() / 100
        window := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x08000000")
        window.BackColor := theme.bg
        wide := Round(156 * scale)
        window.SetFont("s" Round(8 * scale) " bold c" theme.muted, "Segoe UI")
        rodBox.title := window.AddText("x0 y" Round(8 * scale) " w" wide " h" Round(15 * scale) " Center +0x4000", "PERFECT")
        window.SetFont("s" Round(30 * scale) " bold c" theme.text, "Segoe UI")
        rodBox.number := window.AddText("x0 y" Round(23 * scale) " w" wide " h" Round(54 * scale) " Center", "0")
        rodBox.gauge := window.AddProgress("x" Round(16 * scale) " y" Round(80 * scale) " w" (wide - Round(32 * scale))
            . " h" Round(6 * scale) " Range0-100 c" theme.good " Background" theme.field, 0)
        window.SetFont("s" Round(8 * scale) " norm c" theme.muted, "Segoe UI")
        rodBox.foot := window.AddText("x0 y" Round(90 * scale) " w" wide " h" Round(16 * scale) " Center", "")
        rodBox.edge := window.AddText("x0 y0 w" wide " h" Round(3 * scale) " Background" theme.good, "")
        rodBox.win := window
        rodBox.width := wide
        rodBox.height := Round(112 * scale)
        rodBox.shown := ""
        ShowRodBox()
        SetClickThrough()
        UpdateRodBox()
    } else {
        Vanish("rodbox")
    }
    Critical wasCritical
}

ShowRodBox() {
    if !rodBox.win
        return
    if !RodBoxWanted() {
        rodBox.win.Hide()
        Vanish("rodbox")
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
    ; usual spot: against the right side, just left of the streak counter's usual place
    streakWide := combo.win ? combo.width : Round(156 * StreakSizeNow() / 100)
    x := left + wide - Round((streakWide + rodBox.width + 8) * A_ScreenDPI / 96) - 10
    y := top + Max(50, Min(Round(tall * 170 / 1079)
        , Round(tall * 360 / 1079) - Round(rodBox.height * A_ScreenDPI / 96) - 8))
    if (IsNumber(cfg.RodBoxX) && IsNumber(cfg.RodBoxY)) {
        minX := SysGet(76)
        minY := SysGet(77)
        if (cfg.RodBoxX > minX - 200 && cfg.RodBoxX < minX + SysGet(78) - 30
            && cfg.RodBoxY > minY - 20 && cfg.RodBoxY < minY + SysGet(79) - 30) {
            x := cfg.RodBoxX
            y := cfg.RodBoxY
        }
    }
    KeepOnScreen(&x, &y, rodBox.width, rodBox.height)
    Appear("rodbox", rodBox.win, "NoActivate x" x " y" y " w" rodBox.width " h" rodBox.height)
}

UpdateRodBox() {
    if (!rodBox.win || BeingDragged())
        return
    wasCritical := A_IsCritical
    Critical
    if (RodBoxWanted() != (DllCall("IsWindowVisible", "Ptr", rodBox.win.Hwnd) ? true : false))
        ShowRodBox()
    theme := ColourFor("RodBoxTheme")
    tally := RodTally()
    streakMode := cfg.RodBoxStreak ? true : false
    count := streakMode ? tally.streak : tally.perfect
    ; the total flashes for each perfect catch; the streak flashes from NoteRodStreak, like the streak counter
    if (!streakMode && count > rodBox.last && rodBox.last >= 0 && tally.name = rodBox.rod)
        rodBox.flashUntil := A_TickCount + 250
    rodBox.last := tally.perfect
    rodBox.rod := tally.name
    flashing := A_TickCount < rodBox.flashUntil
    bright := flashing && Mod((rodBox.flashUntil - A_TickCount) // 250, 2) = 0
    colour := bright ? (IsDarkColour(theme.bg) ? "FFFFFF" : "000000") : streakMode ? StreakColour(count, theme) : theme.text
    state := (streakMode ? "S" : "T") "|" tally.name "|" count "|" tally.best "|" tally.caught "|" colour
    if (state != rodBox.shown) {
        rodBox.shown := state
        digits := Commas(count)
        points := StrLen(digits) <= 6 ? 30 : 180 // StrLen(digits)      ; a long number gets smaller so it still fits
        rodBox.number.SetFont("s" Round(points * RodBoxSizeNow() / 100) " bold c" colour, "Segoe UI")
        rodBox.number.Value := digits
        if streakMode {
            marks := Milestones(count)
            rodBox.title.Value := "STREAK: " StrUpper(RodShortName())
            rodBox.gauge.Opt("c" StreakColour(count, theme))
            rodBox.gauge.Value := marks[2] = marks[1] ? 100 : Round(100 * (count - marks[1]) / (marks[2] - marks[1]))
            rodBox.foot.Value := "Best " tally.best (marks[2] = marks[1] ? "   Top colour" : "   Next " marks[2])
        } else {
            pct := PercentOf(count, tally.caught)
            rodBox.title.Value := "PERFECT: " StrUpper(RodShortName())
            rodBox.gauge.Opt("c" theme.good)
            rodBox.gauge.Value := Min(100, pct)
            rodBox.foot.Value := tally.caught ? pct "% of " Commas(tally.caught) " caught" : "No catches yet"
        }
    }
    Critical wasCritical
}

; Called once for every finished reel, like NoteStreak: perfect catches in a row with the rod profile in use.
; Each rod keeps its own streak and best, so switching rods carries on where that rod left off.
NoteRodStreak(perfect) {
    tally := RodTally()
    section := "Perfect." cfg.ActiveProfile
    previous := tally.streak
    tally.streak := perfect ? tally.streak + 1 : 0
    if (tally.streak != previous)
        try IniWrite tally.streak, totalsPath, section, "StreakNow"
    if (tally.streak > tally.best) {
        tally.best := tally.streak
        try IniWrite tally.best, totalsPath, section, "StreakBest"
    }
    if (perfect && cfg.RodBoxStreak)
        rodBox.flashUntil := A_TickCount + ((IsMilestone(tally.streak) || StreakTier(tally.streak) != StreakTier(tally.streak - 1)) ? 1500 : 250)
    UpdateRodBox()
}

; The size slider shows its effect straight away; Save keeps it
TryRodBoxSize(row) {
    if !settingsWin
        return
    preview["RodBoxSize"] := row.Value
    BuildRodBox()
}

PutRodBoxBack() {
    cfg.RodBoxX := ""
    cfg.RodBoxY := ""
    try IniDelete iniPath, "Settings", "RodBoxX"
    try IniDelete iniPath, "Settings", "RodBoxY"
    ShowRodBox()
}

; ============================================================
;  Activity log: the latest things the macro did, kept in memory
; ============================================================
; Two short lists, so a warning isn't pushed out by hundreds of catches:
; routine lines (catches and lost fish) and notable ones (sessions, pauses, warnings, no bites).
LogEvent(kind, text, notable := false) {
    if !cfg.ActLog
        return
    actLog.n += 1
    list := notable ? actLog.notable : actLog.routine
    list.Push({n: actLog.n, at: A_Now, kind: kind, text: text})
    if (list.Length > 100)
        list.RemoveAt(1)
}

; What happened to the fish that has just been counted
LogCatch(caught, perfect) {
    if !cfg.ActLog
        return
    note := "reel " Format("{:.1f}", reel.ms / 1000) "s"
    if actLog.bite
        note .= ", bite after " Format("{:.1f}", actLog.bite / 1000) "s"
    actLog.bite := 0
    if !caught
        LogEvent("Lost", "Fish lost (" note ")")
    else if perfect
        LogEvent("Perfect", "Perfect catch (" note ", streak " stats.streak ")")
    else
        LogEvent("Caught", "Caught, not perfect: " WhyShort(stats.lastWhy) " (" note ")")
}

; Notes each new warning once. Nothing is done while reeling.
ActWatch() {
    if fxState.reeling
        return
    if (warning = actLog.last)
        return
    actLog.last := warning
    if (warning != "")
        LogEvent("Warning", warning, true)
}

; The lines to show, oldest first
ActEntries(onlyNotable) {
    out := []
    a := actLog.notable
    b := actLog.routine
    i := 1
    j := 1
    while (i <= a.Length || (!onlyNotable && j <= b.Length)) {
        if (i > a.Length)
            takeA := false
        else if (onlyNotable || j > b.Length)
            takeA := true
        else
            takeA := a[i].n < b[j].n
        if takeA {
            out.Push(a[i])
            i += 1
        } else {
            out.Push(b[j])
            j += 1
        }
    }
    return out
}

ActText(onlyNotable) {
    text := ""
    for entry in ActEntries(onlyNotable)
        text .= FormatTime(entry.at, "dd/MM HH:mm:ss") "  " entry.kind ": " entry.text "`n"
    return text
}

ShowActivity(fromMenu := false) {
    global actWin, actTable, actOnly
    if fromMenu
        SetPaused(true)
    CloseActivity()
    theme := PopupColours()
    actWin := ThemedWindow("Activity log")
    actWin.SetFont("s12 bold c" theme.good)
    actWin.AddText("xm w640", "Activity log")
    actWin.SetFont("s10 norm c" theme.text)
    actWin.AddText("xm y+4 w640 c" theme.muted, cfg.ActLog
        ? "The last things the macro did: catches, lost fish, casts with no bite, warnings and pauses. "
        . "It is kept in memory, so it starts empty each time the macro starts."
        : "Recording is off. Turn it on under Settings, Data.")
    actTable := actWin.AddListView("xm y+8 w640 r16 -Multi Background" theme.field " c" theme.text,
        ["Time", "Event", "What happened"])
    actTable.ModifyCol(1, 70)
    actTable.ModifyCol(2, 80)
    actTable.ModifyCol(3, 470)
    actOnly := AddTick(actWin, "xm y+10", 0, "Only warnings, pauses and other changes (hide the catches)", 0, 520)
    actWin.AddButton("xm y+10 w110", "Copy").OnEvent("Click", ActCopy)
    actWin.AddButton("x+8 yp w110", "Save to file").OnEvent("Click", ActSave)
    actWin.AddButton("x+8 yp w110", "Clear").OnEvent("Click", ActClear)
    actWin.AddButton("x+8 yp w110 Default", "Close").OnEvent("Click", (*) => CloseActivity())
    actWin.OnEvent("Close", (*) => CloseActivity())
    actWin.OnEvent("Escape", (*) => CloseActivity())
    actLog.shown := -1
    ActFill()
    SetTimer ActRefresh, 1000
    PopIn(actWin, fromMenu ? "" : "NoActivate")
}

CloseActivity() {
    global actWin, actTable, actOnly
    SetTimer ActRefresh, 0
    if actWin {
        ForgetClicks(actWin.Hwnd)
        actWin.Destroy()
        actWin := 0
    }
    actTable := 0
    actOnly := 0
}

; Fills the list again, newest on top
ActFill() {
    if (!actWin || !actTable)
        return
    only := actOnly.box.Value ? 1 : 0
    actLog.shown := actLog.n
    actLog.view := only
    list := ActEntries(only)
    actTable.Delete()
    index := list.Length
    while (index >= 1) {
        entry := list[index]
        actTable.Add(, FormatTime(entry.at, "HH:mm:ss"), entry.kind, entry.text)
        index -= 1
    }
}

; Once a second while the window is open: new lines, or the tick box changed
ActRefresh() {
    if (!actWin || !actOnly) {
        SetTimer ActRefresh, 0
        return
    }
    if fxState.reeling
        return
    if (actLog.shown != actLog.n || actLog.view != (actOnly.box.Value ? 1 : 0))
        ActFill()
}

ActCopy(button, *) {
    CopyText(ActText(actOnly.box.Value ? 1 : 0))
    button.Text := "Copied"
}

CopyText(text) {
    A_Clipboard := StrReplace(text, "`n", "`r`n")
}

; Always the whole log, so it can be sent as it is
ActSave(button, *) {
    path := A_ScriptDir "\fisch_activity_log.txt"
    try {
        try FileDelete path
        FileAppend "Fisch macro " version "`r`n`r`n" StrReplace(ActText(0), "`n", "`r`n"), path, "UTF-8"
        button.Text := "Saved"
        actWin.Opt("+OwnDialogs")
        MsgBox "Saved to:`n" path, "Activity log", "Iconi"
    } catch {
        button.Text := "Couldn't save"
    }
}

ActClear(*) {
    actLog.notable := []
    actLog.routine := []
    actLog.shown := -1
    ActFill()
}

; ============================================================
;  Backups: a copy of your files before each new version
; ============================================================
; "4.16 (9 December 2026)" -> "4.16"
VersionNumber(text) {
    if RegExMatch(text, "^\s*(\d+(\.\d+)*)", &found)
        return found[1]
    return ""
}

; -1, 0 or 1: is the first version older than, the same as or newer than the second
CompareVersions(first, second) {
    one := StrSplit(first, ".")
    two := StrSplit(second, ".")
    Loop Max(one.Length, two.Length) {
        a := A_Index <= one.Length ? Integer(one[A_Index]) : 0
        b := A_Index <= two.Length ? Integer(two[A_Index]) : 0
        if (a != b)
            return a < b ? -1 : 1
    }
    return 0
}

BackupFiles() => [iniPath, totalsPath, learnPath, historyPath]

; How many backups of each kind are kept. Read from the file, so it works before the settings are loaded.
BackupKeepNow() {
    raw := IniRead(iniPath, "Settings", "BackupKeep", "")
    return IsInteger(raw) ? Min(99, Max(1, Integer(raw))) : 5
}

; The folders in fisch_backups, oldest first (their names start with the date)
BackupNames() {
    names := ""
    Loop Files backupFolder "\*", "D"
        names .= A_LoopFileName "`n"
    names := RTrim(names, "`n")
    return names = "" ? [] : StrSplit(Sort(names), "`n")
}

; Everything past the newest few of each kind. Only folders named like the macro's own
; backups are ever listed, so nothing else can be deleted.
BackupsToDelete(names, keep) {
    keep := Max(1, keep)
    gone := []
    for kind in ["update", "manual"] {
        text := ""
        for name in names {
            if RegExMatch(name, "^" kind "_\d{8}-\d{6}(_[A-Za-z0-9._\-]*)?$")
                text .= name "`n"
        }
        text := RTrim(text, "`n")
        mine := text = "" ? [] : StrSplit(Sort(text), "`n")      ; oldest first, as the names start with the date
        Loop Max(0, mine.Length - keep)
            gone.Push(mine[A_Index])
    }
    return gone
}

PruneBackups() {
    for name in BackupsToDelete(BackupNames(), BackupKeepNow())
        try DirDelete backupFolder "\" name, true
}

; Copies the settings, totals, learning and history into a new folder. Returns its name,
; or "" if nothing could be copied.
MakeBackup(kind, tag := "") {
    name := kind "_" FormatTime(A_Now, "yyyyMMdd-HHmmss") (tag != "" ? "_" tag : "")
    folder := backupFolder "\" name
    made := 0
    try {
        DirCreate folder
        for file in BackupFiles() {
            if !FileExist(file)
                continue
            try {
                FileCopy file, folder "\" FileNameOf(file), true
                made += 1
            }
        }
    }
    if !made {
        try DirDelete folder, true
        return ""
    }
    PruneBackups()
    return name
}

; Run once at the start, before anything is changed. A new version gets one backup;
; starting the same version again does nothing.
BackupOnUpdate(fresh) {
    global whatsNewFrom, whatsNewOn, backupMade
    now := VersionNumber(version)
    was := IniRead(iniPath, "Settings", "LastVersion", "")
    if (now = "" || was = now)
        return
    if !fresh {
        backupMade := MakeBackup("update", "to-" now)
        if (was = "" || CompareVersions(now, was) > 0) {
            whatsNewOn := true
            whatsNewFrom := was
        }
    }
    IniWrite now, iniPath, "Settings", "LastVersion"
}

BackupNow() {
    win := settingsWin
    name := MakeBackup("manual")
    if (settingsWin != win)
        return
    win.Opt("+OwnDialogs")
    if (name = "") {
        MsgBox "Couldn't make a backup. Is the folder write-protected, or the disk full?", "Back up", "Icon!"
        return
    }
    LogEvent("Backup", "Backup made: " name, true)
    MsgBox "Backup made in:`n" backupFolder "\" name "`n`nOnly the newest " BackupKeepNow()
        . " backups of each kind are kept.", "Back up", "Iconi"
}

OpenBackups() {
    try DirCreate backupFolder
    OpenPath(backupFolder)
}

; Why a file can't be imported, or "" if it looks fine
ImportProblem(path) {
    if !FileExist(path)
        return "That file isn't there."
    if (StrLower(path) = StrLower(iniPath))
        return "That is the settings file the macro is already using."
    if (FileGetSize(path) > 1000000)
        return "That file is too big to be a settings file."
    found := 0
    for pair in rodDefaults {
        if (IniRead(path, "Settings", pair[1], "") != "")
            found += 1
    }
    for pair in otherDefaults {
        if (IniRead(path, "Settings", pair[1], "") != "")
            found += 1
    }
    if (found < 10)
        return "That doesn't look like a settings file from this macro."
    return ""
}

; Saves a copy of the settings (every rod profile too) to share or keep. The Discord link is left out.
ExportSettings() {
    win := settingsWin
    win.Opt("+OwnDialogs")
    path := FileSelect("S16", A_ScriptDir "\fisch_settings_export.ini", "Export settings", "Settings (*.ini)")
    if (settingsWin != win || path = "")
        return
    if !RegExMatch(path, "i)\.ini$")
        path .= ".ini"
    win.Opt("+OwnDialogs")
    try {
        FileCopy iniPath, path, true
        IniDelete path, "Settings", "DiscordUrl"
        IniDelete path, "Settings", "LastVersion"
    } catch {
        MsgBox "Couldn't save the file there.", "Export settings", "Icon!"
        return
    }
    MsgBox("Settings saved to:`n" path "`n`nThis is what was last saved, so press Save first if you changed anything. "
        . "Your Discord link isn't in it. What the macro has learned about reeling isn't in it either.",
        "Export settings", "Iconi")
}

; Replaces the settings with a file from Export (or from a backup folder), then restarts
ImportSettings() {
    win := settingsWin
    win.Opt("+OwnDialogs")
    path := FileSelect(1, A_ScriptDir, "Import settings", "Settings (*.ini)")
    if (settingsWin != win || path = "")
        return
    problem := ImportProblem(path)
    win.Opt("+OwnDialogs")
    if (problem != "") {
        MsgBox problem, "Import settings", "Icon!"
        return
    }
    answer := MsgBox("Replace your settings with the ones in this file?`n`n" path "`n`nYour current settings are "
        . "backed up first, then the macro restarts. Your Discord link and totals are kept.",
        "Import settings", "YesNo Icon? Default2")
    if (answer != "Yes" || settingsWin != win)
        return
    link := IniRead(iniPath, "Settings", "DiscordUrl", "")
    name := MakeBackup("manual", "before-import")
    win.Opt("+OwnDialogs")
    if (name = "") {
        MsgBox "Couldn't back up your current settings first, so nothing was changed.", "Import settings", "Icon!"
        return
    }
    try {
        FileCopy path, iniPath, true
    } catch {
        MsgBox "Couldn't replace the settings file. Your settings were not changed.", "Import settings", "Icon!"
        return
    }
    IniWrite VersionNumber(version), iniPath, "Settings", "LastVersion"
    if (link != "" && IniRead(iniPath, "Settings", "DiscordUrl", "") = "")
        IniWrite link, iniPath, "Settings", "DiscordUrl"
    MsgBox("Settings imported. The macro restarts now.`n`nYour old settings are in the backup " name ".",
        "Import settings", "Iconi")
    EndSession("Settings imported")
    Reload()
}

; ============================================================
;  What's new
; ============================================================
; Newest first: version, title, lines
Changelog() => [
    ["4.16", "Activity log, backups and What's new", [
        "Activity log: the last things the macro did (catches, lost fish, casts with no bite, warnings and pauses). Open it from the tray menu or Settings, Data.",
        "Backups: your settings, totals, learning and history are copied before the first run of a new version. Only the newest few are kept (Settings, Data).",
        "Export and import settings, to share or move your setup. Your Discord link is never exported.",
        "This window."]],
    ["4.15", "Rod counter streak mode", [
        "The rod counter can show the perfect streak with the rod profile you are using, with its own best.",
        "The rod counter settings are now on the Display page."]],
    ["4.14", "Rod counter box and new streak colours", [
        "A movable box counting perfect catches with the rod profile you are using.",
        "Streak colours now change at 150, 300, 750, 1500 and 5000, and Next shows when the next colour starts."]],
    ["4.13", "Auto-pause check fixed", [
        "The ten second check on the Auto-pause page now waits for you to let go of the mouse and keyboard, so it no longer gives false alarms."]],
    ["4.12", "Shorten waits automatically", [
        "Now on the Learning page, with its own ticks for the recast pause, giving up on a cast with no bite and deciding a reel has finished.",
        "New 'This rod has slash' tick for each rod profile on the Reeling page."]],
    ["4.11", "Perfect catches for each rod", [
        "All-time perfect catches are counted for each rod profile (from this version on), in the stats window and as an optional status stat."]],
    ["4.10", "Auto-pause", [
        "The macro pauses when you use the mouse or keyboard or leave Roblox, and carries on by itself when you stop."]],
    ["4.09", "Appearance page and animations", [
        "The Colours page is now Appearance, with ticks for the gliding highlight, growing bars, light sweep, breathing background, pulse and bubbles."]],
    ["4.08", "Stats and progress", [
        "One window for stats, charts over time, rods and days, goals, cycle times and rare catches.",
        "Goals, confetti for a new streak record, and mini mode (F9)."]],
    ["4.07", "Streak counter and new look", [
        "A movable perfect catch streak counter, a moving reel track in the live view and softer windows."]]]

; The notes for the versions after 'was' (all of them if was is empty and all is true)
NewsText(was, all := false) {
    now := VersionNumber(version)
    text := ""
    shown := 0
    for item in Changelog() {
        if (now != "" && CompareVersions(item[1], now) > 0)
            continue
        if (!all && was != "" && CompareVersions(item[1], was) <= 0)
            continue
        if (!all && was = "" && item[1] != now)
            continue
        if (shown >= (all ? 10 : 6))
            break
        shown += 1
        text .= "Version " item[1] " - " item[2] "`r`n"
        for line in item[3]
            text .= "   - " line "`r`n"
        text .= "`r`n"
    }
    return RTrim(text, "`r`n")
}

ShowNews(was := "", all := false) {
    global newsWin
    CloseNews()
    theme := PopupColours()
    newsWin := ThemedWindow("What's new")
    newsWin.SetFont("s12 bold c" theme.good)
    newsWin.AddText("xm w600", "What's new in " VersionNumber(version))
    newsWin.SetFont("s10 norm c" theme.text)
    text := NewsText(was, all)
    newsWin.AddEdit("xm y+8 w600 r16 ReadOnly Background" theme.field " c" theme.text, text = "" ? "Nothing to show." : text)
    tick := AddTick(newsWin, "xm y+10", cfg.WhatsNew, "Show this after an update", 0, 300)
    newsWin.AddButton("xm y+10 w100 Default", "Close").OnEvent("Click", (*) => CloseNews(tick))
    newsWin.OnEvent("Close", (*) => CloseNews(tick))
    newsWin.OnEvent("Escape", (*) => CloseNews(tick))
    PopIn(newsWin)
}

CloseNews(tick := 0) {
    global newsWin
    if !newsWin
        return
    if (tick && (tick.box.Value ? 1 : 0) != cfg.WhatsNew) {
        cfg.WhatsNew := tick.box.Value ? 1 : 0
        IniWrite cfg.WhatsNew, iniPath, "Settings", "WhatsNew"
    }
    ForgetClicks(newsWin.Hwnd)
    newsWin.Destroy()
    newsWin := 0
}
