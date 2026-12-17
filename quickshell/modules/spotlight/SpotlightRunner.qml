import QtQml
import QtQml.Models
import Quickshell
import org.kde.plasma.private.kicker as Kicker
import qs.design
import qs.i18n

Scope {
    id: search

    required property string request
    required property string runnerId
    required property string kind
    required property int limit
    readonly property bool searching: request !== "" && (debounce.running || runner.querying)
    readonly property var results: request !== "" && request === finishedRequest ? matches : []

    property string finishedRequest: ""
    property var matches: []

    onRequestChanged: {
        finishedRequest = ""
        if (request === "") {
            debounce.stop()
            runner.query = ""
        } else {
            debounce.restart()
        }
    }

    function showMatches() {
        if (request === "" || runner.query !== request || runner.querying || debounce.running) return

        const selected = []
        const ids = new Set()
        for (let row = 0; row < rows.count && selected.length < limit; ++row) {
            const result = rows.objectAt(row)?.result
            if (!result || ids.has(result.id)) continue
            ids.add(result.id)
            selected.push(result)
        }
        matches = selected
        finishedRequest = request
    }

    function openFile(id: string): bool {
        if (kind !== "file" || request !== finishedRequest) return false

        // The runner can update or remove rows after a query completes.
        for (let row = 0; row < rows.count; ++row) {
            if (rows.objectAt(row)?.result?.id === id) {
                return rows.model.trigger(row, "", null)
            }
        }
        return false
    }

    Timer {
        id: debounce
        interval: Theme.delay.debounce
        onTriggered: {
            if (runner.query === search.request) Qt.callLater(search.showMatches)
            else runner.query = search.request
        }
    }

    Kicker.RunnerModel {
        id: runner
        // With no enabled runners, the unmerged model has no rows.
        runners: [search.runnerId]
        mergeResults: false
        onCountChanged: if (count === 0) search.finishedRequest = ""
        onQueryFinished: Qt.callLater(search.showMatches)
    }

    Instantiator {
        id: rows
        model: runner.count > 0 ? runner.modelForRow(0) : null
        // Read Kicker's named roles instead of relying on its private role numbers.
        delegate: QtObject {
            required property var model
            readonly property var result: {
                const title = model.display || ""
                const url = String(model.url || "")
                const file = search.kind === "file"
                if (!title || (file && !url.startsWith("file:///"))) return null
                const calcSubtitle = [runner.query, I18n.strings.spotlightCopyHint].filter(Boolean).join(" · ")
                return {
                    id: file ? "file:" + url : "calculation:" + runner.query,
                    kind: search.kind,
                    title,
                    subtitle: file ? (model.description || "") : calcSubtitle,
                    fileUrl: file ? url : "",
                    icon: model.decoration || (file ? "text-x-generic" : "accessories-calculator")
                }
            }
        }
    }
}
