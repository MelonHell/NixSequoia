pragma Singleton
import QtQml
import Quickshell
import Quickshell.Io
import "SettingsMigration.mjs" as Migration

// The only writer of the shell's settings. Windows and services read these properties and ask for changes
// with the set* functions. Values the user picks live in config.json, what the shell remembers in dock.json.
Singleton {
    id: preferences
    enum Visibility { AlwaysVisible, DodgeWindows, AutoHide }
    enum StackView { Automatic, Fan, Grid, List }

    readonly property string language: config.language
    readonly property string theme: config.theme
    readonly property string wallpaper: config.wallpaper
    readonly property bool highContrast: config.highContrast
    readonly property int iconSize: config.iconSize
    readonly property bool magnify: config.magnify
    readonly property bool showRecent: config.showRecent
    readonly property int recentCount: Math.max(0, Math.min(10, config.recentCount))
    readonly property bool windowPreviews: config.windowPreviews
    readonly property bool minimizedThumbnails: config.minimizedThumbnails
    readonly property int hideMode: choice(Migration.hideModes, config.hideMode, ShellPreferences.DodgeWindows)
    readonly property int stackView: choice(Migration.stackViews, config.stackView, ShellPreferences.Automatic)
    readonly property list<string> trayHidden: config.trayHidden
    readonly property list<string> trayOrder: config.trayOrder
    readonly property list<string> launchers: remembered.launchers
    readonly property list<string> history: remembered.history
    readonly property list<string> folders: remembered.folders
    readonly property list<string> separators: remembered.separators

    function setLanguage(value: string) { config.language = value }
    function setTheme(value: string) { config.theme = value }
    function setWallpaper(value: string) { config.wallpaper = value }
    function setHighContrast(value: bool) { config.highContrast = value }
    function setIconSize(value: int) { config.iconSize = value }
    function setMagnify(value: bool) { config.magnify = value }
    function setShowRecent(value: bool) { config.showRecent = value }
    function setRecentCount(value: int) { config.recentCount = Math.max(0, Math.min(10, value)) }
    function setWindowPreviews(value: bool) { config.windowPreviews = value }
    function setMinimizedThumbnails(value: bool) { config.minimizedThumbnails = value }
    function setTrayHidden(value: var) { config.trayHidden = value }
    function setTrayOrder(value: var) { config.trayOrder = value }
    function setHideMode(value: int) {
        if (value >= 0 && value < Migration.hideModes.length)
            config.hideMode = Migration.hideModes[value]
    }
    function setStackView(value: int) {
        if (value >= 0 && value < Migration.stackViews.length)
            config.stackView = Migration.stackViews[value]
    }
    function setLaunchers(value: var) {
        remembered.launchers = value
        Qt.callLater(stateFile.flush)
    }
    function setFolders(value: var) {
        remembered.folders = value
        Qt.callLater(stateFile.flush)
    }
    function setSeparators(value: var) {
        remembered.separators = value
        Qt.callLater(stateFile.flush)
    }

    function remember(id: string) {
        if (id && history[0] !== id)
            remembered.history = [id, ...history.filter(previous => previous !== id)].slice(0, 40)
    }

    function forget(id: string) { remembered.history = history.filter(previous => previous !== id) }

    function choice(names: var, name: string, fallback: int): int {
        const index = names.indexOf(name)
        return index < 0 ? fallback : index
    }

    readonly property string configHome: Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config"
    readonly property string stateHome: Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state"

    // The shell is restarted by every rebuild and can be killed, so the pinned launchers go to disk in the same
    // event loop turn as the change. A file with a delay (the icon size follows the mouse) is written once the
    // changes stop, and at exit. A write is synchronous and goes through a rename.
    component SettingsFile: FileView {
        id: file
        property int delay: 0
        property bool dirty: false
        readonly property Timer pause: Timer { interval: file.delay; onTriggered: file.flush() }
        blockWrites: true
        atomicWrites: true
        printErrors: false
        function flush() {
            pause.stop()
            if (!dirty) return
            dirty = false
            writeAdapter()
        }
        onAdapterUpdated: {
            dirty = true
            if (delay > 0) pause.restart()
            else Qt.callLater(flush)
        }
        Component.onDestruction: flush()
    }

    Connections {
        target: Qt.application
        function onAboutToQuit() {
            configFile.flush()
            stateFile.flush()
        }
    }

    // What a file that fails to parse held goes to <file>.broken before the next write replaces it with defaults.
    component BrokenCopy: FileView {
        blockWrites: true
        atomicWrites: true
        printErrors: false
    }
    BrokenCopy { id: brokenConfig; path: configFile.path + ".broken" }
    BrokenCopy { id: brokenState; path: stateFile.path + ".broken" }

    SettingsFile {
        id: configFile
        path: preferences.configHome + "/sequoia-shell/config.json"
        delay: 200
        JsonAdapter {
            id: config
            property string language: "ru"
            property string theme: ""
            property string wallpaper: ""
            property bool highContrast: false
            property int iconSize: 48
            property bool magnify: true
            property bool showRecent: true
            property int recentCount: 3
            property bool windowPreviews: true
            property bool minimizedThumbnails: true
            property string hideMode: "dodgeWindows"
            property string stackView: "automatic"
            property list<string> trayHidden: []
            property list<string> trayOrder: []
        }
    }

    SettingsFile {
        id: stateFile
        path: preferences.stateHome + "/sequoia-shell/dock.json"
        delay: 500
        JsonAdapter {
            id: remembered
            property list<string> launchers: ["applications:org.kde.dolphin.desktop", "applications:org.kde.konsole.desktop"]
            property list<string> history: []
            property list<string> folders: []
            property list<string> separators: []
        }
    }

    // The old QtCore.Settings files stay where they are, so an older shell can still read them.
    FileView {
        id: legacyShell
        path: preferences.configHome + "/quickshell/new-ui/shell.ini"
        preload: false
        blockLoading: true
        printErrors: false
    }
    FileView {
        id: legacyDock
        path: preferences.configHome + "/quickshell/new-ui/dock.ini"
        preload: false
        blockLoading: true
        printErrors: false
    }

    function importLegacy(file: var, adapter: JsonAdapter, values: var) {
        for (const [key, value] of Object.entries(values))
            adapter[key] = value
        file.dirty = true
        file.flush()
    }

    function keepBroken(file: FileView, copy: FileView) {
        const text = file.text()
        if (Migration.isSettingsObject(text)) return
        console.warn("Settings file " + file.path + " is not a JSON object, its text is kept in " + copy.path)
        copy.setText(text)
    }

    // A file is read in full before the first window asks for a value.
    Component.onCompleted: {
        configFile.waitForJob()
        stateFile.waitForJob()
        if (configFile.loaded) keepBroken(configFile, brokenConfig)
        if (stateFile.loaded) keepBroken(stateFile, brokenState)
        if (configFile.loaded && stateFile.loaded) return
        const legacy = Migration.migrateSettings(legacyShell.text(), legacyDock.text())
        if (!configFile.loaded) importLegacy(configFile, config, legacy.config)
        if (!stateFile.loaded) importLegacy(stateFile, remembered, legacy.state)
    }
}
