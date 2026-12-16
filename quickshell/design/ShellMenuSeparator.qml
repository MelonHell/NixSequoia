import QtQuick
import QtQuick.Controls.Basic as Controls

Controls.MenuSeparator {
    // A hidden separator takes no room in the menu.
    height: visible ? implicitHeight : 0
    horizontalPadding: 8
    verticalPadding: 3
    contentItem: ShellSeparator {}
    background: null
}
