import QtQuick
import org.kde.ki18n
import org.kde.plasma.networkmanagement as Network
import org.kde.plasma.private.battery as Power

StatusIndicators {
    readonly property var signalMatch: /network-wireless-(?:connected-)?(\d+)(?:-locked)?$/.exec(connection.connectionIcon)

    foreground: SessionStyle.colors.foreground
    layoutAccessibleName: translations.i18ndc("plasma_shell_org.kde.plasma.desktop", "Button to change keyboard layout", "Switch layout")
        + (layoutDescription || layoutLabel ? " — " + (layoutDescription || layoutLabel) : "")
    batteryAccessibleName: translations.i18nd("plasma_applet_org.kde.plasma.battery", "Battery at %1%", batteryPercent)
    spacing: SessionStyle.layout.statusSpacing
    batteryPercent: batteryModel.hasInternalBatteries && batteryModel.hasCumulative ? batteryModel.percent : -1
    batteryInteractive: false
    networkInteractive: false
    networkKind: wireless.wifiSSID.length ? "wifi" : (connection.connectionIcon === "network-wired-activated" ? "wired" : "")
    networkLabel: networkKind === "wifi" ? qsTr("Wi-Fi connected") : qsTr("Ethernet connected")
    networkLevel: signalMatch ? Math.ceil(Number(signalMatch[1]) / 25) : -1
    visible: layoutLabel.length > 0 || batteryPercent >= 0 || networkKind.length > 0 || powerVisible

    KI18nContext { id: translations }
    Power.BatteryControlModel { id: batteryModel }
    Network.WirelessStatus { id: wireless }
    Network.ConnectionIcon { id: connection }
}
