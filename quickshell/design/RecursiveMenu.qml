import QtQuick

ShellMenu {
    id: branch
    property QtObject adapter

    onAboutToShow: adapter?.prepare()
    onClosed: adapter?.close()

    Component { id: divider; ShellMenuSeparator {} }
    Component {
        id: command
        ShellMenuItem {
            id: row
            required property var entry
            text: entry ? branch.adapter?.label(entry) ?? "" : ""
            enabled: !!entry && (branch.adapter?.enabled(entry) ?? false)
            checkable: !!entry && (branch.adapter?.checkable(entry) ?? false)
            checked: !!entry && (branch.adapter?.checked(entry) ?? false)
            property int revision: 0
            shortcutText: {
                revision
                return entry ? branch.adapter?.shortcut(entry) ?? "" : ""
            }
            onTriggered: {
                const adapter = branch.adapter
                if (entry && adapter && adapter.submenuKey(entry) === null
                        && !adapter.separator(entry) && adapter.enabled(entry))
                    adapter.trigger(entry)
            }
        }
    }

    DynamicMenu {
        id: entries
        host: branch
        selfInserting: true
        model: branch.adapter?.items
        delegate: QtObject {
            id: slot
            required property int index
            required property var modelData
            property QtObject item
            property bool attached: false
            property string insertedKind: ""
            property var insertedSubmenu: null
            property int revision: 0
            readonly property bool separator: {
                revision
                return !!modelData && (branch.adapter?.separator(modelData) ?? false)
            }
            readonly property var submenu: {
                revision
                return !separator && modelData ? branch.adapter?.submenuKey(modelData) ?? null : null
            }
            readonly property string kind: separator ? "divider" : submenu !== null ? "submenu" : "command"

            property Connections actionChanges: Connections {
                target: branch.adapter?.changeSource?.(slot.modelData) ?? null
                function onChanged() { slot.revision++ }
            }

            onKindChanged: Qt.callLater(updateItem)
            onSubmenuChanged: Qt.callLater(updateItem)

            function updateItem() {
                if (!attached || (insertedKind === kind && insertedSubmenu === submenu)) return
                remove()
                insert(index)
            }

            function insert(index) {
                attached = true
                insertedKind = kind
                insertedSubmenu = submenu
                const adapter = branch.adapter
                if (kind === "submenu") {
                    const component = Qt.createComponent(Qt.resolvedUrl("RecursiveMenu.qml"))
                    item = component.createObject(branch, {
                        title: Qt.binding(() => slot.modelData ? adapter.label(slot.modelData) : ""),
                        enabled: Qt.binding(() => !!slot.modelData && adapter.enabled(slot.modelData))
                    })
                    if (!item) {
                        console.warn(component.errorString())
                        return
                    }
                    item.adapter = adapter.createChild(item, submenu)
                    entries.attach(index, item, true)
                } else {
                    item = kind === "divider" ? divider.createObject(branch.contentItem)
                        : command.createObject(branch.contentItem, {
                            entry: Qt.binding(() => slot.modelData),
                            revision: Qt.binding(() => slot.revision)
                        })
                    entries.attach(index, item, false)
                }
            }

            function remove() {
                attached = false
                const previous = item
                item = null
                if (!previous) return
                if (insertedKind === "submenu") {
                    if (previous.visible) previous.close()
                    entries.detach(previous, true)
                } else {
                    entries.detach(previous, false)
                }
            }
        }
        onObjectAdded: (index, slot) => slot.insert(index)
        onObjectRemoved: (index, slot) => slot.remove()
    }
}
