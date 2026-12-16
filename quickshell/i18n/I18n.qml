pragma Singleton
import QtQml
import qs.i18n.catalogs
import qs.settings

QtObject {
    readonly property var catalogs: ({ ru: Russian, en: English })
    readonly property list<string> languages: Object.keys(catalogs)
    readonly property string language: languages.includes(ShellPreferences.language) ? ShellPreferences.language : "ru"
    readonly property QtObject strings: catalogs[language]

    // Text of an operation error code from a service, with the name it concerns.
    function operationError(code: string, subject: string): string {
        const text = ({
            connectFailed: I18n.strings.connectFailed,
            disconnectFailed: I18n.strings.disconnectFailed,
            connectionUnavailable: I18n.strings.connectionUnavailable,
            wifiAuthenticationFailed: I18n.strings.wifiAuthenticationFailed
        })[code]
        return text ? text.arg(subject) : ""
    }

    function networkName(name: string, icon: string): string {
        return name || (icon === "wifi" ? strings.wifi : icon === "wired" ? strings.wiredNetwork : strings.disconnected)
    }

    function selectLanguage(code: string) {
        if (languages.includes(code)) {
            ShellPreferences.setLanguage(code)
        }
    }

    onLanguageChanged: Qt.uiLanguage = language
    Component.onCompleted: Qt.uiLanguage = language
}
