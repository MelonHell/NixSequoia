const interfacePrefix = "PipeWire:Interface:"
const trackedTypes = ["Node", "Port", "Client", "Device", "Link"]

export function captureGraph(desktopLabel, wrappedLabel, ownPid) {
    const objects = new Map()
    function emptyDetails() {
        return { microphone: [], camera: [], screen: [] }
    }

    function props(id) {
        return objects.get(Number(id))?.info?.props ?? {}
    }

    function enabled(value) {
        return value === true || value === "true"
    }

    function captureKind(source, target, port) {
        const sourceClass = source["media.class"]
        const targetClass = target["media.class"]
        if (enabled(port["port.monitor"]) || enabled(target["stream.capture.sink"]))
            return ""

        const device = props(source["device.id"])
        const api = source["device.api"] || device["device.api"]
        if (sourceClass === "Audio/Source" && targetClass === "Stream/Input/Audio") {
            const category = target["media.category"]
            if (category === "Monitor" || category === "Manager"
                    || target["media.name"]?.toLowerCase() === "peak detect"
                    || enabled(source["node.virtual"])
                    || source["node.name"]?.endsWith(".monitor"))
                return ""
            return api === "alsa" || api === "bluez5" ? "microphone" : ""
        }

        const client = props(source["client.id"])
        const name = source["media.name"] || source["node.name"] || ""
        const binary = client["application.process.binary"] || source["application.process.binary"]
        // KWin publishes an output stream even without a Screen media role.
        // Older streams have no media class until their video format is negotiated.
        if (name.startsWith("kwin-screencast-")
                && (!sourceClass || sourceClass === "Stream/Output/Video" || sourceClass === "Video/Source")
                && (binary === "kwin_wayland" || binary === ".kwin_wayland-wrapped"))
            return "screen"

        if ((sourceClass === "Video/Source" || sourceClass === "Stream/Output/Video")
                && (api === "v4l2" || api === "libcamera" || source["media.role"] === "Camera"))
            return "camera"
        return ""
    }

    function labelFor(source, target, kind) {
        const client = props(target["client.id"])
        const appId = target["application.id"] || client["application.id"]
        const appName = target["application.name"] || client["application.name"]
        const binary = client["application.process.binary"] || target["application.process.binary"]
        const desktopName = typeof appId === "string" ? desktopLabel(appId.replace(/\.desktop$/, "")) : ""
        if (desktopName)
            return desktopName

        // Nix wrappers can become the automatic PipeWire application name.
        // Use the launcher name only for an unambiguous executable match.
        const wrapper = typeof binary === "string" && /^\.([^/]+)-wrapped$/.exec(binary)
        if (wrapper && (!appName || appName === binary)) {
            const inferred = wrappedLabel(wrapper[1])
            if (inferred) return inferred
        }

        // The compositor's stream name may identify a captured window.
        const label = appName || appId || binary || (kind === "screen" ? "" : source["node.description"]) || ""
        return typeof label === "string" ? label.trim() : ""
    }

    function update(batch) {
        let changed = false
        for (const object of batch) {
            if (object.info === null) {
                changed = objects.delete(object.id) || changed
            } else if (object.type?.startsWith(interfacePrefix)
                    && trackedTypes.includes(object.type.slice(interfacePrefix.length))) {
                // Node parameter arrays describe formats and controls, which
                // are irrelevant to the lifetime of a capture link.
                if (object.info) {
                    const info = Object.assign({}, object.info)
                    delete info.params
                    objects.set(object.id, { type: object.type, info })
                    changed = true
                }
            }
        }
        return changed
    }

    function refreshDetails() {
        const next = emptyDetails()
        for (const object of objects.values()) {
            if (object.type !== interfacePrefix + "Link" || object.info.state !== "active")
                continue
            const link = object.info
            const port = props(link["output-port-id"])
            const source = props(link["output-node-id"])
            const target = props(link["input-node-id"])
            const client = props(target["client.id"])
            if (ownPid > 0 && (Number(target["application.process.id"]) === ownPid
                    || Number(client["application.process.id"]) === ownPid))
                continue
            const kind = captureKind(source, target, port)
            if (!kind)
                continue
            const label = labelFor(source, target, kind)
            if (!next[kind].includes(label))
                next[kind].push(label)
        }
        for (const labels of Object.values(next))
            labels.sort()
        return next
    }

    return {
        update,
        details: refreshDetails,
        reset() { objects.clear(); return emptyDetails() }
    }
}
