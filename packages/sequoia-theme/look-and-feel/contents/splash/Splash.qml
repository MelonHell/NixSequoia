import QtQuick
import org.kde.coreaddons as KCoreAddons

import "session" as Sequoia

Item {
    property int stage

    KCoreAddons.KUser {
        id: account
    }

    Sequoia.SessionBackdrop {
        id: sessionBackdrop

        anchors.fill: parent
    }

    Sequoia.SessionClock {
        backdrop: sessionBackdrop
    }

    Sequoia.SessionProgress {
        accountName: account.fullName || account.loginName
        avatarSource: account.faceIconUrl
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.round(parent.height * Sequoia.SessionStyle.layout.authCenter - height / 2)
    }
}
