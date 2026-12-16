pragma Singleton
import QtQuick

// Session-only roles (colors, layout) on top of the kit's Theme: the lock screen and SDDM patches read them as one object.
QtObject {
    readonly property var colors: Theme.scheme.session
    readonly property var layout: Theme.metrics.session
    readonly property var palette: Theme.palette
    readonly property var materials: Theme.materials
    readonly property var fonts: Theme.fonts
    readonly property var metrics: Theme.metrics
}
