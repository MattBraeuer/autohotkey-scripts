#Requires AutoHotkey v2.0

;---- SETUP ----
#SingleInstance force
#WinActivateForce

ListLines(False)
SendMode("Input")
SetWorkingDir(A_ScriptDir)
KeyHistory(False)
ProcessSetPriority("H")
SetWinDelay(-1)
SetControlDelay(-1)

SetTitleMatchMode(2) ; Set title match mode to allow partial matches

; ----- IMPORT OF OTHER SCRIPTS -----
#Include config.ah2    ; Local configuration constants
#Include %A_LineFile%\..\VD.ahk\VD.ah2    ; Virtual Desktop library

; ----- HOTKEY DEFINITIONS -----

; Switch to application windows or launch them if not found
^!e:: switchToWindow("Personal", "msedge.exe", 'msedge.exe --profile-directory="Profile 1"', true)
^!+e:: switchToWindow("Work", "msedge.exe", 'msedge.exe --profile-directory="Default"', true)
^!v:: switchToWindow("Visual Studio Code", "Code.exe", LOCAL_PROGRAMS_PATH "Microsoft VS Code\Code.exe", true)
^!t:: switchToWindow("", "WindowsTerminal.exe", WINDOWS_APPS_PATH "wt.exe")
^!w:: switchToWindow("", "warp.exe", LOCAL_PROGRAMS_PATH "Warp\warp.exe")
^!s:: switchToWindow("Slack", "slack.exe", WINDOWS_APPS_PATH "Slack.exe")
^!n:: switchToWindow("Motion", "Motion - Projects, Tasks, and Calendar.exe", WINDOWS_APPS_PATH "motion---projects,-tasks,-and-calendar.exe"
)
^!r:: switchToWindow("Rocketlane - Customer onboarding", "msedge.exe",
    buildPwaLaunchCommand(MSEDGE_PROXY_PATH, "Rocketlane - Customer onboarding", "https://psa.faircg.com", "Rocketlane"),
    true)
^!g:: switchToWindow("FAIR Consulting Group Mail", "msedge.exe",
    buildPwaLaunchCommand(MSEDGE_PROXY_PATH, "FAIR Consulting Group Mail", "https://mail.google.com/mail/?usp=installed_webapp", "Gmail"),
    true)
^!c:: switchToWindow("Google Calendar", "chrome.exe",
    buildPwaLaunchCommand(CHROME_PROXY_PATH, "Google Calendar", "https://calendar.google.com/calendar/r", "Google Calendar"),
    true)
^!m:: switchToWindow("Google Meet", "chrome.exe",
    buildPwaLaunchCommand(CHROME_PROXY_PATH, "Google Meet", "https://meet.google.com/", "Google Meet"),
    true)
^!k:: switchToWindow("Kagi Assistant", "msedge.exe",
    buildPwaLaunchCommand(MSEDGE_PROXY_PATH, "Kagi Assistant", "https://kagi.com/assistant", "Kagi Assistant", false)
)
^!j:: switchToWindow("JIRA", "msedge.exe",
    buildPwaLaunchCommand(MSEDGE_PROXY_PATH, "JIRA", "https://faircg.atlassian.net/jira", "JIRA"),
    true
)
^!x:: switchToWindow("Reclaim", "msedge.exe",
    buildPwaLaunchCommand(MSEDGE_PROXY_PATH, "Reclaim", "https://app.reclaim.ai/", "Reclaim"),
    true)
^!b:: switchToWindow("Mailbird", "Mailbird.exe", '"C:\Program Files\Mailbird\Mailbird.exe"', true)
^!a:: switchToWindow("Claude", "Claude.exe", WINDOWS_APP_LAUNCHER "Claude_pzs8sxrjxfjjc!Claude", false)
^!o:: switchToWindow("Obsidian", "Obsidian.exe", LOCAL_PROGRAMS_PATH "Obsidian\Obsidian.exe", true)
^!i:: switchToWindow("Miro", "Miro.exe", LOCAL_PROGRAMS_PATH "RealtimeBoard\Miro.exe", true)
^!h:: switchToWindow("Superhuman", "Superhuman.exe", LOCAL_PROGRAMS_PATH "Superhuman\Superhuman.exe", true)

; Window management hotkeys
#!Down:: minimizeActiveWindow()
#!Up:: maximizeActiveWindow()

; Virtual Desktop hotkeys
^#numpad0:: VD.goToDesktopNum(1)  ;Terminal
^#0:: VD.goToDesktopNum(1)  ;Terminal (standard number key)
^#numpad1:: VD.goToDesktopNum(2)  ;Primary Desktop
^#1:: VD.goToDesktopNum(2)  ;Primary Desktop (standard number key)
^#numpad2:: VD.goToDesktopNum(3)  ;Secondary Desktop
^#2:: VD.goToDesktopNum(3)  ;Secondary Desktop (standard number key)
^#numpad3:: VD.goToDesktopNum(4)  ;Video Conference Desktop
^#3:: VD.goToDesktopNum(4)  ;Video Conference Desktop (standard number key)
^#numpad4:: VD.goToDesktopNum(5)  ;Client Workspace Desktop
^#4:: VD.goToDesktopNum(5)  ;Client Workspace Desktop (standard number key)
^#NumpadDot:: showToast(getDesktopName()) ; Show current desktop name
^#.:: showToast(getDesktopName()) ; Show current desktop name (standard period key)

; Move window to desktop
#numpad0:: VD.MoveWindowToDesktopNum("A", 1) ; Move active window to Terminal desktop
#numpad1:: VD.MoveWindowToDesktopNum("A", 2) ; Move active window to Primary desktop
#numpad2:: VD.MoveWindowToDesktopNum("A", 3) ; Move active window to Secondary desktop
#numpad3:: VD.MoveWindowToDesktopNum("A", 4) ; Move active window to Video Conference desktop
#numpad4:: VD.MoveWindowToDesktopNum("A", 5) ; Move active window to Client Workspace desktop

; ----- FUNCTION DEFINITIONS -----

; Function to get all windows matching criteria
getAllMatchingWindows(winCriteria) {
    windows := []

    ; Save current settings
    bak_DetectHiddenWindows := A_DetectHiddenWindows
    bak_TitleMatchMode := A_TitleMatchMode

    try {
        ; Enable detection of hidden windows (windows on other desktops)
        DetectHiddenWindows true
        SetTitleMatchMode "2"

        ; Get all windows matching the criteria across all desktops
        windowList := WinGetList(winCriteria)

        for hwnd in windowList {
            ; Verify the window still exists and is a genuine, activatable top-level window.
            ; DetectHiddenWindows also surfaces non-visible helper windows owned by the
            ; same exe (e.g. IME/GPU device windows), and some apps (e.g. Warp) keep a
            ; visible but WS_EX_NOACTIVATE utility window around for event handling.
            ; Both must be excluded here or cycling can land on one and either fail to
            ; activate (triggering a spurious relaunch) or silently no-op the switch.
            if (WinExist("ahk_id " . hwnd)
                && (WinGetStyle("ahk_id " . hwnd) & 0x10000000)        ; WS_VISIBLE
                && !(WinGetExStyle("ahk_id " . hwnd) & 0x08000000)) {  ; WS_EX_NOACTIVATE
                windows.Push(hwnd)
            }
        }
    } catch Error as e {
        ; Fallback: check only current desktop if WinGetList fails
        try {
            hwnd := WinExist(winCriteria)
            if (hwnd) {
                windows.Push(hwnd)
            }
        }
    } finally {
        ; Restore original settings
        SetTitleMatchMode bak_TitleMatchMode
        DetectHiddenWindows bak_DetectHiddenWindows
    }

    return windows
}

; Function to switch to the desktop containing the specified window
switchToWindowDesktop(hwnd) {
    desktopOfWindow := VD.getDesktopNumOfWindow("ahk_id " . hwnd)
    currentDesktop := VD.getCurrentDesktopNum()

    ; Switch to the target desktop if needed
    if (desktopOfWindow != -1 && desktopOfWindow != currentDesktop) {
        VD.goToDesktopNum(desktopOfWindow)
        ; Wait for desktop change to complete with timeout
        timeout := A_TickCount + 2000 ; 2 second timeout
        while (VD.getCurrentDesktopNum() != desktopOfWindow && A_TickCount < timeout) {
            Sleep(10)
        }
        ; Additional delay to ensure desktop switch is fully complete
        Sleep(100)
        return (VD.getCurrentDesktopNum() == desktopOfWindow)
    }
    return true
}

; Function to cycle through windows matching criteria.
; Does not change window size — existing windows keep their current state.
cycleMatchingWindows(winCriteria) {
    ; Static variable to track window cycling state
    static windowCycleState := Map()

    windows := getAllMatchingWindows(winCriteria)

    if (windows.Length == 0) {
        return false ; No windows found
    }

    ; Only one window - switch to its desktop first
    if (windows.Length == 1) {
        targetWindow := windows[1]
        if (!switchToWindowDesktop(targetWindow)) {
            return false ; Desktop switch failed
        }
        return activateWindow(targetWindow)
    }

    ; Multiple windows - cycle through them
    currentTime := A_TickCount
    cycleKey := winCriteria

    ; Initialize or get cycle state for this criteria
    if (!windowCycleState.Has(cycleKey)) {
        windowCycleState[cycleKey] := { index: 0, lastTime: 0, windows: [] }
    }

    cycleData := windowCycleState[cycleKey]

    ; Reset cycle if it's been more than 5 seconds since last activation
    ; or if the window list has changed
    if (cycleData.lastTime = 0 ||
        currentTime - cycleData.lastTime > 5000 ||
        cycleData.windows.Length != windows.Length) {
        cycleData.index := 0
        cycleData.windows := windows.Clone()
    } else {
        ; Move to next window in cycle
        cycleData.index := Mod(cycleData.index + 1, cycleData.windows.Length)
    }

    ; Update last activation time
    cycleData.lastTime := currentTime

    ; Activate target window
    targetWindow := cycleData.windows[cycleData.index + 1] ; Arrays are 1-based
    if (!switchToWindowDesktop(targetWindow)) {
        return false ; Desktop switch failed
    }
    return activateWindow(targetWindow)
}

; Function to minimize the active window with error handling
minimizeActiveWindow() {
    try {
        hwnd := WinGetID("A")
        if (hwnd) {
            WinMinimize(hwnd)
        } else {
            showToast("No active window to minimize", 1000)
        }
    } catch Error as e {
        showToast("Failed to minimize window: " . e.Message, 2000)
    }
}

; Function to maximize the active window with error handling
maximizeActiveWindow() {
    try {
        hwnd := WinGetID("A")
        if (hwnd) {
            WinMaximize(hwnd)
        } else {
            showToast("No active window to maximize", 1000)
        }
    } catch Error as e {
        showToast("Failed to maximize window: " . e.Message, 2000)
    }
}

; Function to launch an application and optionally maximize its window
launchApplication(launchCommand, winCriteria, maximiseWindow := false, exeName := "", winTitle := "") {
    ; Determine target desktop for the application
    targetDesktop := 0
    appName := ""

    if (exeName) {
        ; Create compound key with exe name and window title
        compoundKey := exeName . "|" . winTitle

        if (APP_DESKTOP_MAP.Has(compoundKey)) {
            config := APP_DESKTOP_MAP[compoundKey]
            targetDesktop := config[1]
            appName := config[2]
        }
    }

    ; Switch to target desktop if configured
    if (targetDesktop > 0) {
        currentDesktop := VD.getCurrentDesktopNum()
        if (currentDesktop != targetDesktop) {
            VD.goToDesktopNum(targetDesktop)
        }
    }

    Run(launchCommand)

    if (maximiseWindow) {
        ; Wait for the window to be active
        hwnd := WinWaitActive(winCriteria, "", 10)

        try {
            WinMaximize(hwnd)
        } catch Error as e {
            showToast(e.Message, 2000, 300) ; Show error message for 2 seconds
        }
    }
}

; Function to activate a window without changing its size/state
activateWindow(hwnd) {
    ; Verify the window still exists before attempting to activate
    if (!WinExist("ahk_id " . hwnd)) {
        return false
    }

    try {
        ; Try to activate the window with a timeout
        WinActivate("ahk_id " . hwnd)

        ; Wait for activation with timeout
        timeout := A_TickCount + 1000 ; 1 second timeout
        while (!WinActive("ahk_id " . hwnd) && A_TickCount < timeout) {
            Sleep(10)
        }

        ; Check if activation was successful
        if (!WinActive("ahk_id " . hwnd)) {
            return false
        }

    } catch Error as e {
        showToast(e.Message, 2000, 300) ; Show error message for 2 seconds
        return false
    }
    return true
}

; Function to switch to a window or launch an application if not found.
; maximiseWindow applies only on launch — existing windows keep their current state.
switchToWindow(winTitleSubstring, exeName, launchCommand, maximiseWindow := false) {
    winCriteria := winTitleSubstring " ahk_exe " exeName

    ; Try to cycle through matching windows first (never force maximise)
    if (cycleMatchingWindows(winCriteria)) {
        return
    }

    ; No matching windows found, launch the application
    launchApplication(launchCommand, winCriteria, maximiseWindow, exeName, winTitleSubstring)
}

; Resolve {profile, appId} for a PWA hotkey. pwaKey must match the winTitleSubstring
; used in that hotkey's switchToWindow() call. Checks this machine's entry in
; PWA_MACHINE_OVERRIDES first, then falls back to DEFAULT_PWA_PARAMS. Throws if pwaKey
; is in neither - a missing config entry must fail loudly, not launch with a blank or
; wrong profile/app-id.
resolvePwaParams(pwaKey) {
    global PWA_MACHINE_OVERRIDES, DEFAULT_PWA_PARAMS

    if (PWA_MACHINE_OVERRIDES.Has(A_ComputerName) && PWA_MACHINE_OVERRIDES[A_ComputerName].Has(pwaKey))
        return PWA_MACHINE_OVERRIDES[A_ComputerName][pwaKey]

    if (DEFAULT_PWA_PARAMS.Has(pwaKey))
        return DEFAULT_PWA_PARAMS[pwaKey]

    throw ValueError("No PWA params configured for '" pwaKey "' (host: " A_ComputerName "). Add an entry to DEFAULT_PWA_PARAMS and/or PWA_MACHINE_OVERRIDES['" A_ComputerName "'] in config.ah2.", -1)
}

; Build a msedge_proxy/chrome_proxy launch command for a PWA hotkey, resolving its
; machine-specific profile/app-id via resolvePwaParams(). Centralizes the command
; format so the 6 PWA hotkeys stay one-liners instead of each repeating the same
; string-concatenation shape.
buildPwaLaunchCommand(proxyPath, pwaKey, appUrl, appTitle, includeLaunchSource := true) {
    params := resolvePwaParams(pwaKey)
    cmd := proxyPath ' --profile-directory="' params.profile '" --app-id=' params.appId ' --app-url=' appUrl ' --app-title="' appTitle '"'
    if includeLaunchSource
        cmd .= ' --app-launch-source=4'
    return cmd
}

; Function to get the name of the current virtual desktop
getDesktopName() {
    global DESKTOP_NAMES

    ; Get current desktop number
    num := VD.getCurrentDesktopNum()

    ; Return the name if it exists, otherwise return generic name
    if DESKTOP_NAMES.Has(num)
        return DESKTOP_NAMES[num]
    return "Desktop " num
}

; Function to show a toast message
showToast(msg, duration := 1000, width := 150, height := 20) {
    toastGui := Gui("+AlwaysOnTop -Caption +ToolWindow")
    toastGui.BackColor := "333333"               ; dark grey
    toastGui.SetFont("s12 cWhite", "Segoe UI")   ; white text
    toastGui.AddText("w" width " h" height " Center", msg)

    ; center on screen
    x := (A_ScreenWidth - 300) / 2
    y := (A_ScreenHeight - 150)

    toastGui.Show("NoActivate x" x " y" y)
    SetTimer(() => toastGui.Destroy(), duration)
}
