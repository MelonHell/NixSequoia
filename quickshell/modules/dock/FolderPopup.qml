import QtQuick
import org.kde.kirigami as Kirigami
import qs.services
import qs.design
import qs.i18n
import qs.settings

DockPopup {
    id: stack
    required property FolderContents folder
    readonly property int viewMode: ShellPreferences.stackView
    readonly property bool fan: !folder.trash && folder.fileCount > 0 && (viewMode === ShellPreferences.Fan
        || (viewMode === ShellPreferences.Automatic && folder.fileCount <= 6))
    readonly property bool asGrid: !fan && viewMode !== ShellPreferences.List
    readonly property int columns: asGrid ? 4 : 1
    grabFocus: true
    implicitWidth: Math.max(1, Math.min((ownerScreen?.width ?? 0) - 16, grid.cellWidth * columns + 24))
    implicitHeight: Math.max(1, Math.min((ownerScreen?.height ?? 0) * 0.65, Math.max(92, grid.cellHeight *
        Math.ceil(folder.fileCount / columns)) + 60))
    Column {
        anchors.fill: parent
        anchors.margins: 10
        spacing: 4
        Row {
            width: parent.width
            ShellText {
                width: parent.width - openFolder.width
                anchors.verticalCenter: parent.verticalCenter
                text: stack.owner.title; role: ShellText.Section; elide: Text.ElideRight
            }
            CapsuleButton {
                id: openFolder; text: I18n.strings.openInDolphin
                onClicked: {
                    PopupFocus.forget()
                    stack.folder.openFolder()
                    stack.close()
                }
            }
        }
        ShellGridView {
            id: grid
            width: parent.width
            height: parent.height - y
            clip: true
            cellWidth: stack.asGrid ? 96 : 292
            cellHeight: stack.asGrid ? 86 : (stack.fan ? 56 : 42)
            verticalLayoutDirection: stack.fan ? GridView.BottomToTop : GridView.TopToBottom
            model: stack.folder
            ShellText {
                anchors.centerIn: parent
                visible: stack.folder.fileCount === 0
                text: stack.folder.errorString || (stack.folder.trash ? I18n.strings.trashIsEmpty : I18n.strings.folderIsEmpty)
            }
            delegate: ShellItemDelegate {
                id: file
                required property int index
                required property var model
                required property var decoration
                width: grid.cellWidth - 4; height: grid.cellHeight - 2
                text: model.display
                leftPadding: stack.fan ? 14 + Math.min(36, index * index) : 6
                rightPadding: stack.fan ? 22 - Math.min(18, index * 2) : 6
                cornerRadius: Theme.radius.field
                toolTip: stack.folder.trash ? I18n.strings.restoreFile.arg(model.display) : model.display
                onClicked: {
                    PopupFocus.forget()
                    stack.folder.activateFile(index, model.url)
                    stack.close()
                }
                contentItem: Item {
                    Kirigami.Icon {
                        id: fileIcon
                        anchors.horizontalCenter: stack.asGrid ? parent.horizontalCenter : undefined
                        anchors.verticalCenter: !stack.asGrid ? parent.verticalCenter : undefined
                        anchors.right: stack.fan ? parent.right : undefined
                        rotation: stack.fan ? Math.min(12, file.index * 2) : 0
                        width: stack.asGrid || stack.fan ? 42 : 28; height: width
                        source: file.decoration
                    }
                    ShellText {
                        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                        anchors.leftMargin: stack.asGrid || stack.fan ? 0 : 37
                        anchors.rightMargin: stack.fan ? 50 : 0
                        height: stack.asGrid ? 25 : parent.height
                        verticalAlignment: Text.AlignVCenter
                        horizontalAlignment: stack.asGrid ? Text.AlignHCenter : (stack.fan ? Text.AlignRight : Text.AlignLeft)
                        elide: Text.ElideMiddle
                        text: file.model.display
                    }
                }
            }
        }
    }
}
