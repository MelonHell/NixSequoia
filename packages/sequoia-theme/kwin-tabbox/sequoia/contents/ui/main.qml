import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kwin as KWin
import org.kde.plasma.core as PlasmaCore

KWin.TabBoxSwitcher {
    id: tabBox

    currentIndex: (instantiator.object as SwitcherDialog)?.currentIndex ?? currentIndex

    Instantiator {
        id: instantiator
        active: tabBox.visible
        delegate: SwitcherDialog {}
    }

    component SwitcherDialog: PlasmaCore.Dialog {
        id: dialog
        property alias currentIndex: list.currentIndex
        location: PlasmaCore.Types.Floating
        visible: tabBox.visible
        flags: Qt.ToolTip | Qt.X11BypassWindowManagerHint
        x: Math.round(tabBox.screenGeometry.x + (tabBox.screenGeometry.width - width) / 2)
        y: Math.round(tabBox.screenGeometry.y + (tabBox.screenGeometry.height - height) / 2)

        mainItem: Item {
            id: rootItem

            // Map KWin window internalId -> desktopFileName (or resourceName/Class) so we resolve
            // icons from the active Sequoia icon theme instead of raw xdg-toplevel-icon-v1 pixmaps
            // pushed by apps like AyuGram, Minecraft, PrismLauncher, and Bitwarden.
            property var windowIconMap: ({})

            function refreshWindowIcons() {
                const map = {}
                try {
                    const wins = KWin.Workspace.stackingOrder ?? KWin.Workspace.windows
                    if (wins) {
                        for (let i = 0; i < wins.length; i++) {
                            const w = wins[i]
                            if (!w) continue
                            const id = String(w.internalId || "")
                            if (!id) continue
                            const df = String(w.desktopFileName || "").replace(/\.desktop$/, "")
                            const rn = String(w.resourceName || "")
                            const rc = String(w.resourceClass || "").toLowerCase()
                            const name = df || rn || rc
                            if (name) map[id] = name
                        }
                    }
                } catch (_e) {
                }
                windowIconMap = map
            }

            Component.onCompleted: refreshWindowIcons()

            readonly property int itemCount: tabBox.model ? tabBox.model.rowCount() : 0
            readonly property int maxBarWidth: Math.max(320, Math.floor(tabBox.screenGeometry.width * 0.86))
            readonly property int baseTileSize: 100
            readonly property int minTileSize: 64
            readonly property int tileSpacing: 8
            readonly property int padX: 16
            readonly property int padTop: 14
            readonly property int padBottom: 12
            readonly property int labelHeight: 22

            // Shrink tiles slightly like macOS Cmd+Tab when many windows are open so everything stays on one row.
            readonly property int tileSize: {
                if (itemCount <= 1) return baseTileSize
                const avail = maxBarWidth - padX * 2 - Math.max(0, itemCount - 1) * tileSpacing
                return Math.max(minTileSize, Math.min(baseTileSize, Math.floor(avail / itemCount)))
            }
            readonly property int iconSize: Math.round(tileSize * 0.76)
            readonly property int contentRowWidth: itemCount > 0
                ? itemCount * tileSize + (itemCount - 1) * tileSpacing
                : baseTileSize

            implicitWidth: Math.min(maxBarWidth, contentRowWidth + padX * 2)
            implicitHeight: padTop + tileSize + 8 + labelHeight + padBottom
            width: implicitWidth
            height: implicitHeight

            ListView {
                id: list
                x: rootItem.padX
                y: rootItem.padTop
                width: rootItem.width - rootItem.padX * 2
                height: rootItem.tileSize
                orientation: ListView.Horizontal
                spacing: rootItem.tileSpacing
                clip: true
                focus: true
                currentIndex: tabBox.currentIndex
                keyNavigationWraps: true
                highlightMoveDuration: 0
                highlightRangeMode: ListView.ApplyRange
                preferredHighlightBegin: width * 0.15
                preferredHighlightEnd: width * 0.85
                boundsBehavior: Flickable.StopAtBounds
                model: tabBox.model

                delegate: Item {
                    id: tile
                    required property int index
                    required property var model
                    readonly property bool selected: index === list.currentIndex
                    readonly property string caption: model.caption || ""
                    readonly property string themedIconName: rootItem.windowIconMap[String(model.windowId || "")] ?? ""

                    width: rootItem.tileSize
                    height: rootItem.tileSize

                    // macOS Sequoia translucent selection squircle behind active icon
                    Rectangle {
                        anchors.fill: parent
                        radius: Math.round(rootItem.tileSize * 0.2)
                        color: tile.selected ? "#30ffffff" : (hoverArea.containsMouse ? "#18ffffff" : "transparent")
                        border.width: tile.selected ? 1 : 0
                        border.color: "#44ffffff"
                    }

                    Kirigami.Icon {
                        id: themedIcon
                        anchors.centerIn: parent
                        width: rootItem.iconSize
                        height: rootItem.iconSize
                        source: tile.themedIconName
                        fallback: ""
                        visible: tile.themedIconName.length > 0 && valid
                        roundToIconSize: false
                        animated: false
                    }

                    Kirigami.Icon {
                        anchors.centerIn: parent
                        width: rootItem.iconSize
                        height: rootItem.iconSize
                        source: tile.model.icon
                        visible: !themedIcon.visible
                        roundToIconSize: false
                        animated: false
                    }

                    MouseArea {
                        id: hoverArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (tile.index === list.currentIndex) {
                                tabBox.model.activate(tile.index)
                            } else {
                                list.currentIndex = tile.index
                            }
                        }
                        onDoubleClicked: tabBox.model.activate(tile.index)
                    }
                }
            }

            // Centered bold caption below icons (matching macOS Sequoia Cmd+Tab)
            Text {
                id: captionLabel
                anchors {
                    left: parent.left
                    right: parent.right
                    bottom: parent.bottom
                    leftMargin: rootItem.padX
                    rightMargin: rootItem.padX
                    bottomMargin: rootItem.padBottom
                }
                height: rootItem.labelHeight
                text: list.currentItem ? list.currentItem.caption : ""
                textFormat: Text.PlainText
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideMiddle
                color: Kirigami.Theme.textColor
                font.family: "SF Pro Text"
                font.pixelSize: 13
                font.weight: Font.DemiBold
            }

            Connections {
                target: tabBox
                function onCurrentIndexChanged() {
                    list.currentIndex = tabBox.currentIndex
                }
            }

            Keys.onPressed: event => {
                if (event.key === Qt.Key_Left || event.key === Qt.Key_Up) {
                    list.decrementCurrentIndex()
                    event.accepted = true
                } else if (event.key === Qt.Key_Right || event.key === Qt.Key_Down) {
                    list.incrementCurrentIndex()
                    event.accepted = true
                }
            }
        }

        onSceneGraphError: () => {}
    }
}
