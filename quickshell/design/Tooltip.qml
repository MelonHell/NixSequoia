import QtQuick

// A label bubble for a layer window: the host places it and names the hovered subject,
// the delay before it shows comes from here.
Callout {
    id: tip
    required property string title
    required property real anchorX
    property string description
    property real maximumWidth: 320
    property bool arrowUp: false
    property bool wrapTitle: true
    // Null hides the tip; a new subject starts the delay again.
    property var subject
    property real delay: Theme.delay.tooltip

    readonly property real titleHeight: wrapTitle ? Math.max(28, label.implicitHeight + 10) : 28
    readonly property real contentHeight: titleHeight + (description ? detail.implicitHeight + 2 : 0)
    readonly property int edgeMargin: 5

    width: Math.min(Math.max(36, Math.ceil(Math.max(label.implicitWidth, detail.implicitWidth)) + 26),
        maximumWidth, Math.max(0, parent.width - 2 * edgeMargin))
    height: contentHeight + tailHeight
    x: Math.round(Math.max(edgeMargin, Math.min(parent.width - width - edgeMargin, anchorX - width / 2)))
    tailX: anchorX - x
    tailMargin: 16
    tailTop: arrowUp
    shadow: true
    readonly property bool ready: !!subject && !arming.running
    visible: ready
    onSubjectChanged: {
        if (subject && delay > 0) arming.restart()
        else arming.stop()
    }

    Timer { id: arming; interval: tip.delay }

    ShellText {
        id: label
        anchors { left: parent.left; right: parent.right; margins: 13 }
        y: tip.arrowUp ? tip.tailHeight : 0
        height: tip.titleHeight
        text: tip.title
        font.pixelSize: Theme.type.title
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        wrapMode: tip.wrapTitle ? Text.Wrap : Text.NoWrap
        maximumLineCount: tip.wrapTitle ? 3 : 1
        elide: Text.ElideRight
    }

    ShellText {
        id: detail
        anchors { left: parent.left; right: parent.right; margins: 13 }
        y: label.y + label.height - 2
        visible: text.length > 0
        text: tip.description
        color: Theme.palette.text.secondaryLabel
        role: ShellText.Supporting
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        maximumLineCount: 3
        elide: Text.ElideRight
    }
}
