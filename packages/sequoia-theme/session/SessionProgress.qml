import QtQuick

Rectangle {
    id: progress

    property string accountName
    property url avatarSource

    implicitWidth: SessionStyle.layout.authWidth
    implicitHeight: SessionStyle.layout.authHeight
    radius: height / 2
    color: SessionStyle.colors.progressSurface
    Accessible.name: qsTr("Starting session")
    Accessible.role: Accessible.ProgressBar

    SessionAvatar {
        y: Math.round(progress.parent.height * SessionStyle.layout.avatarCenter) - progress.y - height / 2
        source: progress.avatarSource
        Accessible.name: progress.accountName
        visible: progress.accountName.length > 0
    }

    Rectangle {
        id: track

        anchors.centerIn: parent
        width: parent.width - 26
        height: 2
        radius: 1
        color: SessionStyle.colors.progressTrack

        Rectangle {
            width: 32
            height: parent.height
            radius: 1
            color: SessionStyle.colors.progressFill

            SequentialAnimation on x {
                running: progress.visible
                loops: Animation.Infinite
                NumberAnimation { from: 0; to: track.width - 32; duration: 750; easing.type: Easing.InOutQuad }
                NumberAnimation { from: track.width - 32; to: 0; duration: 750; easing.type: Easing.InOutQuad }
            }
        }
    }
}
