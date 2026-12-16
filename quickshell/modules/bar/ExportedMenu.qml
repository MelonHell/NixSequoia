import QtQuick
import qs.design
import qs.services

RecursiveMenu {
    id: branch
    required property int nodeId
    required property int generation
    adapter: DBusMenuAdapter {
        populatedMenu: branch
        nodeId: branch.nodeId
        generation: branch.generation
    }
}
