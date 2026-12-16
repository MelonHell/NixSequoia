import QtQuick
import "../../design"

RecursiveMenu {
    id: branch
    required property var presenter
    required property var nativeMenu
    adapter: QActionMenuAdapter {
        presenter: branch.presenter
        nativeMenu: branch.nativeMenu
    }
}
