import QtQuick
import Quickshell

QtObject {
    id: source
    required property QtObject populatedMenu
    property var handle
    property bool populated: false
    readonly property var items: opener.children
    readonly property QsMenuOpener opener: QsMenuOpener {
        menu: source.populated ? source.handle : null
    }

    function prepare() { populated = true }
    function close() {
        Qt.callLater(() => { if (source && !source.populatedMenu?.visible) source.populated = false })
    }
    function submenuKey(entry) { return entry?.hasChildren ? entry : null }
    function createChild(parent, entry) {
        const component = Qt.createComponent(Qt.resolvedUrl("SniMenuAdapter.qml"))
        return component.createObject(parent, {populatedMenu: parent, handle: entry})
    }
    function label(entry) { return entry.text }
    function separator(entry) { return entry.isSeparator }
    function enabled(entry) { return entry.enabled }
    function checkable(entry) { return !!entry.buttonType }
    function checked(entry) { return entry.checkState === Qt.Checked }
    function shortcut(entry) { return "" }
    function trigger(entry) { entry.triggered() }
}
