import QtQuick

import "session" as Sequoia

// Fallback only (KSplash is disabled by default): show the static wallpaper synchronously
// without duplicating the login clock, avatar, or password pill.
Item {
    property int stage

    Sequoia.SessionBackdrop {
        anchors.fill: parent
        asynchronous: false
    }
}
