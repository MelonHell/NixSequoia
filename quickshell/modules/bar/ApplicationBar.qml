import QtQuick
import QtQuick.Controls.Basic as Controls
import Sequoia.Launcher
import Quickshell
import org.kde.plasma.private.sessions
import qs.design
import qs.i18n
import qs.services
import qs.modules.statusitems

Controls.MenuBar {
    id: bar
    required property StatusPopupController popupController
    signal applicationsRequested()
    signal aboutRequested()
    signal forceQuitRequested()
    readonly property string userName: Quickshell.env("USER") || ""
    background: null
    padding: 0
    readonly property int labelGap: Theme.metrics.menuBarLabelGap
    readonly property bool menuVisible: count >= 0 && Array.from(menus).some(menu => menu.visible)
    property bool menuSession: false
    spacing: 0
    height: Theme.metrics.menuBarHeight

    function beginMenuSession(): void {
        if (menuSession) return
        popupController.show(bar)
        ApplicationMenu.beginMenu(bar, PopupFocus.activeWindowId || PopupFocus.previousWindowId)
        menuSession = true
    }

    function endMenuSession(): void {
        if (menuVisible || !menuSession) return
        menuSession = false
        ApplicationMenu.endMenu(bar)
        popupController.hide(bar)
    }

    function closeMenus(): void {
        for (const menu of Array.from(menus)) {
            if (menu.visible) menu.dismiss()
        }
    }

    function windowAction(close: bool): void {
        const index = ApplicationMenu.menuWindow(bar)
        if (!index?.valid) return
        PopupFocus.forget()
        // Let KWin choose the next window after this one is minimized or closed.
        ApplicationMenu.tasks.requestActivate(index)
        if (close) ApplicationMenu.tasks.requestClose(index)
        else ApplicationMenu.tasks.requestToggleMinimized(index)
    }

    // A native hover switch closes one window before it opens the next.
    onMenuVisibleChanged: if (!menuVisible) Qt.callLater(endMenuSession)
    Component.onDestruction: {
        if (menuSession) ApplicationMenu.endMenu(bar)
        popupController?.hide(bar)
    }

    delegate: Controls.MenuBarItem {
        id: heading
        readonly property bool popupActive: menu?.contentItem?.Window.window?.active ?? false
        onPopupActiveChanged: if (popupActive) PopupFocus.capture(bar)
        height: bar.height
        hoverEnabled: true
        padding: 0
        // Basic.MenuBarItem sets asymmetric side paddings explicitly.
        leftPadding: bar.labelGap / 2
        rightPadding: leftPadding
        implicitWidth: implicitContentWidth + leftPadding + rightPadding
        font: Theme.fontOf(menu === systemMenu ? Theme.type.barSymbol : Theme.type.body,
            menu === current ? Theme.type.weight.bold : Theme.type.weight.medium)
        Accessible.name: menu === systemMenu ? I18n.strings.systemMenu : text
        // Wayland places the popup at the edge of the heading. Inset its glass
        // and content together so that the gap also stays outside the blur region.
        onMenuChanged: {
            if (!menu) return
            menu.topInset = Theme.metrics.menuBarPopupGap
            // The popup grab receives the second press even when it lands on the heading.
            menu.opener = heading
        }
        Connections {
            target: heading.menu
            function onAboutToShow() { bar.beginMenuSession() }
            function onOpened() { if (heading.popupActive) PopupFocus.capture(bar) }
        }
        contentItem: Item {
            implicitWidth: heading.menu === systemMenu ? 14 : Math.ceil(metrics.tightBoundingRect.width)
            TextMetrics { id: metrics; text: heading.text; font: heading.font }
            StatusSymbol {
                visible: heading.menu === systemMenu
                anchors.centerIn: parent
                anchors.verticalCenterOffset: -0.5
                symbol: "apple"
                scale: 0.92
                color: Theme.palette.text.label
            }
            Text {
                visible: heading.menu !== systemMenu
                // Use ink bounds for horizontal spacing. All words share a text baseline.
                x: Math.round((parent.width - metrics.tightBoundingRect.width) / 2 - metrics.tightBoundingRect.x)
                y: Theme.menuBarBaseline - baselineOffset
                text: heading.text
                textFormat: Text.PlainText
                font: heading.font
                color: Theme.palette.text.label
            }
        }
        background: BarButtonBackground {
            active: !!heading.menu?.visible || heading.visualFocus
        }
    }
    SessionManagement { id: session }
    component SessionItem: ShellMenuItem {
        required property bool available
        visible: available
    }
    ShellMenu {
        id: systemMenu
        title: "\uf8ff"
        ShellMenuItem { text: I18n.strings.aboutComputer; onTriggered: bar.aboutRequested() }
        ShellMenuSeparator {}
        ShellMenuItem { text: I18n.strings.systemSettings; onTriggered: ApplicationLauncher.launch("systemsettings") }
        ShellMenuItem { text: I18n.strings.applications; onTriggered: bar.applicationsRequested() }
        RadioMenu {
            title: I18n.strings.language
            labels: I18n.languages.map(code => I18n.catalogs[code].nativeName)
            current: I18n.languages.indexOf(I18n.language)
            onPicked: index => I18n.selectLanguage(I18n.languages[index])
        }
        ShellMenuSeparator {}
        ShellMenuItem { text: I18n.strings.forceQuitMenu; onTriggered: bar.forceQuitRequested() }
        ShellMenuSeparator {}
        SessionItem { available: session.canSuspend; text: I18n.strings.sleep; onTriggered: { PopupFocus.forget(); session.suspend() } }
        SessionItem { available: session.canReboot; text: I18n.strings.restart; onTriggered: { PopupFocus.forget(); session.requestReboot(SessionManagement.ForcePrompt) } }
        SessionItem { available: session.canShutdown; text: I18n.strings.shutDown; onTriggered: { PopupFocus.forget(); session.requestShutdown(SessionManagement.ForcePrompt) } }
        ShellMenuSeparator {}
        SessionItem { available: session.canLock; text: I18n.strings.lockScreen; onTriggered: { PopupFocus.forget(); session.lock() } }
        SessionItem {
            available: session.canLogout
            text: bar.userName ? I18n.strings.logOutUser.arg(bar.userName) : I18n.strings.logOut
            onTriggered: { PopupFocus.forget(); session.requestLogout(SessionManagement.ForcePrompt) }
        }
    }
    ShellMenu {
        id: current
        title: ApplicationMenu.name || I18n.strings.desktop
        ShellMenuItem {
            text: ApplicationMenu.hasWindow ? I18n.strings.minimize : I18n.strings.openInDolphin
            onTriggered: {
                if (ApplicationMenu.hasWindow) bar.windowAction(false)
                else ApplicationLauncher.launch("org.kde.dolphin")
            }
        }
        ShellMenuItem {
            visible: ApplicationMenu.hasWindow
            text: I18n.strings.closeWindow
            onTriggered: bar.windowAction(true)
        }
    }
    DynamicMenu {
        host: bar
        offset: 2
        submenus: true
        model: ApplicationMenu.hasWindow ? 0 : 3
        delegate: DesktopMenu {
            required property int index
            section: index
            onApplicationsRequested: bar.applicationsRequested()
        }
    }
    ScriptModel {
        id: headings
        objectProp: "id"
        values: ApplicationMenu.headings.filter(item => item.visible && item.submenu)
    }
    DynamicMenu {
        host: bar
        offset: 2
        submenus: true
        model: headings
        delegate: ExportedMenu {
            required property var modelData
            title: modelData.text
            enabled: modelData.enabled
            generation: ApplicationMenu.version
            nodeId: modelData.id
        }
    }
}
