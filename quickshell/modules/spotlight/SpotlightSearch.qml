import QtQuick
import Sequoia.Launcher
import Quickshell
import Quickshell.Io
import org.kde.plasma.private.sessions
import org.kde.taskmanager as TaskManager
import qs.i18n
import qs.services

Scope {
    id: search
    signal aboutRequested()
    signal forceQuitRequested()
    property string query: ""
    property bool active: true
    property string mode: "search"
    property string selectedCategory: "all"

    readonly property bool applicationsOnly: mode === "apps"
    readonly property bool clipboardMode: mode === "clipboard"
    readonly property string trimmedQuery: active ? query.trim() : ""
    readonly property string spotlightQuery: mode === "search" ? trimmedQuery : ""
    readonly property bool searching: mode === "search" && (calculator.searching || files.searching)

    function appCategory(categories): string {
        const list = Array.isArray(categories) ? categories : []
        const has = names => list.some(c => names.includes(c))
        if (has(["Network", "WebBrowser", "Email", "InstantMessaging", "Chat", "FileTransfer"])) return "internet"
        if (has(["Development", "IDE", "WebDevelopment", "Debugger"])) return "development"
        if (has(["AudioVideo", "Audio", "Video", "Player", "Music", "Recorder"])) return "media"
        if (has(["Graphics", "2DGraphics", "3DGraphics", "Photography", "RasterGraphics", "VectorGraphics"])) return "graphics"
        if (has(["Office", "WordProcessor", "Spreadsheet", "Presentation", "Education", "Science", "Publishing"])) return "office"
        if (has(["Game"])) return "games"
        if (has(["System", "Settings", "PackageManager", "Monitor", "TerminalEmulator", "HardwareSettings"])) return "system"
        return "utilities"
    }

    readonly property var categoryOrder: ["all", "internet", "development", "media", "graphics", "office", "games", "system", "utilities"]

    readonly property var applications: !active ? [] : DesktopEntries.applications.values
        .filter(app => !app.noDisplay)
        .map(app => ({
            id: "application:" + app.id,
            kind: "application",
            title: app.name,
            subtitle: app.genericName || app.comment,
            icon: app.icon || "application-x-executable",
            desktopId: app.id,
            category: appCategory(app.categories),
            keywords: [...app.keywords, app.genericName, app.comment, app.id]
        }))
        .sort((a, b) => a.title.localeCompare(b.title) || a.id.localeCompare(b.id))

    readonly property var availableCategories: {
        const present = new Set(applications.map(app => app.category))
        return categoryOrder.filter(cat => cat === "all" || present.has(cat))
    }

    readonly property var filteredApplications: selectedCategory === "all"
        ? applications
        : applications.filter(app => app.category === selectedCategory)

    SessionManagement { id: session }

    readonly property var systemCommands: {
        const list = []
        if (session.canSuspend) {
            list.push({
                id: "command:sleep",
                kind: "command",
                action: "sleep",
                title: I18n.strings.sleep,
                subtitle: I18n.strings.spotlightCommand,
                icon: "system-suspend",
                keywords: ["sleep", "suspend", "сон", "режим сна", "усыпить"]
            })
        }
        if (session.canLock) {
            list.push({
                id: "command:lock",
                kind: "command",
                action: "lock",
                title: I18n.strings.lockScreen,
                subtitle: I18n.strings.spotlightCommand,
                icon: "system-lock-screen",
                keywords: ["lock", "screen", "блокировка", "заблокировать"]
            })
        }
        if (session.canReboot) {
            list.push({
                id: "command:restart",
                kind: "command",
                action: "restart",
                title: I18n.strings.restart.replace(/…$/, ""),
                subtitle: I18n.strings.spotlightCommand,
                icon: "system-reboot",
                keywords: ["restart", "reboot", "перезагрузка", "перезагрузить"]
            })
        }
        if (session.canShutdown) {
            list.push({
                id: "command:shutdown",
                kind: "command",
                action: "shutdown",
                title: I18n.strings.shutDown.replace(/…$/, ""),
                subtitle: I18n.strings.spotlightCommand,
                icon: "system-shutdown",
                keywords: ["shutdown", "shut down", "power off", "выключить", "выключение"]
            })
        }
        if (session.canLogout) {
            list.push({
                id: "command:logout",
                kind: "command",
                action: "logout",
                title: I18n.strings.logOut.replace(/…$/, ""),
                subtitle: I18n.strings.spotlightCommand,
                icon: "system-log-out",
                keywords: ["logout", "log out", "sign out", "выйти", "завершить сеанс"]
            })
        }
        list.push({
            id: "command:about",
            kind: "command",
            action: "about",
            title: I18n.strings.aboutComputer,
            subtitle: I18n.strings.spotlightCommand,
            icon: "hwinfo",
            keywords: ["about", "mac", "computer", "specs", "hardware", "об этом компьютере", "характеристики"]
        })
        list.push({
            id: "command:forcequit",
            kind: "command",
            action: "forceQuit",
            title: I18n.strings.forceQuit,
            subtitle: I18n.strings.spotlightCommand,
            icon: "process-stop",
            keywords: ["force quit", "kill", "task manager", "завершить принудительно"]
        })
        list.push({
            id: "command:dnd",
            kind: "command",
            action: "toggleDnd",
            title: I18n.strings.focusMode,
            subtitle: NotificationService.dnd ? I18n.strings.onState : I18n.strings.offState,
            icon: "notifications-disabled",
            keywords: ["dnd", "do not disturb", "focus", "quiet", "не беспокоить", "тихий"]
        })
        if (HardwareControls.nightLightAvailable) {
            list.push({
                id: "command:nightlight",
                kind: "command",
                action: "toggleNightLight",
                title: I18n.strings.nightLight,
                subtitle: HardwareControls.nightLightEnabled ? I18n.strings.onState : I18n.strings.offState,
                icon: "preferences-desktop-display-nightcolor",
                keywords: ["night light", "night shift", "warm", "ночной свет"]
            })
        }
        const settingsEntries = [
            { kcm: "kcm_kscreen", title: I18n.strings.displaySettings, icon: "preferences-desktop-display", keywords: ["display", "monitor", "screen", "resolution", "дисплей", "монитор", "экран"] },
            { kcm: "kcm_pulseaudio", title: I18n.strings.soundSettings, icon: "audio-volume-high", keywords: ["sound", "audio", "volume", "microphone", "звук", "аудио", "громкость"] },
            { kcm: "kcm_networkmanagement", title: I18n.strings.networkSettings, icon: "preferences-system-network", keywords: ["network", "wifi", "wi-fi", "ethernet", "vpn", "сеть", "вайфай"] },
            { kcm: "kcm_bluetooth", title: I18n.strings.bluetoothSettings, icon: "preferences-system-bluetooth", keywords: ["bluetooth", "блютуз"] },
            { kcm: "kcm_notifications", title: I18n.strings.notificationSettings, icon: "preferences-desktop-notification", keywords: ["notifications", "уведомления"] },
            { kcm: "kcm_powerdevilprofilesconfig", title: I18n.strings.powerSettings, icon: "preferences-system-power-management", keywords: ["power", "battery", "energy", "питание", "батарея", "энергосбережение"] },
            { kcm: "kcm_nightlight", title: I18n.strings.nightLightSettings, icon: "preferences-desktop-display-nightcolor", keywords: ["night light", "color temperature", "ночной свет"] },
            { kcm: "kcm_keyboard", title: I18n.strings.keyboardSettings, icon: "preferences-desktop-keyboard", keywords: ["keyboard", "layout", "клавиатура", "раскладка"] },
            { kcm: "kcm_wallpaper", title: I18n.strings.changeWallpaper, icon: "preferences-desktop-wallpaper", keywords: ["wallpaper", "background", "обои", "фон"] }
        ]
        for (const item of settingsEntries) {
            list.push({
                id: "setting:" + item.kcm,
                kind: "setting",
                kcm: item.kcm,
                title: item.title.replace(/…$/, ""),
                subtitle: I18n.strings.spotlightSetting,
                icon: item.icon,
                keywords: item.keywords
            })
        }
        return list
    }

    readonly property var clipboardResults: {
        if (!active || !clipboardMode) return []
        const all = (ClipboardService.items || []).map((item, idx) => ({
            id: "clipboard:" + idx + ":" + item.preview,
            kind: "clipboard",
            title: item.preview,
            subtitle: item.lineCount > 1
                ? I18n.strings.clipboardLinesHint.arg(item.lineCount)
                : I18n.strings.spotlightCopyHint,
            fullText: item.text,
            icon: "edit-paste"
        }))
        if (!trimmedQuery) return all
        const term = trimmedQuery.toLocaleLowerCase().replace(/\s+/g, " ")
        const words = term.split(" ")
        const alternate = otherLayout(term)
        const terms = [{text: term, words}]
        if (alternate !== term) terms.push({text: alternate, words: alternate.split(" ")})
        const ranked = []
        for (const item of all) {
            const hay = item.fullText.toLocaleLowerCase()
            const score = bestScore(terms, (text, parts) => {
                if (hay.includes(text)) return 80
                if (parts.every(word => hay.includes(word))) return 60
                return 0
            })
            if (score > 0) ranked.push({ result: item, score })
        }
        ranked.sort((a, b) => b.score - a.score)
        return ranked.map(entry => entry.result)
    }

    readonly property var results: clipboardMode ? clipboardResults : rankedResults()

    property var windows: []
    readonly property var windowRoles: {
        const roles = TaskManager.AbstractTasksModel
        return [Qt.DisplayRole, Qt.DecorationRole, roles.AppName, roles.IsGroupParent, roles.IsWindow, roles.WinIdList]
    }

    readonly property bool fileIndexingDisabled: balooConfig.loaded
        && /^[ \t]*Indexing-Enabled[ \t]*=[ \t]*false[ \t]*\r?$/mi.test(balooConfig.text())
    FileView {
        id: balooConfig
        path: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/baloofilerc"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
    }

    readonly property string latinKeys: "qwertyuiop[]asdfghjkl;'zxcvbnm,.`"
    readonly property string cyrillicKeys: "йцукенгшщзхъфывапролджэячсмитьбюё"

    function otherLayout(text) {
        let swapped = ""
        for (const key of text) {
            const latin = latinKeys.indexOf(key)
            const cyrillic = cyrillicKeys.indexOf(key)
            swapped += latin >= 0 ? cyrillicKeys[latin] : cyrillic >= 0 ? latinKeys[cyrillic] : key
        }
        return swapped
    }

    function bestScore(terms, score) {
        return Math.max(0, ...terms.map(({text, words}, index) => score(text, words) - index * 5))
    }

    SpotlightRunner {
        id: calculator
        request: search.spotlightQuery
        runnerId: "calculator"
        kind: "calculation"
        limit: 1
    }

    SpotlightRunner {
        id: files
        request: search.fileIndexingDisabled ? "" : search.spotlightQuery
        runnerId: "baloosearch"
        kind: "file"
        limit: 8
    }

    function titleScore(title, term, words) {
        const name = title.toLocaleLowerCase()
        if (name === term) return 100
        if (name.startsWith(term)) return 90
        if (name.includes(term)) return 78

        const nameWords = name.split(/[\s.\-_/]+/)
        if (words.every(word => nameWords.some(part => part.startsWith(word)))) return 70
        if (words.every(word => name.includes(word))) return 60
        return 0
    }

    function rankedResults() {
        if (trimmedQuery === "") return []

        const term = trimmedQuery.toLocaleLowerCase().replace(/\s+/g, " ")
        const words = term.split(" ")
        const alternate = otherLayout(term)
        const terms = [{text: term, words}]
        if (alternate !== term) terms.push({text: alternate, words: alternate.split(" ")})
        const ranked = []
        for (const app of applications) {
            const metadata = term.length >= 2 ? app.keywords.join(" ").toLocaleLowerCase() : ""
            const title = app.title.toLocaleLowerCase()
            const score = bestScore(terms, (text, parts) => titleScore(app.title, text, parts)
                || (metadata && parts.every(word => metadata.includes(word) || title.includes(word)) ? 48 : 0))
            if (score) ranked.push({ result: app, score })
        }
        if (mode === "search") {
            for (const cmd of systemCommands) {
                const metadata = term.length >= 2 ? cmd.keywords.join(" ").toLocaleLowerCase() : ""
                const title = cmd.title.toLocaleLowerCase()
                const score = bestScore(terms, (text, parts) => titleScore(cmd.title, text, parts)
                    || (metadata && parts.every(word => metadata.includes(word) || title.includes(word)) ? 54 : 0))
                if (score) ranked.push({ result: cmd, score: score - 4 })
            }
            for (const window of windows) {
                const score = bestScore(terms, (text, parts) => titleScore(window.title, text, parts)
                    || (titleScore(window.subtitle, text, parts) ? 56 : 0))
                if (score) ranked.push({ result: window, score: score - 3 })
            }
            for (const file of files.results) {
                const score = titleScore(file.title, term, words)
                ranked.push({ result: file, score: score ? score - 7 : 34 })
            }
            for (const calculation of calculator.results) ranked.push({ result: calculation, score: 110 })
        }

        ranked.sort((a, b) => b.score - a.score)
        return (applicationsOnly ? ranked : ranked.slice(0, 16)).map(item => item.result)
    }

    function windowRows() {
        const tasks = TaskService.tasks
        const rows = []
        for (let row = 0; row < tasks.count; ++row) {
            for (const { index, uuid, title, app } of TaskService.windowsAt(row)) {
                if (!title) continue

                rows.push({
                    index,
                    result: {
                        id: "window:" + uuid,
                        kind: "window",
                        title,
                        subtitle: app === title ? "" : app,
                        icon: tasks.data(index, Qt.DecorationRole) || "preferences-system-windows"
                    }
                })
            }
        }
        return rows
    }

    function refreshWindows() {
        windows = spotlightQuery === "" ? [] : windowRows().map(row => row.result)
    }

    onSpotlightQueryChanged: if (spotlightQuery === "" || windows.length === 0) Qt.callLater(refreshWindows)

    Connections {
        target: TaskService.tasks
        enabled: search.spotlightQuery !== ""
        function onDataChanged(first, last, roles) {
            if (!roles.length || roles.some(role => search.windowRoles.includes(role)))
                Qt.callLater(search.refreshWindows)
        }
        function onRowsInserted() { Qt.callLater(search.refreshWindows) }
        function onRowsRemoved() { Qt.callLater(search.refreshWindows) }
        function onRowsMoved() { Qt.callLater(search.refreshWindows) }
        function onModelReset() { Qt.callLater(search.refreshWindows) }
        function onLayoutChanged() { Qt.callLater(search.refreshWindows) }
    }

    function revealFile(fileUrl: string): bool {
        if (!fileUrl) return false
        const localPath = decodeURIComponent(fileUrl.replace(/^file:\/\//, ""))
        if (!localPath) return false
        ApplicationLauncher.run("dolphin", ["--select", localPath])
        return true
    }

    function activate(result): bool {
        switch (result?.kind) {
        case "application":
            return ApplicationLauncher.launch(result.desktopId)
        case "window": {
            const window = windowRows().find(row => row.result.id === result.id)
            if (!window) return false
            TaskService.tasks.requestActivate(window.index)
            return true
        }
        case "file":
            return files.openFile(result.id)
        case "calculation":
            Quickshell.clipboardText = result.title
            return true
        case "clipboard":
            ClipboardService.select(result.fullText || result.title)
            return true
        case "setting":
            SystemStatus.settings(result.kcm)
            return true
        case "command":
            switch (result.action) {
            case "sleep": session.suspend(); return true
            case "lock": session.lock(); return true
            case "restart": session.requestReboot(SessionManagement.ForcePrompt); return true
            case "shutdown": session.requestShutdown(SessionManagement.ForcePrompt); return true
            case "logout": session.requestLogout(SessionManagement.ForcePrompt); return true
            case "about": search.aboutRequested(); return true
            case "forceQuit": search.forceQuitRequested(); return true
            case "toggleDnd": NotificationService.toggleQuiet(); return true
            case "toggleNightLight": HardwareControls.setNightLight(!HardwareControls.nightLightEnabled); return true
            default: return false
            }
        }
        return false
    }
}
