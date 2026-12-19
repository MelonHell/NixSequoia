import QtQuick
import QtQuick.Controls.Basic as Controls
import Sequoia.Material

// A popup under the menu bar. The body is either the contentItem or, with scrollable, the children
// declared inside; the closing rules (outside press, Escape, a repeat click on the opener) are built in.
Controls.Popup {
    id: popup
    property StatusPopoverAnchor anchorItem
    readonly property PopoverHost host: anchorItem?.host ?? null
    property real preferredWidth: implicitWidth
    property bool closeOnOpener: true
    property bool suppressEscape: false
    // Without chrome the popup draws no surface and keeps the content flush with its edges.
    property bool chrome: true
    property bool dense: true
    property bool scrollable: false
    property real maxContentHeight: 350
    property real bodySpacing: 7
    readonly property int floatingGap: 6
    // The window itself starts below this gap, so no transparent strip above the surface takes clicks.
    readonly property int lead: Theme.metrics.menuBarPopupGap + (chrome ? 0 : floatingGap)
    readonly property ShellScrollView scrollView: ShellScrollView { id: scroll; bodySpacing: popup.bodySpacing }
    default property alias body: scroll.body

    popupType: Controls.Popup.Window
    focus: true
    closePolicy: Controls.Popup.CloseOnEscape | Controls.Popup.CloseOnPressOutsideParent
    padding: chrome ? 12 : 0
    margins: host?.edge ?? 4
    width: Math.ceil(Math.min(preferredWidth, host?.availableWidth ?? preferredWidth))
    // A scrollable body also stays inside the screen below the menu bar.
    height: Math.ceil(scrollable ? Math.min(scroll.bodyImplicitHeight, Math.max(1, Math.min(maxContentHeight,
        (host?.screen?.height ?? 480) - Theme.metrics.menuBarHeight - topPadding - bottomPadding - 8)))
        + topPadding + bottomPadding : implicitHeight)
    contentItem: scrollable ? scroll : null
    // Qt Wayland positions Popup.Window from the native anchor rectangle.
    parent: nativeAnchor
    x: 0
    y: 0
    palette: Theme.controls
    font.family: Theme.type.family
    font.pixelSize: Theme.type.body
    background: Loader { sourceComponent: popup.chrome ? surface : null }

    readonly property Component surface: Component {
        PopupSurface {
            dense: popup.dense
            PopupOpener {
                opener: popup.anchorItem?.button ?? null
                active: popup.closeOnOpener && popup.visible && !!popup.anchorItem?.button
                onPressed: popup.close()
            }
        }
    }
    readonly property Item nativeAnchor: Item {
        parent: popup.anchorItem
        x: popup.anchorItem?.popupX(popup.width) ?? 0
        y: popup.lead
        width: 1
        height: 1
    }
    // Escape stays with the popup window even when no item inside it has the focus; a text field being composed keeps it.
    readonly property Shortcut escapeKey: Shortcut {
        sequence: "Escape"
        enabled: popup.visible && !popup.suppressEscape
            && typeof popup.contentItem?.Window.window?.activeFocusItem?.inputMethodComposing === "undefined"
        onActivated: popup.close()
    }
    readonly property Connections screenWatch: Connections {
        target: popup.host
        function onScreenChanged() {
            if (!popup.host.screen && popup.visible) popup.close()
        }
    }

    function resetScroll(): void {
        if (scrollable) scroll.contentItem.contentY = 0
    }

    readonly property bool keyboardActive: contentItem?.Window.window?.active ?? false
    onKeyboardActiveChanged: if (keyboardActive) host?.popoverActivated(popup)
    onAboutToShow: host?.popoverShown(popup)
    onOpened: host?.popoverActivated(popup)
    onClosed: host?.popoverHidden(popup)
    Component.onDestruction: host?.popoverHidden(popup)
}
