pragma Singleton
import QtQuick
import Sequoia.Launcher
import Quickshell
import Quickshell.Services.Mpris
import org.kde.plasma.workspace.keyboardlayout as Keyboard
import org.kde.plasma.private.brightnesscontrolplugin as PowerDevil
import Quickshell.Services.UPower

Singleton {
    readonly property Keyboard.KeyboardLayout keyboard: Keyboard.KeyboardLayout {}
    readonly property PowerDevil.ScreenBrightnessControl brightness: PowerDevil.ScreenBrightnessControl { isSilent: true }
    function setBrightness(display: string, value: int): void {
        pendingBrightness.values.set(display, value)
        if (!pendingBrightness.running) pendingBrightness.start()
    }

    Timer {
        id: pendingBrightness
        readonly property var values: new Map()
        interval: 80
        onTriggered: {
            for (const [display, value] of values)
                brightness.setBrightness(display, value)
            values.clear()
        }
    }

    readonly property var player: Mpris.players.values.find(p => p.isPlaying) || Mpris.players.values[0]
    readonly property var battery: UPower.displayDevice
    readonly property SystemClock clock: SystemClock { precision: SystemClock.Minutes }

    function settings(module: string) { ApplicationLauncher.run("kcmshell6", [module]) }
}
