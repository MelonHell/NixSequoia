import QtQuick
import QtQuick.Controls.Basic as Controls

ListView {
    Controls.ScrollBar.vertical: ShellScrollBar {}
    Controls.ScrollBar.horizontal: ShellScrollBar {}
}
