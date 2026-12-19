pragma Singleton
import QtQml
import Quickshell
import qs.i18n.catalogs

QtObject {
    readonly property var catalogs: ({ ru: Russian, en: English })
    readonly property list<string> languages: Object.keys(catalogs)
    // Follow the system/KDE session locale (LANGUAGE from plasma-localerc, then POSIX LC_*/LANG, then Qt.locale).
    readonly property string language: {
        const posixLocale = Quickshell.env("LC_ALL") || Quickshell.env("LC_MESSAGES") || Quickshell.env("LANG") || ""
        const candidates = []
        const isPosixC = posixLocale === "C" || posixLocale === "POSIX" || posixLocale.startsWith("C.")
        const languageList = Quickshell.env("LANGUAGE") || ""
        if (!isPosixC && languageList) {
            for (const entry of languageList.split(":"))
                if (entry) candidates.push(entry)
        }
        if (posixLocale) candidates.push(posixLocale)
        const qtLocale = Qt.locale().name || ""
        if (qtLocale) candidates.push(qtLocale)
        for (const candidate of candidates) {
            const code = candidate.toLowerCase().split(/[_.\-@]/)[0]
            if (languages.includes(code)) return code
        }
        return "en"
    }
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

    onLanguageChanged: Qt.uiLanguage = language
    Component.onCompleted: Qt.uiLanguage = language
}
