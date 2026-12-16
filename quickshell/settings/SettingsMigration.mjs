// Reads the QtCore.Settings files of the old shell (shell.ini, dock.ini) into the keys of config.json and dock.json.
// Only keys that hold a usable value are returned: the rest keep the defaults of the JSON adapters.
export const hideModes = ["alwaysVisible", "dodgeWindows", "autoHide"]
export const stackViews = ["automatic", "fan", "grid", "list"]

const escapes = { n: "\n", t: "\t", r: "\r" }

// QSettings keeps the keys outside any section in [General]; a list is "a, \"b, c\"", an empty one is @Invalid().
function parseIni(text) {
    const values = new Map()
    let section = "General"
    for (const line of String(text ?? "").split(/\r?\n/)) {
        const header = line.match(/^\[(.*)\]\s*$/)
        if (header) {
            section = header[1]
            continue
        }
        const separator = line.indexOf("=")
        if (section === "General" && separator > 0 && !/^[;#]/.test(line))
            values.set(line.slice(0, separator).trim(), line.slice(separator + 1).trim())
    }
    return values
}

function stringList(raw) {
    if (raw === "@Invalid()") return []
    if (raw.startsWith("@")) return undefined
    const items = []
    let item = ""
    let quoted = false
    for (let index = 0; index < raw.length; index++) {
        const char = raw[index]
        if (char === "\\" && index + 1 < raw.length) {
            const next = raw[++index]
            item += escapes[next] ?? next
        } else if (char === '"') {
            quoted = !quoted
        } else if (char === "," && !quoted) {
            items.push(item.trim())
            item = ""
        } else {
            item += char
        }
    }
    items.push(item.trim())
    return items.filter(Boolean)
}

const integer = raw => /^-?\d+$/.test(raw ?? "") ? Number(raw) : undefined
const boolean = raw => raw === "true" ? true : raw === "false" ? false : undefined
const named = names => raw => names[integer(raw)]
const nonEmpty = raw => raw || undefined

function pick(values, parsers) {
    const result = {}
    for (const [key, parse] of Object.entries(parsers)) {
        const value = values.has(key) ? parse(values.get(key)) : undefined
        if (value !== undefined) result[key] = value
    }
    return result
}

// A settings file is a JSON object; an empty or cut-off file would be read as defaults and then overwritten.
export function isSettingsObject(text) {
    try {
        const value = JSON.parse(text)
        return typeof value === "object" && value !== null && !Array.isArray(value)
    } catch (error) {
        return false
    }
}

export function migrateSettings(shellIni, dockIni) {
    const shell = parseIni(shellIni)
    const dock = parseIni(dockIni)
    const config = Object.assign(pick(shell, { language: nonEmpty, highContrast: boolean }), pick(dock, {
        iconSize: raw => { const size = integer(raw); return size > 0 ? size : undefined },
        magnify: boolean,
        showRecent: boolean,
        windowPreviews: boolean,
        minimizedThumbnails: boolean,
        hideMode: named(hideModes),
        stackView: named(stackViews)
    }))
    const state = pick(dock, { launchers: stringList, history: stringList, folders: stringList, separators: stringList })
    // QSettings cannot tell an empty list from a missing key: without the flag an empty list means "never saved".
    if (dock.get("launchersSaved") === "true") state.launchers = state.launchers ?? []
    else if (!state.launchers?.length) delete state.launchers
    return { config, state }
}
