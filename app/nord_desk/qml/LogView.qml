import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

// Zeigt die Ausgabe eines laufenden oder beendeten Skripts.
ColumnLayout {
    id: logView

    required property QtObject runner

    visible: runner.busy || runner.log.length > 0
    spacing: Kirigami.Units.smallSpacing

    RowLayout {
        Layout.fillWidth: true
        Kirigami.Heading {
            level: 4
            text: logView.runner.busy ? "Läuft …" : "Protokoll"
        }
        QQC2.BusyIndicator {
            running: logView.runner.busy
            visible: running
            Layout.preferredHeight: Kirigami.Units.iconSizes.small
            Layout.preferredWidth: Kirigami.Units.iconSizes.small
        }
        Item { Layout.fillWidth: true }
        QQC2.ToolButton {
            icon.name: "edit-clear-history"
            text: "Leeren"
            display: QQC2.AbstractButton.IconOnly
            enabled: !logView.runner.busy
            onClicked: logView.runner.clear()
            QQC2.ToolTip.text: text
            QQC2.ToolTip.visible: hovered
        }
    }

    QQC2.ScrollView {
        Layout.fillWidth: true
        Layout.preferredHeight: Kirigami.Units.gridUnit * 11

        QQC2.TextArea {
            readOnly: true
            text: logView.runner.log
            font.family: "monospace"
            wrapMode: TextEdit.Wrap
            onTextChanged: cursorPosition = length
        }
    }
}
