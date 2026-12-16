import QtQuick.Controls.Basic as Controls
import QtQuick.Layouts

Controls.ScrollView {
    id: scroll

    default property alias body: contents.data
    property alias bodySpacing: contents.spacing
    readonly property real bodyImplicitHeight: contents.implicitHeight

    clip: true
    contentWidth: availableWidth
    Controls.ScrollBar.horizontal.policy: Controls.ScrollBar.AlwaysOff

    contentData: [
        ColumnLayout {
            id: contents

            width: scroll.availableWidth
        }
    ]
}
