import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

Kirigami.ScrollablePage {
    id: page

    title: "Layout"

    // Vorauswahl: auf MikOS das MikOS-Standardlayout, sonst "Fokus"
    property string selected: mikosBackend.active ? "mikos" : "fokus"
    readonly property bool busy: layoutBackend.runner.busy

    actions: [
        Kirigami.Action {
            text: "Rückgängig"
            icon.name: "edit-undo"
            enabled: !page.busy
            tooltip: "Letzte Sicherung zurückspielen"
            onTriggered: layoutBackend.restore()
        },
        Kirigami.Action {
            text: "Anwenden"
            icon.name: "dialog-ok-apply"
            enabled: !page.busy && page.selected !== ""
            onTriggered: layoutBackend.apply(page.selected)
        }
    ]

    ColumnLayout {
        spacing: Kirigami.Units.largeSpacing

        Kirigami.InlineMessage {
            Layout.fillWidth: true
            visible: true
            type: Kirigami.MessageType.Information
            text: "Vor jedem Wechsel wird das aktuelle Layout automatisch gesichert. "
                  + "„Rückgängig“ spielt die letzte Sicherung zurück."
                  + (mikosBackend.active ? " Auf MikOS zeigt der Startknopf in allen Layouts das MikOS-Logo." : "")
        }

        Repeater {
            model: layoutBackend.items

            delegate: QQC2.RadioDelegate {
                required property var modelData

                Layout.fillWidth: true
                enabled: !page.busy
                checked: page.selected === modelData.name
                onClicked: page.selected = modelData.name

                contentItem: ColumnLayout {
                    spacing: 0
                    QQC2.Label {
                        text: modelData.title
                        font.bold: true
                    }
                    QQC2.Label {
                        Layout.fillWidth: true
                        text: modelData.description
                        wrapMode: Text.WordWrap
                        color: Kirigami.Theme.disabledTextColor
                    }
                }
            }
        }

        LogView {
            Layout.fillWidth: true
            runner: layoutBackend.runner
        }
    }
}
