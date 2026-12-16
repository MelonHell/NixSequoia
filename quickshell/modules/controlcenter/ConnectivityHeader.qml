import QtQuick
import QtQuick.Layouts
import qs.design

// The top of the Wi-Fi and Bluetooth pages: the radio switch and what its state means.
ColumnLayout {
    id: header
    property alias label: toggle.label
    property alias toggleEnabled: toggle.toggleEnabled
    property alias checked: toggle.checked
    property string status
    property bool statusVisible: true

    signal toggled(bool checked)

    spacing: 4

    ShellToggleRow {
        id: toggle
        onToggled: checked => header.toggled(checked)
    }
    ShellStatusText {
        visible: header.statusVisible && text.length > 0
        text: header.status
    }
}
