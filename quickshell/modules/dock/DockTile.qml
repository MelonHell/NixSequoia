import QtQuick
import qs.design
import QtQuick.Effects
import Quickshell
import org.kde.kirigami as Kirigami
import qs.services
import qs.settings

Item {
    id: tile
    required property var dock
    required property string title
    required property var icon
    property bool running: false
    property bool active: false
    property int windowCount: running ? 1 : 0
    property bool urgent: false
    property bool launching: false
    property int attentionBounces: 0
    property int badge: 0
    property real progress: -1
    property Component artwork
    property bool separatorAfter: false
    property bool previewAvailable: false
    property bool cyclesOnWheel: false
    property bool acceptsFileDrops: false
    property bool reorderable: false
    property real dragShift: 0
    property bool dragHidden: false
    property DockMenu menu
    property DockPopup preview
    property LazyLoader lazyMenu
    property LazyLoader lazyPreview
    signal activated(int button, int modifiers)
    signal scrolled(int direction)
    signal dragStarted(real localX, real localY)
    signal dragMoved(real localX, real localY)
    signal dragCancelled()
    signal reordered(real localX, real localY)
    signal filesDropped(var urls)

    readonly property bool hovered: mouse.containsMouse
    readonly property bool dragging: mouse.dragging
    readonly property int interactiveWidth: iconHeight + dock.metrics.spacing
    readonly property bool tooltipAvailable: visible && hovered && !mouse.pressed && !mouse.dragging
        && dock.dragSourceIndex < 0
        && title.trim().length > 0 && mouse.mouseX < interactiveWidth
        && !(menu?.visible ?? false) && !(preview?.visible ?? false)
    readonly property point tooltipAnchor: Qt.point(glyph.x + glyph.width / 2, 0)
    readonly property alias popupAnchor: popupAnchorItem
    readonly property int iconHeight: Math.round(dock.metrics.baseSize * dock.scaleFor(tile))

    Item {
        id: popupAnchorItem
        x: Math.round(tile.tooltipAnchor.x)
        y: Math.round(tile.tooltipAnchor.y - 14)
        width: 1
        height: 1
    }
    width: interactiveWidth + (separatorAfter ? dock.metrics.sectionWidth : 0)
    height: iconHeight + dock.metrics.artworkBottomInset
    anchors.bottom: parent.bottom
    transform: Translate {
        x: tile.dragShift
        Behavior on x {
            enabled: tile.dock.dragSourceIndex >= 0
            NumberAnimation { duration: Theme.motion.instant; easing.type: Easing.OutCubic }
        }
    }
    Accessible.role: Accessible.Button
    Accessible.name: title
    Accessible.onPressAction: activated(Qt.LeftButton, Qt.NoModifier)
    activeFocusOnTab: true
    Keys.onReturnPressed: activated(Qt.LeftButton, Qt.NoModifier)
    Keys.onEnterPressed: activated(Qt.LeftButton, Qt.NoModifier)
    Keys.onSpacePressed: activated(Qt.LeftButton, Qt.NoModifier)
    Keys.onMenuPressed: event => showMenu(event.modifiers)

    function showMenu(modifiers) {
        dock.closePreviews(tile)
        if (preview) preview.close()
        if (lazyMenu) lazyMenu.active = true
        if (menu) menu.popupForTile(tile, modifiers)
    }

    function cancelPreviewDelay(): void {}

    function ensurePreview(): DockPopup {
        if (lazyPreview) lazyPreview.active = true
        return preview
    }

    Timer {
        id: launchLimit
        interval: Theme.delay.launchBounce
    }
    onLaunchingChanged: {
        if (launching) {
            launchLimit.restart()
            launchAnimation()
        } else {
            launchLimit.stop()
        }
    }
    onUrgentChanged: if (urgent) {
        attentionBounces = 3
        launchAnimation()
    }
    Component.onCompleted: {
        if (launching && !launchLimit.running) launchLimit.start()
        if (urgent) attentionBounces = 3
        if (launching || urgent) launchAnimation()
    }

    Kirigami.Icon {
        id: glyph
        x: dock.metrics.spacing / 2
        y: -bounceOffset
        width: tile.iconHeight
        height: width
        source: tile.artwork ? "" : tile.icon
        roundToIconSize: false
        Loader { anchors.fill: parent; sourceComponent: tile.artwork }
        animated: false
        opacity: tile.dragHidden ? 0 : (tile.menu?.visible ?? false) ? 0.65 : 1
        Behavior on opacity { NumberAnimation { duration: Theme.motion.instant } }
        property real bounceOffset: 0
        SequentialAnimation on bounceOffset {
            id: bounce
            running: false
            NumberAnimation { to: 12; duration: Theme.motion.standard; easing.type: Easing.OutQuad }
            NumberAnimation { to: 0; duration: Theme.motion.slow; easing.type: Easing.OutBounce }
            onFinished: {
                if (tile.attentionBounces > 0) tile.attentionBounces--
                if (launchLimit.running || tile.attentionBounces > 0) tile.launchAnimation()
            }
        }
        RectangularShadow {
            anchors.fill: badgeBubble
            visible: badgeBubble.visible
            radius: badgeBubble.radius
            color: Theme.materials.dock.badgeShadow
            offset.y: 1
            blur: 1.5
        }
        Rectangle {
            id: badgeBubble
            visible: tile.badge > 0 && !tile.dragHidden
            anchors { right: parent.right; top: parent.top; topMargin: 1.5 }
            radius: height / 2
            width: Math.max(height, label.implicitWidth + 8)
            height: 18
            color: Theme.palette.system.red
            Text { id: label; anchors.centerIn: parent; color: Theme.palette.selection.foreground; font.pixelSize: Theme.type.badge; font.weight: Theme.type.weight.medium; text: tile.badge > 99 ? "99+" : String(tile.badge) }
        }
    }
    Rectangle {
        anchors { horizontalCenter: glyph.horizontalCenter; bottom: glyph.bottom; bottomMargin: 2 }
        width: glyph.width * 0.7; height: 5; radius: Theme.radius.tiny
        visible: tile.progress >= 0 && !tile.dragHidden
        color: Theme.palette.control.track
        Rectangle { width: parent.width * Math.min(1, tile.progress); height: parent.height; radius: Theme.radius.tiny; color: Theme.palette.control.accent }
    }
    DockSeparator {
        visible: tile.separatorAfter
        shelfHeight: dock.metrics.shelfHeight
        anchors { right: parent.right; rightMargin: (dock.metrics.sectionWidth - width) / 2 }
        y: tile.height - shelfHeight + topInset
    }
    function launchAnimation() {
        if (!bounce.running) bounce.start()
    }

    // GNOME-style multi-dot window count indicator (1..4 dots), brighter when focused.
    Row {
        anchors.horizontalCenter: glyph.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: dock.metrics.indicatorBottomInset
        spacing: 3
        visible: !tile.dragHidden && tile.windowCount > 0

        Repeater {
            model: Math.min(4, Math.max(0, tile.windowCount))
            Rectangle {
                width: 4
                height: 4
                radius: Theme.radius.tiny
                color: tile.active ? Theme.palette.text.label : Theme.materials.dock.runningIndicator
            }
        }
    }
    Rectangle {
        anchors.fill: parent
        radius: Theme.radius.field
        color: "transparent"
        border.width: parent.activeFocus ? 2 : 0
        border.color: tile.palette.highlight
    }
    DockHold { dock: tile.dock; active: mouse.dragging }
    MouseArea {
        id: mouse
        anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
        width: tile.interactiveWidth
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        preventStealing: tile.reorderable && !tile.dock.overflowing
        property real startX: 0
        property real startY: 0
        property bool dragging: false
        property int wheelDelta: 0
        property bool pixelWheel: false
        onPressed: event => {
            if (event.button === Qt.RightButton) dock.rememberPointerFocus()
            const p = mapToItem(dock.contentItem, event.x, event.y)
            startX = p.x
            startY = p.y
            dragging = false
        }
        onPositionChanged: event => {
            if (tile.reorderable && (pressedButtons & Qt.LeftButton)) {
                const p = mapToItem(dock.contentItem, event.x, event.y)
                if (!dragging && Math.hypot(p.x - startX, p.y - startY) >= Qt.styleHints.startDragDistance) {
                    dragging = true
                    dock.closePreviews(null)
                    tile.dragStarted(p.x, p.y)
                }
                if (dragging) tile.dragMoved(p.x, p.y)
            }
        }
        onReleased: event => {
            if (event.button === Qt.RightButton) {
                tile.showMenu(event.modifiers)
            } else if (dragging) {
                const p = mapToItem(dock.contentItem, event.x, event.y)
                dragging = false
                tile.reordered(p.x, p.y)
            } else if (containsMouse) {
                tile.activated(event.button, event.modifiers)
            }
        }
        onCanceled: {
            if (dragging) {
                dragging = false
                tile.dragCancelled()
            }
        }
        onWheel: event => {
            const pixels = !!(event.pixelDelta.x || event.pixelDelta.y)
            const delta = pixels ? event.pixelDelta : event.angleDelta
            event.accepted = tile.cyclesOnWheel && Math.abs(delta.y) > Math.abs(delta.x)
            if (!event.accepted) return
            if (pixelWheel !== pixels) wheelDelta = 0
            pixelWheel = pixels
            wheelIdle.restart()
            wheelDelta += delta.y
            const threshold = pixels ? 48 : 120
            const steps = Math.trunc(wheelDelta / threshold)
            wheelDelta -= steps * threshold
            for (let i = 0; i < Math.abs(steps); ++i) tile.scrolled(steps > 0 ? -1 : 1)
        }
    }
    Timer { id: wheelIdle; interval: Theme.delay.wheelIdle; onTriggered: mouse.wheelDelta = 0 }
    // A tile's DropArea takes the drag from the dock's own, so the tile must keep the dock revealed itself.
    DockHold { dock: tile.dock; active: fileDrop.containsDrag; fileDrag: true }
    DropArea {
        id: fileDrop
        enabled: tile.acceptsFileDrops
        anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
        width: tile.interactiveWidth
        onEntered: event => { event.accepted = event.hasUrls }
        onDropped: event => {
            if (event.hasUrls) {
                tile.filesDropped(event.urls)
                event.acceptProposedAction()
            }
        }
    }
}
