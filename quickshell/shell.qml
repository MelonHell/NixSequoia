//@ pragma UseQApplication
//@ pragma RespectSystemStyle
import QtQml
import Quickshell
import Quickshell.Io
import Sequoia.Launcher
import qs.design
import qs.settings
import qs.modules.dock
import qs.modules.bar
import qs.modules.osd
import qs.modules.spotlight
import qs.modules.notifications as Notifications
import qs.services

ShellRoot {
    id: shell
    property string lastSpotlightOutput: ""
    // Listening services start with the shell, not with the first tile or setting that reads them.
    readonly property var alwaysOn: [RecentApps, DockIndicators]
    Binding { target: Theme; property: "highContrast"; value: ShellPreferences.highContrast }
    Binding {
        target: Theme
        property: "schemeName"
        value: ShellPreferences.theme || Quickshell.env("SEQUOIA_THEME") || "dark"
    }

    // Quickshell 0.3 watches QML imports but skips ES module files.
    FileView {
        path: Quickshell.shellPath("design/Appearance.mjs")
        watchChanges: Quickshell.watchFiles
        onFileChanged: Quickshell.reload(false)
    }

    Notifications.NotificationPopups {}
    OsdWindow {}

    function openSpotlight(output: ShellScreen, mode: string): void {
        if (!output) return
        PopupFocus.forget()
        lastSpotlightOutput = output.name
        spotlight.openOn(output, mode)
    }

    Spotlight { id: spotlight }

    IpcHandler {
        target: "spotlight"

        function toggleMode(requestedMode: string): void {
            if (spotlight.visible) {
                if (spotlight.mode === requestedMode) spotlight.close()
                else shell.openSpotlight(spotlight.screen, requestedMode)
                return
            }

            const outputs = ScreenService.connectedScreens
            const last = outputs.find(output => output.name === shell.lastSpotlightOutput)
            shell.openSpotlight(ScreenService.activeScreen ?? last ?? outputs[0] ?? null, requestedMode)
        }

        function toggleApps(): void { toggleMode("apps") }
        function toggleSearch(): void { toggleMode("search") }
        function toggleClipboard(): void { toggleMode("clipboard") }
    }

    Variants {
        model: ScreenService.connectedScreens
        Scope {
            id: display
            required property ShellScreen modelData
            StatusBar {
                screen: display.modelData
                onApplicationsRequested: shell.openSpotlight(display.modelData, "apps")
                onSearchRequested: shell.openSpotlight(display.modelData, "search")
                onAboutRequested: ApplicationLauncher.launch("org.kde.kinfocenter")
                onForceQuitRequested: ApplicationLauncher.launch("org.kde.plasma-systemmonitor")
            }
            DockWindow {
                screen: display.modelData
                onApplicationsRequested: shell.openSpotlight(display.modelData, "apps")
            }
        }
    }
}
