import QtQuick
import Quickshell

// The blur contour of a rounded surface, for the BackgroundEffect of a Quickshell window.
Region {
    required property Rectangle surface
    item: surface
    radius: surface.radius
}
