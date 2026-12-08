import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

Kirigami.ScrollablePage {
    id: page

    title: "Theme"

    readonly property bool busy: mikosBackend.runner.busy

    // Auf MikOS: Design kommt aus den MikOS-Paketen; die App zeigt die Vorgaben an und
    // stellt sie nur über den MikOS-Befehl wieder her – eigene Theme-Kopien legt sie nicht an.
    actions: mikosBackend.active ? mikosActions : []

    property list<Kirigami.Action> mikosActions: [
        Kirigami.Action {
            text: "Stand anzeigen"
            icon.name: "documentinfo"
            enabled: !page.busy
            tooltip: mikosBackend.infoCommand
            onTriggered: mikosBackend.showInfo()
        },
        Kirigami.Action {
            text: "MikOS-Design wiederherstellen"
            icon.name: "edit-reset"
            enabled: !page.busy
            tooltip: mikosBackend.applyCommand
            onTriggered: mikosBackend.applyDesign()
        }
    ]

    ColumnLayout {
        spacing: Kirigami.Units.largeSpacing

        Kirigami.PlaceholderMessage {
            Layout.fillWidth: true
            Layout.topMargin: Kirigami.Units.gridUnit * 4
            visible: !mikosBackend.active
            icon.name: "preferences-desktop-theme-global"
            text: "Theme-Einrichtung folgt in Schritt 6"
            explanation: "Colloid, SDDM und SilentSDDM brauchen Root-Rechte und bekommen dafür einen "
                         + "eigenen Polkit-Helper. Bis dahin im Terminal: scripts/colloid-nord-setup.sh"
            helpfulAction: Kirigami.Action {
                text: "Skript-Ordner öffnen"
                icon.name: "folder-open"
                onTriggered: Qt.openUrlExternally(scriptsUrl)
            }
        }

        Kirigami.InlineMessage {
            Layout.fillWidth: true
            visible: mikosBackend.active
            type: Kirigami.MessageType.Information
            text: "Auf MikOS kommt das Design aus den MikOS-Paketen. Desktop Studio zeigt die Vorgaben an "
                  + "und ändert nichts daran. „MikOS-Design wiederherstellen“ setzt Farben, Stil, Symbole "
                  + "und Fensterrahmen für deinen Benutzer auf die Vorgabe zurück; deine Leisten bleiben."
        }

        Kirigami.InlineMessage {
            Layout.fillWidth: true
            visible: mikosBackend.active && !mikosBackend.versionSupported
            type: Kirigami.MessageType.Warning
            text: "Die MikOS-Vorgaben haben eine neuere Fassung, als diese App kennt. "
                  + "Angezeigte Werte können unvollständig sein – bitte Desktop Studio aktualisieren."
        }

        Kirigami.FormLayout {
            Layout.fillWidth: true
            visible: mikosBackend.active

            Kirigami.Separator {
                Kirigami.FormData.isSection: true
                Kirigami.FormData.label: "MikOS-Vorgaben"
            }

            Repeater {
                model: mikosBackend.designRows
                delegate: QQC2.Label {
                    required property var modelData
                    Kirigami.FormData.label: modelData.label + ":"
                    text: modelData.value
                    textFormat: Text.PlainText
                }
            }

            RowLayout {
                Kirigami.FormData.label: "Akzentfarbe:"
                visible: mikosBackend.accentColor !== ""
                Rectangle {
                    width: Kirigami.Units.iconSizes.small
                    height: width
                    radius: width / 4
                    color: mikosBackend.accentColor !== "" ? mikosBackend.accentColor : "transparent"
                }
                QQC2.Label { text: mikosBackend.accentColor }
            }
        }

        LogView {
            Layout.fillWidth: true
            runner: mikosBackend.runner
        }
    }
}
