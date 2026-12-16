import Sequoia.Launcher
import org.kde.private.desktopcontainment.folder as Folder

Folder.FolderModel {
    required property string folderUrl
    required property bool removable
    readonly property bool trash: folderUrl === "trash:/"
    readonly property string name: {
        const cleaned = folderUrl.replace(/^file:\/\//, "").replace(/\/+$/, "")
        const segment = cleaned.split("/").filter(Boolean).pop() || "/"
        try {
            return decodeURIComponent(segment)
        } catch (_) {
            return segment
        }
    }
    property int fileCount: 0
    url: folderUrl
    previews: true
    sortMode: 2 // KDirModel.ModifiedTime
    sortDesc: true
    sortDirsFirst: false
    usedByContainment: false
    onRowsInserted: fileCount = rowCount()
    onRowsRemoved: fileCount = rowCount()
    onModelReset: fileCount = rowCount()
    onListingCompleted: fileCount = rowCount()

    function openFolder() { ApplicationLauncher.open(url) }
    function activateFile(row: int, fileUrl: url) {
        if (trash) ApplicationLauncher.run("ktrash6", ["--restore", String(fileUrl)])
        else run(row)
    }
    function receive(urls) {
        if (urls.length) ApplicationLauncher.run("kioclient", [trash ? "move" : "copy", ...urls.map(String), folderUrl])
    }
}
