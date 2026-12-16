import QtQuick
import QtQuick.Layouts
import Quickshell.Networking
import qs.design
import qs.i18n
import qs.services

ColumnLayout {
    id: page
    signal wifiRequested()
    signal dismissRequested()
    spacing: 4

    ShellStatusText {
        text: I18n.strings.primaryConnection.arg(I18n.networkName(NetworkStatus.networkName, NetworkStatus.networkIcon))
    }
    Repeater {
        model: NetworkStatus.devices

        ShellText {
            required property NetworkDevice modelData
            readonly property string kind: modelData.type === DeviceType.Wifi ? I18n.strings.wifi : I18n.strings.wiredNetwork
            readonly property string profile: modelData.networks.values.find(network => network.connected)?.name ?? ""
            Layout.fillWidth: true
            text: [kind, modelData.name, profile || (modelData.connected ? I18n.strings.connected : I18n.strings.disconnected)]
                .filter(Boolean).join(" · ")
            elide: Text.ElideRight
        }
    }
    ShellActionRow {
        visible: !!NetworkStatus.wifi
        text: I18n.strings.wifi
        onClicked: page.wifiRequested()
    }
    ShellActionRow {
        text: I18n.strings.networkSettings
        onClicked: {
            page.dismissRequested()
            SystemStatus.settings("kcm_networkmanagement")
        }
    }
}
