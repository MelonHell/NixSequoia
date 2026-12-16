import QtQuick

// Instantiates every URL given after "--" and exits non-zero if any of them does not load.
Item {
    id: root
    width: 800
    height: 600

    Component.onCompleted: {
        const urls = Qt.application.arguments.slice(Qt.application.arguments.indexOf("--") + 1)
        let failed = false
        for (const url of urls) {
            const component = Qt.createComponent(url)
            if (component.status !== Component.Ready) {
                console.error("FAIL " + url + ": " + component.errorString())
                failed = true
                continue
            }
            const object = component.createObject(root)
            // Types with required properties cannot be created bare: they are compiled and their imports are resolved by now.
            if (object === null && component.errorString().indexOf("Required property") < 0) {
                console.error("FAIL " + url + ": " + component.errorString())
                failed = true
            } else {
                console.log("loaded " + url)
            }
        }
        Qt.exit(failed ? 1 : 0)
    }
}
