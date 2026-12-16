pragma Singleton
import QtCore
import Quickshell
import qs.settings

Singleton {
    id: service
    readonly property string downloads: String(StandardPaths.writableLocation(StandardPaths.DownloadLocation))

    // Variants retains each folder model by URL when other folders are added or removed.
    // Its instance list is in creation order, while the trash always belongs at the end.
    readonly property ScriptModel ordered: ScriptModel {}

    Variants {
        id: folders
        model: [
            service.downloads,
            ...ShellPreferences.folders.filter((url, idx, arr) =>
                url && url !== service.downloads && url !== "trash:/" && arr.indexOf(url) === idx),
            "trash:/"
        ]
        FolderContents {
            required property string modelData
            folderUrl: modelData
            removable: !trash && folderUrl !== service.downloads
        }
        onInstancesChanged: {
            const byUrl = new Map(instances.map(folder => [folder.folderUrl, folder]))
            service.ordered.values = model.map(url => byUrl.get(url)).filter(Boolean)
        }
    }

    function add(selected: url) {
        const url = String(selected).replace(/(\/[^/]+)\/$/, "$1")
        if (url && url !== downloads && url !== "trash:/" && !ShellPreferences.folders.includes(url))
            ShellPreferences.setFolders([...ShellPreferences.folders, url])
    }
    function remove(url: string) {
        ShellPreferences.setFolders(ShellPreferences.folders.filter(folder => folder !== url))
    }
}
