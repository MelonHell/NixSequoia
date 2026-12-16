import QtQuick

// A menu of mutually exclusive entries; the owner keeps the choice in current.
ShellMenu {
    id: choice
    required property var labels
    required property int current
    signal picked(int index)

    DynamicMenu {
        host: choice
        model: choice.labels
        ShellMenuItem {
            id: entry
            required property int index
            required property string modelData
            text: modelData
            checkable: true
            checked: choice.current === index
            onTriggered: {
                choice.picked(index)
                // The click toggles checked; keep the mark tied to the owner's value.
                checked = Qt.binding(() => choice.current === index)
            }
        }
    }
}
