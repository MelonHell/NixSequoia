import QtQuick
import QtQuick.Controls.Basic as Controls
import QtQuick.Layouts

RowLayout {
    id: row

    property alias label: title.text
    property alias checked: toggle.checked
    property bool toggleEnabled: true

    signal toggled(bool checked)

    Layout.fillWidth: true

    ShellText {
        id: title

        Layout.fillWidth: true
        role: ShellText.Section
    }

    Controls.Switch {
        id: toggle

        Accessible.name: row.label
        enabled: row.toggleEnabled
        onToggled: row.toggled(checked)
    }
}
