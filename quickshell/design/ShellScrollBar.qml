import QtQuick.Controls.Basic as Controls

// The thickness is on the short axis; the attached ScrollBar sizes the long one.
Controls.ScrollBar {
    implicitWidth: vertical ? Theme.size.scrollBar : 0
    implicitHeight: horizontal ? Theme.size.scrollBar : 0
    policy: Controls.ScrollBar.AsNeeded
}
