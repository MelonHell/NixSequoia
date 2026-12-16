from pathlib import Path
import sys


def insert(path, anchor, text):
    content = path.read_text()
    if content.count(anchor) != 1:
        raise ValueError(f"Expected one insertion point in {path.name}: {anchor}")
    path.write_text(content.replace(anchor, anchor + "\n" + text))


root = Path(sys.argv[1])
insert(root / "shell.qml", "    property string lastSpotlightOutput: \"\"", """
    IpcHandler {
        target: "smoke"
        function ready(): string { return "ready" }
        function state(): string {
            return JSON.stringify({
                docks: outputs.instances.map(output => output.smokeDock.smokeLaunchers()),
                screens: outputs.instances.map(output => output.smokeDock.screen.name),
                bars: outputs.instances.filter(output => output.smokeBar.visible).length,
                folders: DockFolders.ordered.values.map(folder => String(folder.folderUrl)),
                spotlight: spotlight.visible,
                calculation: spotlight.smokeCalculation(),
                selected: spotlight.smokeSelected(),
                fileIndexingDisabled: spotlight.smokeFileIndexingDisabled
            })
        }
        function search(query: string): void {
            shell.openSpotlight(ScreenService.connectedScreens[0], "search")
            spotlight.smokeSearch = query
        }
        function pin(id: string): void {
            TaskService.pin(id)
            spotlight.close()
        }
        function unpin(id: string): void {
            TaskService.tasks.requestRemoveLauncher(TaskService.launcherFor(id))
        }
        function move(from: int, to: int): void {
            outputs.instances[0].smokeDock.smokeMove(from, to)
        }
    }
""")
insert(root / "shell.qml", "    Variants {", "        id: outputs")
insert(root / "shell.qml", "            id: display", """
            property alias smokeDock: smokeDock
            property alias smokeBar: smokeBar
""")
insert(root / "shell.qml", "            DockWindow {", "                id: smokeDock")
insert(root / "shell.qml", "            StatusBar {", "                id: smokeBar")
insert(root / "modules/dock/DockWindow.qml", "    id: panel", """
    function smokeLaunchers(): var {
        return Array.from({length: taskItems.count}, (_, index) =>
            String(taskItems.itemAt(index)?.launcher || ""))
    }
    function smokeMove(from: int, to: int): void {
        const tile = taskItems.itemAt(to)
        panel.moveTask(from, tile.mapToGlobal(tile.width / 2, 0).x)
    }
""")
insert(root / "modules/spotlight/Spotlight.qml", "    id: spotlight", """
    property alias smokeSearch: search.text
    readonly property alias smokeFileIndexingDisabled: finder.fileIndexingDisabled
    function smokeCalculation(): bool {
        return finder.results.some(entry => entry.kind === "calculation")
    }
    function smokeSelected(): string {
        return results.currentItem?.modelData.id ?? ""
    }
""")
