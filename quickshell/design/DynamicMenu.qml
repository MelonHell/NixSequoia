import QtQuick

// Builds one delegate per model entry and inserts it into a menu (items) or a menu bar (submenus).
// A model whose entries change their own kind sets selfInserting and calls attach() and detach() itself.
Instantiator {
    id: dynamic
    required property var host
    // Position of the first built entry among the host's own entries.
    property int offset: 0
    property bool submenus: false
    property bool selfInserting: false

    function attach(index: int, entry: QtObject, menu: bool): void {
        if (menu) host.insertMenu(offset + index, entry)
        else host.insertItem(offset + index, entry)
    }

    function detach(entry: QtObject, menu: bool): void {
        if (menu) host.removeMenu(entry)
        else host.removeItem(entry)
    }

    onObjectAdded: (index, object) => { if (!selfInserting) attach(index, object, submenus) }
    onObjectRemoved: (index, object) => { if (!selfInserting) detach(object, submenus) }
}
