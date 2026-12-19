import QtQuick
import QtQuick.Shapes

// Sixteen-point monochrome glyphs keep their weight independent of the desktop icon theme.
Shape {
    id: glyph
    required property string symbol
    property color color: Theme.palette.text.label
    width: 16
    height: 16
    preferredRendererType: Shape.CurveRenderer

    readonly property string speakerFill: "M 1.2,5.8 H 3.9 L 7.4,2.8 V 13.2 L 3.9,10.2 H 1.2 A 0.6,0.6 0 0 1 0.6,9.6 V 6.4 A 0.6,0.6 0 0 1 1.2,5.8 Z"
    readonly property string innerWave: "M 9.4,6.3 Q 10.9,8 9.4,9.7"
    readonly property string middleWave: "M 11.4,4.7 Q 13.9,8 11.4,11.3"
    readonly property string outerWave: "M 13.4,3.1 Q 16.9,8 13.4,12.9"
    readonly property string microphone: "M 6,4 A 2,2 0 0 1 10,4 V 7 A 2,2 0 0 1 6,7 Z M 4,7 A 4,4 0 0 0 12,7 M 8,11 V 14 M 6,14 H 10"

    // Stroked paths rendered at full glyph color.
    readonly property var paths: ({
        apple: "",
        search: "",
        controls: "",
        fileOperations: "M 14.5,8 A 6.5,6.5 0 1 1 1.5,8 A 6.5,6.5 0 1 1 14.5,8 M 8,4.7 V 11.2 M 5.4,8.6 L 8,11.2 L 10.6,8.6",
        close: "M 4.5,4.5 L 11.5,11.5 M 11.5,4.5 L 4.5,11.5",
        minimize: "M 3.5,8 H 12.5",
        checkmark: "M 3.6,8.4 L 6.4,11.4 L 12.4,4.2",
        chevronLeft: "M 10,3.8 L 5.8,8 L 10,12.2",
        chevronRight: "M 6,3.8 L 10.2,8 L 6,12.2",
        mediaPrevious: "",
        mediaPlay: "",
        mediaPause: "",
        mediaNext: "",
        trayOverflow: "M 3.8,6 L 8,10.2 L 12.2,6",
        volumeZero: "",
        volumeLow: glyph.innerWave,
        volumeMedium: glyph.innerWave + " " + glyph.middleWave,
        volumeHigh: glyph.innerWave + " " + glyph.middleWave + " " + glyph.outerWave,
        volumeMuted: "M 10.4,5.8 L 14.4,10.2 M 14.4,5.8 L 10.4,10.2",
        microphone: glyph.microphone,
        microphoneMuted: glyph.microphone + " M 2,2 L 14,14",
        camera: "M 2,4.5 H 9 A 1,1 0 0 1 10,5.5 V 10.5 A 1,1 0 0 1 9,11.5 H 2 A 1,1 0 0 1 1,10.5 V 5.5 A 1,1 0 0 1 2,4.5 Z M 10,7 L 14.5,4.5 V 11.5 L 10,9",
        screenCapture: "M 2.5,3 H 13.5 A 1,1 0 0 1 14.5,4 V 10 A 1,1 0 0 1 13.5,11 H 2.5 A 1,1 0 0 1 1.5,10 V 4 A 1,1 0 0 1 2.5,3 Z M 8,11 V 14 M 5.4,14 H 10.6 M 6.4,7 H 9.6",
        moon: "M 12.6,10.3 A 5.3,5.3 0 0 1 5.7,3.4 A 5.3,5.3 0 1 0 12.6,10.3 Z",
        settings: "M 8,5.6 A 2.4,2.4 0 1 0 8,10.4 A 2.4,2.4 0 1 0 8,5.6 M 8,2 V 3.5 M 8,12.5 V 14 M 2,8 H 3.5 M 12.5,8 H 14 M 3.8,3.8 L 4.9,4.9 M 11.1,11.1 L 12.2,12.2 M 12.2,3.8 L 11.1,4.9 M 4.9,11.1 L 3.8,12.2",
        bellOff: "M 5,6.5 A 3,3 0 0 1 11,6.5 V 9.5 L 12.5,11.5 H 3.5 L 5,9.5 Z M 6.5,13 A 1.5,1.5 0 0 0 9.5,13 M 2.5,2.5 L 13.5,13.5",
        music: "M 6,12.5 A 1.8,1.5 0 1 1 6,9.5 A 1.8,1.5 0 1 1 6,12.5 M 12.5,11 A 1.8,1.5 0 1 1 12.5,8 A 1.8,1.5 0 1 1 12.5,11 M 7.8,11 V 3.8 L 14.3,2.5 V 9.5",
        brightness: "M 8,5.2 A 2.8,2.8 0 1 0 8,10.8 A 2.8,2.8 0 1 0 8,5.2 M 8,1.5 V 3 M 8,13 V 14.5 M 1.5,8 H 3 M 13,8 H 14.5 M 3.4,3.4 L 4.5,4.5 M 11.5,11.5 L 12.6,12.6 M 12.6,3.4 L 11.5,4.5 M 4.5,11.5 L 3.4,12.6",
        keyboard: "M 2,4.5 H 14 A 1,1 0 0 1 15,5.5 V 10.5 A 1,1 0 0 1 14,11.5 H 2 A 1,1 0 0 1 1,10.5 V 5.5 A 1,1 0 0 1 2,4.5 Z M 4,7 h 0.4 M 6.5,7 h 0.4 M 9,7 h 0.4 M 11.5,7 h 0.4 M 5,9.5 H 11",
        wifi: "M 1.4,6.4 A 9.3,9.3 0 0 1 14.6,6.4 M 3.7,8.7 A 6.1,6.1 0 0 1 12.3,8.7 M 5.9,10.9 A 3.0,3.0 0 0 1 10.1,10.9",
        wired: "M 2,2.5 H 14 V 10 H 2 Z M 8,10 V 13 M 5,13 H 11",
        bluetooth: "M 5,5 L 11,11 L 8,14 V 2 L 11,5 L 5,11",
        lock: "M 4.2,7.5 H 11.8 A 1,1 0 0 1 12.8,8.5 V 13 A 1,1 0 0 1 11.8,14 H 4.2 A 1,1 0 0 1 3.2,13 V 8.5 A 1,1 0 0 1 4.2,7.5 Z M 5.5,7.5 V 5.2 A 2.5,2.5 0 0 1 10.5,5.2 V 7.5",
        keepAwake: "M 3.2,5.5 H 11.2 V 10.2 A 3.2,3.2 0 0 1 8,13.4 H 6.4 A 3.2,3.2 0 0 1 3.2,10.2 Z M 11.2,6.5 H 12.6 A 1.4,1.4 0 0 1 12.6,9.3 H 11.2 M 5.2,2.5 V 3.8 M 8.2,2.5 V 3.8",
        power: "M 9.2,1.8 L 4.4,8.6 H 8.2 L 6.8,14.2 L 11.6,7.4 H 7.8 Z",
        soundOutput: "M 3,4.5 A 5,5 0 0 1 13,4.5 M 5.2,6.8 A 2.8,2.8 0 0 1 10.8,6.8 M 8,9.5 L 5,13.5 H 11 Z"
    })

    // Solid filled paths (OddEvenFill enables true transparent cutouts matching macOS UI Kit vectors).
    readonly property var filledPaths: ({
        // Apple menu glyph from macOS UI Kit (13.01x16 centered in 16x16).
        apple: "M 8.20,3.69 C 8.56,3.69 8.94,3.58 9.35,3.37 C 9.76,3.15 10.09,2.88 10.36,2.56 C 10.61,2.26 10.81,1.91 10.97,1.52 C 11.13,1.13 11.21,0.73 11.21,0.32 C 11.21,0.20 11.20,0.09 11.18,0.00 C 10.78,0.01 10.36,0.13 9.92,0.36 C 9.48,0.59 9.11,0.87 8.82,1.22 C 8.60,1.47 8.39,1.79 8.22,2.18 C 8.04,2.57 7.95,2.97 7.95,3.38 C 7.95,3.45 7.95,3.50 7.96,3.56 C 7.96,3.61 7.97,3.65 7.98,3.67 C 8.05,3.69 8.12,3.69 8.20,3.69 Z "
            + "M 5.66,16.00 C 5.99,16.00 6.27,15.94 6.52,15.83 C 6.76,15.72 7.02,15.61 7.29,15.50 C 7.56,15.39 7.90,15.34 8.31,15.34 C 8.73,15.34 9.06,15.39 9.31,15.50 C 9.56,15.61 9.80,15.71 10.03,15.82 C 10.27,15.93 10.56,15.98 10.93,15.98 C 11.47,15.98 11.94,15.77 12.33,15.36 C 12.72,14.95 13.08,14.50 13.41,14.01 C 13.80,13.45 14.08,12.93 14.25,12.47 C 14.41,12.01 14.50,11.77 14.51,11.74 C 14.49,11.73 14.38,11.67 14.16,11.55 C 13.95,11.44 13.70,11.25 13.42,11.00 C 13.14,10.75 12.90,10.42 12.69,10.01 C 12.48,9.59 12.37,9.09 12.37,8.50 C 12.37,7.98 12.46,7.54 12.62,7.16 C 12.79,6.79 12.98,6.48 13.20,6.24 C 13.42,5.99 13.62,5.81 13.80,5.68 C 13.98,5.55 14.08,5.48 14.10,5.46 C 13.74,4.94 13.34,4.57 12.90,4.35 C 12.47,4.12 12.07,3.99 11.70,3.94 C 11.34,3.89 11.08,3.87 10.93,3.87 C 10.53,3.87 10.16,3.93 9.80,4.05 C 9.45,4.17 9.14,4.29 8.86,4.42 C 8.57,4.54 8.33,4.60 8.11,4.60 C 7.89,4.60 7.65,4.54 7.37,4.43 C 7.10,4.31 6.81,4.19 6.50,4.08 C 6.19,3.97 5.86,3.91 5.51,3.91 C 4.85,3.91 4.21,4.09 3.60,4.45 C 2.98,4.81 2.48,5.35 2.09,6.05 C 1.70,6.76 1.50,7.63 1.50,8.67 C 1.50,9.64 1.66,10.60 1.99,11.55 C 2.32,12.50 2.71,13.31 3.17,13.97 C 3.57,14.52 3.96,15.00 4.34,15.40 C 4.72,15.80 5.16,16.00 5.66,16.00 Z",
        // Spotlight magnifying glass from macOS UI Kit (11.75x11.75 centered in 16x16).
        search: "M 7.12,12.12 A 5.0,5.0 0 1 0 7.12,2.12 A 5.0,5.0 0 1 0 7.12,12.12 Z "
            + "M 7.12,10.92 A 3.8,3.8 0 1 0 7.12,3.32 A 3.8,3.8 0 1 0 7.12,10.92 Z "
            + "M 9.85,9.85 C 10.12,9.58 10.55,9.58 10.85,9.85 L 13.75,12.75 C 14.04,13.04 14.04,13.52 13.75,13.81 C 13.46,14.10 12.98,14.10 12.69,13.81 L 9.85,10.91 C 9.56,10.62 9.56,10.14 9.85,9.85 Z",
        // Control Center Bento toggles from macOS UI Kit (14x13 centered in 16x16).
        controls: "M 4.0,1.5 H 12.0 A 3.0,3.0 0 1 1 12.0,7.5 H 4.0 A 3.0,3.0 0 1 1 4.0,1.5 Z "
            + "M 4.0,2.5 H 12.0 A 2.0,2.0 0 1 1 12.0,6.5 H 4.0 A 2.0,2.0 0 1 1 4.0,2.5 Z "
            + "M 4.0,3.0 A 1.5,1.5 0 1 0 4.0,6.0 A 1.5,1.5 0 1 0 4.0,3.0 Z "
            + "M 4.0,8.5 H 12.0 A 3.0,3.0 0 1 1 12.0,14.5 H 4.0 A 3.0,3.0 0 1 1 4.0,8.5 Z "
            + "M 12.0,9.5 A 2.0,2.0 0 1 0 12.0,13.5 A 2.0,2.0 0 1 0 12.0,9.5 Z",
        wifi: "M 8.0,11.9 A 1.25,1.25 0 1 0 8.0,14.4 A 1.25,1.25 0 1 0 8.0,11.9 Z",
        mediaPlay: "M 4.8,3.4 A 0.7,0.7 0 0 1 5.9,2.8 L 13.0,7.4 A 0.7,0.7 0 0 1 13.0,8.6 L 5.9,13.2 A 0.7,0.7 0 0 1 4.8,12.6 Z",
        mediaPause: "M 4.4,3.6 A 0.8,0.8 0 0 1 5.2,2.8 H 6.4 A 0.8,0.8 0 0 1 7.2,3.6 V 12.4 A 0.8,0.8 0 0 1 6.4,13.2 H 5.2 A 0.8,0.8 0 0 1 4.4,12.4 Z "
            + "M 8.8,3.6 A 0.8,0.8 0 0 1 9.6,2.8 H 10.8 A 0.8,0.8 0 0 1 11.6,3.6 V 12.4 A 0.8,0.8 0 0 1 10.8,13.2 H 9.6 A 0.8,0.8 0 0 1 8.8,12.4 Z",
        mediaPrevious: "M 3.2,3.6 A 0.6,0.6 0 0 1 3.8,3.0 H 4.6 A 0.6,0.6 0 0 1 5.2,3.6 V 12.4 A 0.6,0.6 0 0 1 4.6,13.0 H 3.8 A 0.6,0.6 0 0 1 3.2,12.4 Z "
            + "M 12.8,3.5 A 0.6,0.6 0 0 0 11.9,3.0 L 5.8,7.5 A 0.6,0.6 0 0 0 5.8,8.5 L 11.9,13.0 A 0.6,0.6 0 0 0 12.8,12.5 Z",
        mediaNext: "M 3.2,3.5 A 0.6,0.6 0 0 1 4.1,3.0 L 10.2,7.5 A 0.6,0.6 0 0 1 10.2,8.5 L 4.1,13.0 A 0.6,0.6 0 0 1 3.2,12.5 Z "
            + "M 10.8,3.6 A 0.6,0.6 0 0 1 11.4,3.0 H 12.2 A 0.6,0.6 0 0 1 12.8,3.6 V 12.4 A 0.6,0.6 0 0 1 12.2,13.0 H 11.4 A 0.6,0.6 0 0 1 10.8,12.4 Z",
        volumeZero: glyph.speakerFill,
        volumeLow: glyph.speakerFill,
        volumeMedium: glyph.speakerFill,
        volumeHigh: glyph.speakerFill,
        volumeMuted: glyph.speakerFill
    })

    // Dimmed inactive wave paths (matches Sequoia's 3-wave speaker indicator).
    readonly property var dimmedPaths: ({
        volumeZero: glyph.innerWave + " " + glyph.middleWave + " " + glyph.outerWave,
        volumeLow: glyph.middleWave + " " + glyph.outerWave,
        volumeMedium: glyph.outerWave
    })

    ShapePath {
        strokeColor: "transparent"
        strokeWidth: 0
        fillColor: glyph.color
        fillRule: ShapePath.OddEvenFill
        PathSvg { path: glyph.filledPaths[glyph.symbol] || "" }
    }

    ShapePath {
        strokeColor: Qt.alpha(glyph.color, Theme.metrics.statusIndicators.networkInactiveOpacity)
        strokeWidth: 1.4
        capStyle: ShapePath.RoundCap
        joinStyle: ShapePath.RoundJoin
        fillColor: "transparent"
        PathSvg { path: glyph.dimmedPaths[glyph.symbol] || "" }
    }

    ShapePath {
        strokeColor: glyph.color
        strokeWidth: 1.5
        capStyle: ShapePath.RoundCap
        joinStyle: ShapePath.RoundJoin
        fillColor: "transparent"
        PathSvg { path: glyph.paths[glyph.symbol] || "" }
    }
}
