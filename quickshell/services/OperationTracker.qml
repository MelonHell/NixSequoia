import QtQuick

// What a connect or disconnect in flight needs besides its device: the subject's name, the result code and the 30 s limit.
QtObject {
    id: tracker
    readonly property bool running: limit.running
    property string operationName: ""
    // A code (connectFailed, disconnectFailed, ...); I18n.operationError turns it into text.
    property string error: ""
    property string errorSubject: ""

    // The owner reacts with its own finish(), because it also has to drop the device it waits for.
    signal timedOut()

    function begin(name: string): void {
        operationName = name
        limit.restart()
    }

    function finish(code: string): void {
        limit.stop()
        error = code
        errorSubject = code ? operationName : ""
        operationName = ""
    }

    property Timer limit: Timer {
        interval: 30000
        onTriggered: tracker.timedOut()
    }
}
