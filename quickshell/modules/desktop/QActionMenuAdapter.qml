import QtQuick

QtObject {
    id: source
    required property var presenter
    required property var nativeMenu
    property var items: []

    function prepare() {
        presenter.prepare(nativeMenu)
        update()
    }
    function close() {
        Qt.callLater(() => {
            if (source && presenter && nativeMenu) presenter.closed(nativeMenu)
        })
    }
    function update() {
        const next = presenter.actions(nativeMenu)
        if (next.length !== items.length || next.some((action, index) => action !== items[index]))
            items = next
    }
    function submenuKey(action) {
        return action && !presenter.separator(action) ? presenter.submenu(action) : null
    }
    function createChild(parent, menu) {
        const component = Qt.createComponent(Qt.resolvedUrl("QActionMenuAdapter.qml"))
        return component.createObject(parent, {presenter, nativeMenu: menu})
    }
    // QAction uses '&' for mnemonics and '&&' for a literal ampersand.
    function label(action) { return (action?.text ?? "").replace(/&&|&/g, mark => mark === "&&" ? "&" : "") }
    function separator(action) { return presenter.separator(action) && !(action?.text) }
    function enabled(action) { return !!action?.enabled && !presenter.separator(action) }
    function checkable(action) { return !!action?.checkable }
    function checked(action) { return !!action?.checked }
    function shortcut(action) { return action ? presenter.shortcut(action) : "" }
    function changeSource(action) { return action }
    function trigger(action) { action?.trigger() }

    property Connections changes: Connections {
        target: source.presenter
        function onItemsChanged(menu) {
            if (menu === source.nativeMenu) source.update()
        }
    }
}
