pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Wayland

// One popup open at a time takes keyboard focus from the active window. The first opening
// remembers that window, and the last closing gives it back if the popups captured the focus
// and nothing else took it, whichever panel the popups belong to.
Singleton {
    id: focus

    readonly property string activeWindowId: TaskService.windowId(TaskService.tasks.activeTask)
    readonly property var activeToplevel: ToplevelManager.activeToplevel
    readonly property string previousWindowId: state.windowId

    QtObject {
        id: state
        property var owners: []
        property string windowId: ""
        property var toplevel: null
        property bool captured: false
        property bool focusChanged: false
        property int generation: 0
        property int selection: 0
        property bool restorePending: false
        property string lastWindowId: ""
        property var lastToplevel: null
        property string lastScreen: ""
        property double lostAt: 0
    }

    onActiveWindowIdChanged: {
        if (activeWindowId) {
            if (state.lastWindowId !== activeWindowId) state.selection++
            state.lastWindowId = activeWindowId
            if (state.windowId && state.windowId !== activeWindowId)
                state.focusChanged = true
        } else {
            state.lostAt = Date.now()
        }
    }
    onActiveToplevelChanged: {
        if (activeToplevel) {
            if (!activeWindowId && state.lastToplevel !== activeToplevel) state.selection++
            state.lastToplevel = activeToplevel
            if (state.toplevel && state.toplevel !== activeToplevel)
                state.focusChanged = true
        } else {
            state.lostAt = Date.now()
        }
    }
    readonly property string activeScreenName: ScreenService.activeScreen?.name ?? ""
    onActiveScreenNameChanged: if (activeScreenName) state.lastScreen = activeScreenName

    Connections {
        target: WindowCommands
        function onCurrentDesktopChanged() { focus.discardWorkspace() }
        function onCurrentActivityChanged() { focus.discardWorkspace() }
    }

    function discardWorkspace(): void {
        forget()
        state.windowId = ""
        state.toplevel = null
        state.lastWindowId = ""
        state.lastToplevel = null
        state.lastScreen = ""
    }

    function remember(screen): var {
        const output = ScreenService.screenForWindow(TaskService.tasks.activeTask) ?? ScreenService.activeScreen
        if ((screen && output !== screen) || (!activeWindowId && !activeToplevel)) return null
        return {windowId: activeWindowId, toplevel: activeToplevel, selection: state.selection}
    }

    function open(owner, screen, sameScreen, remembered): void {
        const matchScreen = sameScreen === undefined ? true : Boolean(sameScreen)
        const saved = remembered === undefined ? null : remembered
        const existing = state.owners.includes(owner)
        const snapshot = remember(matchScreen ? screen : null)
            ?? (saved?.selection === state.selection ? saved : null)

        // A layer surface can report focus before it receives its opening click.
        if (existing) {
            if (state.owners.length === 1 && !state.windowId && !state.toplevel && !state.focusChanged && snapshot) {
                state.windowId = snapshot.windowId
                state.toplevel = snapshot.toplevel
            }
            return
        }
        if (!state.owners.length && !state.restorePending) {
            const elapsed = Date.now() - state.lostAt
            const recent = !activeWindowId && !activeToplevel
                && (!matchScreen || screen?.name === state.lastScreen) && elapsed >= 0 && elapsed < 250
            state.windowId = snapshot?.windowId ?? (recent ? state.lastWindowId : "")
            state.toplevel = snapshot?.toplevel ?? (recent ? state.lastToplevel : null)
            state.captured = false
            state.focusChanged = false
        }
        state.restorePending = false
        state.generation++
        state.owners = [...state.owners, owner]
    }

    function capture(owner): void {
        if (state.owners.includes(owner)) state.captured = true
    }

    function forget(): void {
        state.focusChanged = true
        state.selection++
        state.lostAt = 0
    }

    function close(owner): void {
        const remaining = state.owners.filter(entry => entry !== owner)
        if (remaining.length === state.owners.length) return
        state.owners = remaining
        if (remaining.length || !state.captured || state.focusChanged) return
        const generation = state.generation
        state.restorePending = true
        Qt.callLater(() => {
            if (generation !== state.generation || state.owners.length) return
            state.restorePending = false
            if (!state.captured || state.focusChanged || focus.activeWindowId || focus.activeToplevel) return
            const index = state.windowId ? TaskService.windowIndex(state.windowId) : null
            if (index?.valid && WindowCommands.canRestoreFocus(index)) {
                TaskService.tasks.requestActivate(index)
            } else if (!state.windowId && state.toplevel && !state.toplevel.minimized
                    && ToplevelManager.toplevels.values.includes(state.toplevel)) {
                state.toplevel.activate()
            }
        })
    }
}
