pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

Singleton {
    id: sound

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property PwNodeAudio audio: sink?.ready ? sink.audio : null
    readonly property list<PwNode> soundOutputs: Pipewire.nodes.values.filter(node => node.isSink && !node.isStream && !!node.audio)
    readonly property PwNode source: isSoundInput(Pipewire.defaultAudioSource) ? Pipewire.defaultAudioSource : null
    readonly property PwNodeAudio inputAudio: source?.ready ? source.audio : null
    readonly property list<PwNode> soundInputs: Pipewire.nodes.values.filter(node => isSoundInput(node))
    readonly property string soundOutputName: soundDeviceName(sink)
    readonly property int volume: Math.round(volumePercent((audio?.volume ?? 0) * 100))
    readonly property int inputVolume: Math.round(volumePercent((inputAudio?.volume ?? 0) * 100))
    readonly property string volumeIcon: {
        if (!audio || audio.muted) return "volumeMuted"
        if (volume === 0) return "volumeZero"
        if (volume < 34) return "volumeLow"
        if (volume < 67) return "volumeMedium"
        return "volumeHigh"
    }
    PwObjectTracker { objects: sound.sink ? [sound.sink] : [] }
    PwObjectTracker { objects: sound.source ? [sound.source] : [] }

    function isSoundInput(node: PwNode): bool {
        // PipeWire exposes sink monitors as output ports of the sink. Also exclude named monitor sources.
        return !!node?.audio && !node.isSink && !node.isStream && !node.name.endsWith(".monitor")
    }
    function soundDeviceName(node: PwNode): string {
        return node?.description || node?.nickname || node?.name || ""
    }
    function volumePercent(percent: real): real {
        if (!Number.isFinite(percent)) return 0
        return Math.max(0, Math.min(100, percent))
    }
    function adjustVolume(delta: real): void {
        if (!audio) return
        const current = Number.isFinite(audio.volume) ? audio.volume * 100 : 0
        const cap = delta < 0 ? Math.max(100, current) : 100
        audio.volume = Math.max(0, Math.min(cap, current + delta)) / 100
    }

    function setVolume(percent: real) {
        if (audio) audio.volume = volumePercent(percent) / 100
    }
    function toggleMute() {
        if (audio) audio.muted = !audio.muted
    }
    function setInputVolume(percent: real) {
        if (inputAudio) inputAudio.volume = volumePercent(percent) / 100
    }
    function toggleInputMute() {
        if (inputAudio) inputAudio.muted = !inputAudio.muted
    }
    function selectSoundOutput(output: PwNode) {
        if (soundOutputs.includes(output)) Pipewire.preferredDefaultAudioSink = output
    }
    function selectSoundInput(input: PwNode) {
        if (soundInputs.includes(input)) Pipewire.preferredDefaultAudioSource = input
    }
}
