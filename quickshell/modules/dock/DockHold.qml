import QtQml

QtObject {
    id: hold
    required property var dock
    required property bool active
    property bool fileDrag: false
    property QtObject heldPopup: null
    property bool registered: false

    function update() {
        if (!dock || active === registered) return
        registered = active
        dock.hold(active ? 1 : -1, hold)
    }
    onActiveChanged: update()
    Component.onCompleted: update()
    Component.onDestruction: if (registered && dock) dock.hold(-1, hold)
}
