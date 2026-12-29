import QtQuick
import QtQuick.Controls.Basic as Controls
import Quickshell
import Quickshell.Wayland
import org.kde.kirigami as Kirigami
import qs.design
import qs.i18n
import qs.services

ShellWindow {
    id: spotlight
    signal aboutRequested(ShellScreen targetScreen)
    signal forceQuitRequested(ShellScreen targetScreen)
    property ShellScreen targetScreen
    property string mode: "search"
    readonly property bool applicationsOnly: mode === "apps"
    readonly property bool clipboardMode: mode === "clipboard"
    readonly property bool searching: search.text.trim().length > 0
    readonly property bool browsing: applicationsOnly && !searching
    readonly property bool showingList: clipboardMode || searching
    property point lastPointer
    property bool pointerSeen: false
    property bool selectionMoved: false
    property bool windowActivated: false
    readonly property bool windowActive: sheet.Window.window?.active ?? false
    // The sheet resizes with the results, but not on the reset that happens as it opens.
    property bool animateSheet: false

    visible: false
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    layer: WlrLayer.Overlay
    namespace: "sequoia-spotlight"
    keyboardFocus: WlrKeyboardFocus.Exclusive
    BackgroundEffect.blurRegion: sheet.blurRegion

    function openOn(target: ShellScreen, requestedMode: string) {
        if (!ScreenService.connectedScreens.includes(target)) return
        if (visible && targetScreen !== target) close()
        targetScreen = target
        screen = target
        mode = requestedMode
        if (visible) reset()
        else visible = true
    }

    function close() {
        pinMenu.close()
        visible = false
        targetScreen = null
    }

    function reset() {
        pointerSeen = false
        pinMenu.close()
        finder.selectedCategory = "all"
        if (clipboardMode) ClipboardService.refresh()
        search.clear()
        resetResults()
        search.forceActiveFocus()
    }

    function showMode(nextMode: string) {
        mode = nextMode
        if (nextMode === "clipboard") ClipboardService.refresh()
        resetResults()
        search.forceActiveFocus()
    }

    function categoryLabel(id: string): string {
        switch (id) {
        case "all": return I18n.strings.categoryAll
        case "internet": return I18n.strings.categoryInternet
        case "development": return I18n.strings.categoryDevelopment
        case "media": return I18n.strings.categoryMedia
        case "graphics": return I18n.strings.categoryGraphics
        case "office": return I18n.strings.categoryOffice
        case "games": return I18n.strings.categoryGames
        case "system": return I18n.strings.categorySystem
        case "utilities": return I18n.strings.categoryUtilities
        default: return id
        }
    }

    // Enter works at once in both modes: the first entry is selected.
    function resetResults() {
        selectionMoved = false
        apps.currentIndex = apps.count > 0 ? 0 : -1
        apps.positionViewAtBeginning()
        results.currentIndex = results.count > 0 ? 0 : -1
        results.positionViewAtBeginning()
    }

    function pageStep(): int {
        return browsing ? sheet.appColumns * Math.max(1, Math.floor(apps.height / sheet.appCellHeight))
            : Math.max(1, Math.floor(results.height / sheet.resultRowHeight))
    }

    function selectByPointer(view: Item, index: int, scenePosition: point) {
        const moved = scenePosition.x !== lastPointer.x || scenePosition.y !== lastPointer.y
        lastPointer = scenePosition
        // The first position is only the pointer resting where the window appeared.
        if (moved && pointerSeen) {
            selectionMoved = true
            view.currentIndex = index
        }
        pointerSeen = true
    }

    function selectEdge(last: bool) {
        const view = browsing ? apps : results
        if (!view.count) return
        selectionMoved = true
        view.currentIndex = last ? view.count - 1 : 0
        view.positionViewAtIndex(view.currentIndex, browsing ? GridView.Contain : ListView.Contain)
    }

    function moveSelection(step: int) {
        const view = browsing ? apps : results
        if (!view.count) return
        selectionMoved = true
        const index = view.currentIndex < 0 ? 0 : view.currentIndex + step
        view.currentIndex = Math.max(0, Math.min(view.count - 1, index))
        view.positionViewAtIndex(view.currentIndex, browsing ? GridView.Contain : ListView.Contain)
    }

    function activate(entry: var) {
        if (!entry) return
        const entries = browsing ? finder.filteredApplications : finder.results
        const current = entries.find(result => result.id === entry.id)
        if (current && finder.activate(current)) close()
    }

    function showPinMenu(entry: var, position: point) {
        if (!entry?.desktopId && !entry?.fileUrl) return
        pinMenu.desktopId = entry.desktopId || ""
        pinMenu.fileUrl = entry.fileUrl || ""
        pinMenu.fileEntry = entry.fileUrl ? entry : null
        pinMenu.popup(sheet, position.x, position.y)
    }

    onVisibleChanged: {
        animateSheet = false
        windowActivated = false
        if (!visible) return
        reset()
        Qt.callLater(() => spotlight.animateSheet = spotlight.visible)
    }
    onWindowActiveChanged: {
        if (windowActive) windowActivated = true
        else if (visible && windowActivated && !pinMenu.visible) {
            // Defer hiding so changing visible doesn't re-enter the windowActive binding.
            Qt.callLater(() => {
                if (spotlight.visible && spotlight.windowActivated && !spotlight.windowActive && !pinMenu.visible)
                    spotlight.close()
            })
        }
    }

    Connections {
        target: ScreenService
        function onConnectedScreensChanged() {
            if (spotlight.visible && !ScreenService.connectedScreens.includes(spotlight.targetScreen))
                spotlight.close()
        }
    }

    SpotlightSearch {
        id: finder
        query: search.text
        active: spotlight.visible
        mode: spotlight.mode
        onAboutRequested: spotlight.aboutRequested(spotlight.targetScreen)
        onForceQuitRequested: spotlight.forceQuitRequested(spotlight.targetScreen)
    }


    MouseArea {
        anchors.fill: parent
        onClicked: spotlight.close()
    }

    GlassSurface {
        id: sheet
        clip: true
        readonly property real viewportWidth: spotlight.width > 0 ? spotlight.width : (spotlight.targetScreen?.width ?? 656)
        readonly property real viewportHeight: spotlight.height > 0 ? spotlight.height : (spotlight.targetScreen?.height ?? 720)
        // Escape and navigation stay available even after Tab moves focus to mode buttons or after pinMenu closes.
        Keys.onEscapePressed: event => {
            event.accepted = !pinMenu.visible && !search.inputMethodComposing
            if (event.accepted) spotlight.close()
        }
        Keys.onPressed: event => {
            if (search.inputMethodComposing || pinMenu.visible) return
            switch (event.key) {
            case Qt.Key_Up:
                spotlight.moveSelection(spotlight.browsing ? -sheet.appColumns : -1)
                break
            case Qt.Key_Down:
                spotlight.moveSelection(spotlight.browsing ? sheet.appColumns : 1)
                break
            case Qt.Key_PageUp:
            case Qt.Key_PageDown:
                spotlight.moveSelection(event.key === Qt.Key_PageUp ? -spotlight.pageStep() : spotlight.pageStep())
                break
            case Qt.Key_Home:
            case Qt.Key_End:
                if (search.activeFocus && search.text.length > 0) return
                spotlight.selectEdge(event.key === Qt.Key_End)
                break
            case Qt.Key_Left:
            case Qt.Key_Right:
                if (!spotlight.browsing || (search.activeFocus && search.text.length > 0)) return
                spotlight.moveSelection(event.key === Qt.Key_Left ? -1 : 1)
                break
            case Qt.Key_Menu:
            case Qt.Key_F10: {
                if (event.key === Qt.Key_F10 && !(event.modifiers & Qt.ShiftModifier)) return
                const current = (spotlight.browsing ? apps : results).currentItem
                if (current) spotlight.showPinMenu(current.modelData, current.mapToItem(sheet, current.width / 2, current.height / 2))
                break
            }
            default:
                return
            }
            event.accepted = true
        }
        windowOrigin: Qt.point(x, y)
        readonly property int inset: 14
        readonly property int appColumns: Math.max(1, Math.floor((width - 2 * inset) / 92))
        readonly property int appCellHeight: 82
        readonly property int resultRowHeight: 47
        readonly property bool showCategories: spotlight.browsing && finder.availableCategories.length > 1
        readonly property int headerHeight: (showCategories ? categoryBar.y + categoryBar.height : modes.y + modes.height) + 8
        readonly property int maxBodyHeight: 4 * appCellHeight
        readonly property int emptyBodyHeight: 88
        // Size the sheet from the data before either view lays out its delegates.
        readonly property int bodyHeight: {
            if (spotlight.browsing) {
                const rows = Math.ceil(finder.filteredApplications.length / appColumns)
                return Math.max(emptyBodyHeight, Math.min(maxBodyHeight, rows * appCellHeight))
            }
            if (!spotlight.showingList) return 0
            const count = finder.results.length
            return count ? Math.min(maxBodyHeight, count * resultRowHeight) : emptyBodyHeight
        }
        width: Math.min(600, Math.max(1, viewportWidth - 32))
        height: Math.min(Math.max(1, viewportHeight - y - 16), headerHeight + bodyHeight + (bodyHeight > 0 ? 10 : 0))
        y: Math.max(16, Math.round((viewportHeight - headerHeight - maxBodyHeight - 10) / 2))
        anchors.horizontalCenter: parent.horizontalCenter
        Behavior on height {
            enabled: spotlight.animateSheet
            NumberAnimation { duration: Theme.motion.quick; easing.type: Easing.OutCubic }
        }
        MouseArea { anchors.fill: parent }

        ShellTextField {
            id: search
            variant: ShellTextField.Search
            objectName: "spotlightSearch"
            readonly property var topResult: spotlight.searching && finder.results.length > 0 ? finder.results[0] : null
            readonly property string completionSuffix: {
                if (!topResult || !text || text.includes("\n")) return ""
                const title = String(topResult.title || "")
                if (title.toLocaleLowerCase().startsWith(text.toLocaleLowerCase()) && title.length > text.length)
                    return title.slice(text.length)
                return ""
            }
            anchors {
                left: parent.left; right: parent.right; top: parent.top
                leftMargin: sheet.inset; rightMargin: sheet.inset
            }
            height: 52
            leftPadding: 31
            rightPadding: topMatchIcon.visible ? 42 : 4
            verticalAlignment: TextInput.AlignVCenter
            placeholderText: spotlight.applicationsOnly ? I18n.strings.searchApplications
                : spotlight.clipboardMode ? I18n.strings.searchClipboard
                : I18n.strings.spotlightPlaceholder
            Accessible.name: placeholderText
            onTextChanged: Qt.callLater(spotlight.resetResults)
            onAccepted: spotlight.activate((spotlight.browsing ? apps : results).currentItem?.modelData)
            Keys.onReturnPressed: event => {
                if ((event.modifiers & Qt.ShiftModifier) && !spotlight.browsing) {
                    const item = results.currentItem?.modelData
                    if (item?.fileUrl && finder.revealFile(item.fileUrl)) {
                        spotlight.close()
                        event.accepted = true
                        return
                    }
                }
                event.accepted = false
            }
            Keys.onEnterPressed: event => {
                if ((event.modifiers & Qt.ShiftModifier) && !spotlight.browsing) {
                    const item = results.currentItem?.modelData
                    if (item?.fileUrl && finder.revealFile(item.fileUrl)) {
                        spotlight.close()
                        event.accepted = true
                        return
                    }
                }
                event.accepted = false
            }
            // Keys instead of a Shortcut: an input method that is composing keeps its Escape.
            Keys.onEscapePressed: event => {
                event.accepted = !inputMethodComposing && !pinMenu.visible
                if (event.accepted) spotlight.close()
            }

            StatusSymbol {
                symbol: "search"
                x: 4
                scale: 1.25
                anchors.verticalCenter: parent.verticalCenter
            }

            TextMetrics {
                id: queryMetrics
                font: search.font
                text: search.text
            }

            ShellText {
                visible: search.completionSuffix.length > 0 && !search.inputMethodComposing
                x: search.leftPadding + queryMetrics.advanceWidth
                width: Math.max(0, search.width - x - search.rightPadding)
                anchors.verticalCenter: parent.verticalCenter
                text: search.completionSuffix
                font: search.font
                color: Theme.palette.text.tertiaryLabel
                elide: Text.ElideRight
            }

            Kirigami.Icon {
                id: topMatchIcon
                visible: !!search.topResult?.icon
                anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
                width: 28
                height: 28
                source: search.topResult?.icon || ""
                fallback: "application-x-executable"
            }
        }

        ShellSeparator {
            id: divider
            anchors { left: parent.left; right: parent.right; top: search.bottom }
        }

        Row {
            id: modes
            anchors { left: search.left; top: divider.bottom; topMargin: 6 }
            spacing: 4
            Controls.ButtonGroup { id: modeGroup }

            Repeater {
                model: [
                    { mode: "search", text: I18n.strings.search },
                    { mode: "apps", text: I18n.strings.applications },
                    { mode: "clipboard", text: I18n.strings.spotlightClipboard }
                ]
                delegate: ShellButton {
                    id: modeButton
                    required property var modelData
                    objectName: "spotlightMode-" + modelData.mode
                    text: modelData.text
                    checkable: true
                    checked: spotlight.mode === modelData.mode
                    Controls.ButtonGroup.group: modeGroup
                    focusPolicy: Qt.TabFocus
                    onClicked: spotlight.showMode(modelData.mode)
                    Keys.onEscapePressed: if (!pinMenu.visible) spotlight.close()
                    leftPadding: 11
                    rightPadding: 11
                    height: 24
                    font: Theme.fontOf(Theme.type.supporting, Theme.type.weight.medium)
                    fill: checked ? Theme.palette.selection.inactiveBackground : "transparent"
                }
            }
        }

        CapsuleButton {
            visible: spotlight.clipboardMode && ClipboardService.items.length > 0
            anchors { right: search.right; verticalCenter: modes.verticalCenter }
            text: I18n.strings.clearClipboardHistory
            onClicked: ClipboardService.clear()
        }

        Flickable {
            id: categoryBar
            visible: sheet.showCategories
            anchors { left: search.left; right: search.right; top: modes.bottom; topMargin: 6 }
            height: visible ? 24 : 0
            contentWidth: categoryRow.implicitWidth
            contentHeight: height
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            Row {
                id: categoryRow
                spacing: 4
                Repeater {
                    model: finder.availableCategories
                    delegate: ShellButton {
                        required property string modelData
                        text: spotlight.categoryLabel(modelData)
                        checkable: true
                        checked: finder.selectedCategory === modelData
                        focusPolicy: Qt.NoFocus
                        leftPadding: 9
                        rightPadding: 9
                        height: 22
                        font: Theme.fontOf(Theme.type.caption, Theme.type.weight.medium)
                        fill: checked ? Theme.palette.control.accentFill : "transparent"
                        onClicked: {
                            finder.selectedCategory = modelData
                            spotlight.resetResults()
                            search.forceActiveFocus()
                        }
                    }
                }
            }
        }

        ShellGridView {
            id: apps
            objectName: "spotlightApps"
            readonly property SpotlightEntry tooltipEntry: {
                if (!spotlight.visible || !visible || moving || pinMenu.visible || !appHover.hovered)
                    return null
                // GridView places its hover handler on the scrolling content item.
                const position = appHover.point.position
                if (position.y < contentY || position.y >= contentY + height)
                    return null
                const tile = itemAt(position.x, position.y)
                return tile?.titleTruncated ? tile : null
            }
            anchors { left: search.left; right: search.right; top: parent.top; bottom: parent.bottom; topMargin: sheet.headerHeight; bottomMargin: 10 }
            visible: spotlight.browsing
            clip: true
            cellWidth: Math.floor(width / sheet.appColumns)
            cellHeight: sheet.appCellHeight
            boundsBehavior: Flickable.StopAtBounds
            keyNavigationEnabled: false
            currentIndex: -1
            model: ScriptModel {
                objectProp: "id"
                values: spotlight.visible && spotlight.browsing ? finder.filteredApplications : []
            }
            onCountChanged: if (count > 0 && currentIndex < 0) currentIndex = 0
            HoverHandler { id: appHover }
            delegate: SpotlightEntry {
                id: tile
                width: apps.cellWidth - 4
                height: apps.cellHeight - 4
                asTile: true
                selected: GridView.isCurrentItem
                onPointerMoved: scenePosition => spotlight.selectByPointer(apps, index, scenePosition)
                onClicked: spotlight.activate(modelData)
                onPinRequested: point => spotlight.showPinMenu(modelData, tile.mapToItem(sheet, point))
            }
        }

        ShellListView {
            id: results
            objectName: "spotlightResults"
            anchors.fill: apps
            visible: spotlight.showingList
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            keyNavigationEnabled: false
            model: ScriptModel {
                objectProp: "id"
                values: spotlight.visible && spotlight.showingList ? finder.results : []
                onValuesChanged: {
                    if (!spotlight.selectionMoved && results.count > 0) {
                        results.currentIndex = 0
                        results.positionViewAtBeginning()
                    }
                }
            }
            onCountChanged: if (count > 0 && (!spotlight.selectionMoved || currentIndex < 0)) currentIndex = 0
            delegate: SpotlightEntry {
                id: result
                width: results.width - 7
                height: sheet.resultRowHeight
                selected: ListView.isCurrentItem
                onPointerMoved: scenePosition => spotlight.selectByPointer(results, index, scenePosition)
                onClicked: spotlight.activate(modelData)
                onPinRequested: point => spotlight.showPinMenu(modelData, result.mapToItem(sheet, point))
            }
        }

        ShellText {
            anchors.centerIn: apps
            visible: (spotlight.browsing && apps.count === 0) || (spotlight.showingList && results.count === 0)
            text: spotlight.browsing ? I18n.strings.spotlightNoApplications
                : spotlight.clipboardMode ? (ClipboardService.available ? I18n.strings.clipboardEmpty : I18n.strings.clipboardUnavailable)
                : finder.searching ? I18n.strings.spotlightSearching
                : !finder.fileIndexingDisabled || spotlight.applicationsOnly ? I18n.strings.noResults
                : I18n.strings.spotlightFilesUnavailable
            color: Theme.palette.text.secondaryLabel
        }

        ShellMenu {
            id: pinMenu
            property string desktopId
            property string fileUrl
            property var fileEntry: null
            readonly property string pinnedUrl: desktopId ? (TaskService.launcherFor(desktopId) || "") : ""
            popupType: Controls.Popup.Item
            blurred: false
            onClosed: if (spotlight.visible) search.forceActiveFocus()
            ShellMenuItem {
                visible: pinMenu.desktopId !== ""
                height: visible ? implicitHeight : 0
                text: pinMenu.pinnedUrl !== "" ? I18n.strings.unpin : I18n.strings.pin
                onTriggered: {
                    if (pinMenu.pinnedUrl !== "")
                        TaskService.tasks.requestRemoveLauncher(pinMenu.pinnedUrl)
                    else
                        TaskService.pin(pinMenu.desktopId)
                }
            }
            ShellMenuItem {
                visible: pinMenu.fileUrl !== ""
                height: visible ? implicitHeight : 0
                text: I18n.strings.showInDolphin
                onTriggered: {
                    if (finder.revealFile(pinMenu.fileUrl)) spotlight.close()
                }
            }
            ShellMenuItem {
                visible: pinMenu.fileUrl !== "" && !!pinMenu.fileEntry
                height: visible ? implicitHeight : 0
                text: I18n.strings.openFile
                onTriggered: spotlight.activate(pinMenu.fileEntry)
            }
        }
    }

    Tooltip {
        readonly property SpotlightEntry tile: apps.tooltipEntry
        readonly property real gridTop: sheet.y + apps.y
        readonly property real visibleTop: Math.max(gridTop, gridTop + (tile?.y ?? 0) - apps.contentY)
        readonly property real visibleBottom: Math.min(gridTop + apps.height, gridTop + (tile ? tile.y + tile.height : 0) - apps.contentY)
        readonly property int gap: 3

        subject: tile
        delay: Theme.delay.spotlightHint
        title: tile?.text ?? ""
        anchorX: sheet.x + apps.x + (tile ? tile.x + tile.width / 2 : 0) - apps.contentX
        arrowUp: visibleTop < height + gap
        y: Math.round(Math.max(0, Math.min(spotlight.height - height,
            arrowUp ? visibleBottom + gap : visibleTop - height - gap)))
    }
}
