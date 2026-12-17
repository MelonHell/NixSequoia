import QtQuick
import QtQuick.Shapes

// Sixteen-point monochrome glyphs keep their weight independent of the desktop icon theme.
Shape {
    id: glyph
    required property string symbol
    width: 16
    height: 16
    preferredRendererType: Shape.CurveRenderer
    readonly property string speaker: "M 1.5,6 H 4 L 7.3,3 V 13 L 4,10 H 1.5 Z"
    readonly property string innerWave: " M 9.4,6.5 Q 10.8,8 9.4,9.5"
    readonly property string middleWave: " M 11.3,4.8 Q 14.2,8 11.3,11.2"
    readonly property string microphone: "M 6,4 A 2,2 0 0 1 10,4 V 7 A 2,2 0 0 1 6,7 Z M 4,7 A 4,4 0 0 0 12,7 M 8,11 V 14 M 6,14 H 10"
    readonly property var paths: ({
        search: "M 11,10.8 L 15,14.8 M 12,6.8 A 5.2,5.2 0 1 1 1.6,6.8 A 5.2,5.2 0 1 1 12,6.8",
        controls: "M 4.2,2.6 H 11.8 A 2.15,2.15 0 1 1 11.8,6.9 H 4.2 A 2.15,2.15 0 1 1 4.2,2.6 Z M 4.2,9.1 H 11.8 A 2.15,2.15 0 1 1 11.8,13.4 H 4.2 A 2.15,2.15 0 1 1 4.2,9.1 Z M 4.5,4.75 h 0.2 M 11.5,11.25 h 0.2",
        fileOperations: "M 14.5,8 A 6.5,6.5 0 1 1 1.5,8 A 6.5,6.5 0 1 1 14.5,8 M 8,4.7 V 11.2 M 5.4,8.6 L 8,11.2 L 10.6,8.6",
        close: "M 4.5,4.5 L 11.5,11.5 M 11.5,4.5 L 4.5,11.5",
        chevronLeft: "M 10,3 L 5,8 L 10,13",
        chevronRight: "M 6,3 L 11,8 L 6,13",
        mediaPrevious: "M 13,3.5 L 7,8 L 13,12.5 Z M 4.5,3.5 V 12.5",
        mediaPlay: "M 5,3 L 12.5,8 L 5,13 Z",
        mediaPause: "M 5.5,3.5 V 12.5 M 10.5,3.5 V 12.5",
        mediaNext: "M 3,3.5 L 9,8 L 3,12.5 Z M 11.5,3.5 V 12.5",
        trayOverflow: "M 3,6 L 8,11 L 13,6",
        volumeZero: glyph.speaker,
        volumeLow: glyph.speaker + glyph.innerWave,
        volumeMedium: glyph.speaker + glyph.innerWave + glyph.middleWave,
        volumeHigh: glyph.speaker + glyph.innerWave + glyph.middleWave + " M 13.1,3.1 Q 17.35,8 13.1,12.9",
        volumeMuted: glyph.speaker + " M 10.4,6 L 14.4,10 M 14.4,6 L 10.4,10",
        microphone: glyph.microphone,
        microphoneMuted: glyph.microphone + " M 2,2 L 14,14",
        camera: "M 2,4.5 H 9 A 1,1 0 0 1 10,5.5 V 10.5 A 1,1 0 0 1 9,11.5 H 2 A 1,1 0 0 1 1,10.5 V 5.5 A 1,1 0 0 1 2,4.5 Z M 10,7 L 14.5,4.5 V 11.5 L 10,9",
        screenCapture: "M 2.5,3 H 13.5 A 1,1 0 0 1 14.5,4 V 10 A 1,1 0 0 1 13.5,11 H 2.5 A 1,1 0 0 1 1.5,10 V 4 A 1,1 0 0 1 2.5,3 Z M 8,11 V 14 M 5.4,14 H 10.6 M 6.4,7 H 9.6",
        moon: "M 12.6,10.3 A 5.3,5.3 0 0 1 5.7,3.4 A 5.3,5.3 0 1 0 12.6,10.3 Z",
        settings: "M 8,5.6 A 2.4,2.4 0 1 0 8,10.4 A 2.4,2.4 0 1 0 8,5.6 M 8,2 V 3.5 M 8,12.5 V 14 M 2,8 H 3.5 M 12.5,8 H 14 M 3.8,3.8 L 4.9,4.9 M 11.1,11.1 L 12.2,12.2 M 12.2,3.8 L 11.1,4.9 M 4.9,11.1 L 3.8,12.2",
        bellOff: "M 5,6.5 A 3,3 0 0 1 11,6.5 V 9.5 L 12.5,11.5 H 3.5 L 5,9.5 Z M 6.5,13 A 1.5,1.5 0 0 0 9.5,13 M 2.5,2.5 L 13.5,13.5",
        music: "M 6,12.5 A 1.8,1.5 0 1 1 6,9.5 A 1.8,1.5 0 1 1 6,12.5 M 12.5,11 A 1.8,1.5 0 1 1 12.5,8 A 1.8,1.5 0 1 1 12.5,11 M 7.8,11 V 3.8 L 14.3,2.5 V 9.5",
        brightness: "M 8,5.2 A 2.8,2.8 0 1 0 8,10.8 A 2.8,2.8 0 1 0 8,5.2 M 8,1.5 V 3 M 8,13 V 14.5 M 1.5,8 H 3 M 13,8 H 14.5 M 3.4,3.4 L 4.5,4.5 M 11.5,11.5 L 12.6,12.6 M 12.6,3.4 L 11.5,4.5 M 4.5,11.5 L 3.4,12.6",
        keyboard: "M 2,4.5 H 14 A 1,1 0 0 1 15,5.5 V 10.5 A 1,1 0 0 1 14,11.5 H 2 A 1,1 0 0 1 1,10.5 V 5.5 A 1,1 0 0 1 2,4.5 Z M 4,7 h 0.4 M 6.5,7 h 0.4 M 9,7 h 0.4 M 11.5,7 h 0.4 M 5,9.5 H 11"
    })
    ShapePath {
        strokeColor: Theme.palette.text.label
        strokeWidth: 1.5
        capStyle: ShapePath.RoundCap
        joinStyle: ShapePath.RoundJoin
        fillColor: "transparent"
        PathSvg { path: glyph.paths[glyph.symbol] || "" }
    }
}
