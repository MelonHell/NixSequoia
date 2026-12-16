import qs.design
import QtQuick
import qs.i18n
import qs.settings
import qs.services

DockMenu {
    id: settings

    RadioMenu {
        title: I18n.strings.iconSize
        labels: Array.from(settings.dock.metrics.sizePresets, size => I18n.strings.sizePixels.arg(size))
        current: Array.from(settings.dock.metrics.sizePresets).indexOf(ShellPreferences.iconSize)
        onPicked: index => ShellPreferences.setIconSize(settings.dock.metrics.sizePresets[index])
    }
    RadioMenu {
        title: I18n.strings.visibility
        labels: [I18n.strings.alwaysVisible, I18n.strings.dodgeWindows, I18n.strings.autoHide]
        current: ShellPreferences.hideMode
        onPicked: value => ShellPreferences.setHideMode(value)
    }
    ShellMenuItem {
        text: I18n.strings.magnifyIcons
        checkable: true
        checked: ShellPreferences.magnify
        onTriggered: ShellPreferences.setMagnify(checked)
    }
    ShellMenuItem {
        text: I18n.strings.showRecent
        checkable: true
        checked: ShellPreferences.showRecent
        onTriggered: ShellPreferences.setShowRecent(checked)
    }
    ShellMenuItem {
        text: I18n.strings.windowPreviews
        checkable: true
        checked: ShellPreferences.windowPreviews
        onTriggered: ShellPreferences.setWindowPreviews(checked)
    }
    ShellMenuItem {
        text: I18n.strings.minimizedThumbnails
        checkable: true
        checked: ShellPreferences.minimizedThumbnails
        onTriggered: ShellPreferences.setMinimizedThumbnails(checked)
    }
    ShellMenuItem {
        text: I18n.strings.highContrast
        checkable: true
        checked: ShellPreferences.highContrast
        onTriggered: ShellPreferences.setHighContrast(checked)
    }
    RadioMenu {
        title: I18n.strings.folderView
        labels: [I18n.strings.automatic, I18n.strings.fan, I18n.strings.grid, I18n.strings.list]
        current: ShellPreferences.stackView
        onPicked: value => ShellPreferences.setStackView(value)
    }
    ShellMenuItem { text: I18n.strings.addFolder; onTriggered: settings.dock.chooseFolder() }
}
