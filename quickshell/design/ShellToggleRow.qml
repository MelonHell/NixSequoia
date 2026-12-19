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

    // Sequoia-style pill switch (36x20) with animated circular knob and focus ring.
    Controls.Switch {
        id: toggle

        implicitWidth: 36
        implicitHeight: 20
        padding: 0
        Accessible.name: row.label
        enabled: row.toggleEnabled
        onToggled: row.toggled(checked)

        indicator: Rectangle {
            id: track
            implicitWidth: 36
            implicitHeight: 20
            radius: height / 2
            color: toggle.checked ? Theme.palette.control.accentFill : Theme.materials.floatingControlFill
            border.width: 1
            border.color: toggle.checked ? Qt.alpha(Theme.palette.selection.foreground, 0.14) : Theme.palette.state.strongBorder
            opacity: toggle.enabled ? 1 : 0.45

            Behavior on color { ColorAnimation { duration: Theme.motion.quick } }

            // Soft Sequoia focus halo.
            Rectangle {
                anchors { fill: parent; margins: -2 }
                radius: height / 2
                color: "transparent"
                border.width: Theme.focus.ringWidth
                border.color: toggle.visualFocus ? Qt.alpha(Theme.focus.ringColor, 0.55) : "transparent"
            }

            Rectangle {
                id: knob
                width: track.height - 4
                height: track.height - 4
                radius: height / 2
                y: 2
                x: toggle.checked ? track.width - width - 2 : 2
                color: Theme.palette.text.document
                border.width: 1
                border.color: Theme.palette.state.popupShadow

                Behavior on x { NumberAnimation { duration: Theme.motion.quick; easing.type: Easing.OutCubic } }
            }
        }
    }
}
