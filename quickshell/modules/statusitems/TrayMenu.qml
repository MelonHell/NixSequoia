import QtQuick
import qs.design

RecursiveMenu {
    id: tray
    property var trayHandle: null
    adapter: SniMenuAdapter {
        populatedMenu: tray
        handle: tray.trayHandle
    }
}
