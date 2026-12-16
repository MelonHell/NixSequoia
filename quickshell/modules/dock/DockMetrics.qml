import QtQuick

QtObject {
    required property int preferredSize
    required property real screenWidth
    required property int tileCount
    required property int sectionCount

    // Figma and the archive show the same dock at icon sizes 50 and 56.
    function sizeBlend(size: real): real { return Math.max(0, Math.min(1, (size - 50) / 6)) }
    function spacingAt(size: real): real { return 2 + (26 / 3 - 2) * sizeBlend(size) }
    function sectionAt(size: real): real { return 20 + 9 * sizeBlend(size) }

    readonly property var sizePresets: [36, 48, 50, 56, 64, 72]
    function clampPreference(size: int): int {
        return Math.max(sizePresets[0], Math.min(sizePresets[sizePresets.length - 1], size))
    }

    readonly property int baseSize: {
        let size = clampPreference(preferredSize)
        while (size > 26 && tileCount * (size + spacingAt(size)) + sectionCount * sectionAt(size) > screenWidth - 72)
            --size
        return size
    }
    readonly property real blend: sizeBlend(baseSize)
    readonly property real spacing: spacingAt(baseSize)
    readonly property real pitch: baseSize + spacing
    readonly property real artworkBottomInset: 10 + 2 * blend
    readonly property real indicatorBottomInset: 3 - blend
    readonly property real sectionWidth: sectionAt(baseSize)
    readonly property real shelfHeight: baseSize + artworkBottomInset + 5 + 3 * blend
    readonly property int edgeMargin: 5
    readonly property real magnification: 0.4
    readonly property real magnificationRadius: 2.2
}
