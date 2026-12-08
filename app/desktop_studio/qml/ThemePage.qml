import QtQuick
import org.kde.kirigami as Kirigami

Kirigami.Page {
    title: "Theme"

    Kirigami.PlaceholderMessage {
        anchors.centerIn: parent
        width: parent.width - Kirigami.Units.gridUnit * 4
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
}
