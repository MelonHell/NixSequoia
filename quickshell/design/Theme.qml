pragma Singleton
import QtQuick
import "Appearance.mjs" as Appearance

QtObject {
    id: theme
    property bool highContrast: false
    property string schemeName: Appearance.default.defaultScheme
    readonly property var metrics: Appearance.default.metrics
    readonly property var scheme: Appearance.default.schemes[schemeName] ?? Appearance.default.schemes[Appearance.default.defaultScheme]
    readonly property var palette: highContrast ? Object.assign({}, scheme.palette, {
        text: Object.assign({}, scheme.palette.text, {
            secondaryLabel: scheme.highContrast.secondaryLabel,
            tertiaryLabel: scheme.highContrast.tertiaryLabel,
            placeholder: scheme.highContrast.tertiaryLabel
        })
    }) : scheme.palette
    readonly property var materials: highContrast ? Object.assign({}, scheme.materials, {
        menuBarTint: scheme.highContrast.menuBarTint,
        glassTintOpacity: scheme.highContrast.glassTintOpacity,
        menuGlassOpacity: scheme.highContrast.glassTintOpacity,
        unblurredPopupOpacity: scheme.highContrast.glassTintOpacity
    }) : scheme.materials
    readonly property var fonts: Appearance.default.fonts
    readonly property string textFont: fonts.text
    readonly property var ui: Appearance.default.ui
    // Semantic roles: the old metrics keys stay the source of the values they already hold.
    readonly property var type: Object.assign({
        family: textFont,
        body: metrics.type.body,
        supporting: metrics.type.supporting,
        caption: metrics.type.caption
    }, ui.type)
    readonly property var radius: Object.assign({
        control: metrics.controlRadius,
        menu: metrics.menuRadius,
        popover: metrics.popupRadius,
        card: metrics.notificationCardRadius
    }, ui.radius)
    readonly property var size: Object.assign({ bar: metrics.menuBarHeight }, ui.size)
    readonly property var space: ui.space
    readonly property var motion: ui.motion
    readonly property var delay: ui.delay
    readonly property var focus: Object.assign({ ringColor: palette.control.accent }, ui.focus)
    // The one fill formula of glass and popup surfaces: a surface role at the tint of its blur state.
    function glass(role: color, blurred: bool): color {
        return Qt.alpha(role, blurred ? materials.glassTintOpacity : materials.unblurredPopupOpacity)
    }
    function menuGlass(role: color, blurred: bool): color {
        return Qt.alpha(role, blurred ? materials.menuGlassOpacity : materials.unblurredPopupOpacity)
    }
    // Qt.font() always sets the weight, which hides the per-control default of a style:
    // use it only where the weight is chosen on purpose, otherwise set font.family and font.pixelSize.
    function fontOf(size: real, weight: int): font {
        return Qt.font({ family: textFont, pixelSize: size, weight: weight })
    }
    readonly property int menuBarBaseline: metrics.menuBarHeight - metrics.menuBarBaselineInset
    readonly property ShellPalette controls: ShellPalette { tokens: theme.palette }
}
