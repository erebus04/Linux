import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import QtQuick.Dialogs
import org.kde.kirigami as Kirigami

Kirigami.ScrollablePage {
    id: page

    title: "Wallpaper"

    // Vorauswahl: auf MikOS die MikOS-Vorgabe, sonst "small" (passt am besten zu Nord)
    property string selected: wallpaperBackend.mikos ? "mikos" : "small"
    property string customPath: ""
    readonly property string target: customPath !== "" ? customPath : selected
    readonly property bool busy: wallpaperBackend.runner.busy
    // Auf MikOS gehört der Anmeldebildschirm dem Paket mikos-sddm
    readonly property bool sddmAllowed: !wallpaperBackend.mikos

    actions: [
        Kirigami.Action {
            text: "Eigenes Bild …"
            icon.name: "document-open"
            enabled: !page.busy
            onTriggered: fileDialog.open()
        },
        Kirigami.Action {
            text: "Anwenden"
            icon.name: "dialog-ok-apply"
            enabled: !page.busy && page.target !== ""
                     && (desktopBox.checked || lockBox.checked || (page.sddmAllowed && sddmBox.checked))
            onTriggered: wallpaperBackend.apply(page.target, desktopBox.checked, lockBox.checked,
                                                page.sddmAllowed && sddmBox.checked,
                                                blurSlider.value, dimSlider.value)
        }
    ]

    ColumnLayout {
        spacing: Kirigami.Units.largeSpacing

        Kirigami.InlineMessage {
            Layout.fillWidth: true
            visible: wallpaperBackend.mikos
            type: Kirigami.MessageType.Information
            text: "MikOS: Der Anmeldebildschirm gehört zu MikOS und bleibt unverändert. "
                  + "Desktop und Sperrbildschirm kannst du frei wählen – „mikos“ ist die Vorgabe."
        }

        Kirigami.InlineMessage {
            Layout.fillWidth: true
            visible: !wallpaperBackend.sourceInstalled
            type: Kirigami.MessageType.Information
            text: "Das Paket archlinux-wallpaper ist noch nicht installiert. Es wird beim ersten "
                  + "Anwenden mitinstalliert, danach erscheinen hier die Vorschaubilder."
        }

        Kirigami.InlineMessage {
            Layout.fillWidth: true
            visible: page.customPath !== ""
            type: Kirigami.MessageType.Positive
            text: "Eigenes Bild: " + page.customPath + " – wird auf 5120×1440 zugeschnitten."
            actions: [
                Kirigami.Action {
                    text: "Verwerfen"
                    icon.name: "edit-undo"
                    onTriggered: page.customPath = ""
                }
            ]
        }

        GridLayout {
            Layout.fillWidth: true
            columns: Math.max(1, Math.floor(page.width / (Kirigami.Units.gridUnit * 22)))
            rowSpacing: Kirigami.Units.largeSpacing
            columnSpacing: Kirigami.Units.largeSpacing

            Repeater {
                model: wallpaperBackend.items

                delegate: Kirigami.AbstractCard {
                    id: card

                    required property var modelData

                    Layout.fillWidth: true
                    checkable: true
                    checked: page.customPath === "" && page.selected === modelData.name
                    enabled: !page.busy
                    onClicked: {
                        page.customPath = ""
                        page.selected = modelData.name
                    }

                    contentItem: ColumnLayout {
                        spacing: Kirigami.Units.smallSpacing

                        Image {
                            Layout.fillWidth: true
                            Layout.preferredHeight: width * 180 / 640
                            source: card.modelData.preview
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            visible: card.modelData.preview !== ""
                        }
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: width * 180 / 640
                            visible: card.modelData.preview === ""
                            color: Kirigami.Theme.alternateBackgroundColor
                            Kirigami.Icon {
                                anchors.centerIn: parent
                                source: "image-missing"
                                width: Kirigami.Units.iconSizes.large
                                height: width
                            }
                        }
                        Kirigami.Heading {
                            level: 4
                            text: card.modelData.name
                        }
                        QQC2.Label {
                            Layout.fillWidth: true
                            wrapMode: Text.WordWrap
                            text: card.modelData.description
                            color: Kirigami.Theme.disabledTextColor
                        }
                    }
                }
            }
        }

        Kirigami.FormLayout {
            Layout.fillWidth: true
            enabled: !page.busy

            QQC2.CheckBox {
                id: desktopBox
                Kirigami.FormData.label: "Setzen als:"
                text: "Desktop-Hintergrund"
                checked: true
            }
            QQC2.CheckBox {
                id: lockBox
                text: "Sperrbildschirm"
                checked: true
            }
            QQC2.CheckBox {
                id: sddmBox
                visible: page.sddmAllowed
                text: "Anmeldebildschirm (SilentSDDM)"
                checked: page.sddmAllowed
            }
            RowLayout {
                Kirigami.FormData.label: "Weichzeichner im Login:"
                visible: page.sddmAllowed
                enabled: sddmBox.checked
                QQC2.Slider {
                    id: blurSlider
                    from: 0; to: 64; stepSize: 2; value: 24
                    Layout.preferredWidth: Kirigami.Units.gridUnit * 12
                }
                QQC2.Label { text: blurSlider.value === 0 ? "aus" : blurSlider.value }
            }
            RowLayout {
                Kirigami.FormData.label: "Abdunkeln im Login:"
                visible: page.sddmAllowed
                enabled: sddmBox.checked
                QQC2.Slider {
                    id: dimSlider
                    from: -0.6; to: 0; stepSize: 0.05; value: -0.15
                    Layout.preferredWidth: Kirigami.Units.gridUnit * 12
                }
                QQC2.Label { text: Math.round(-dimSlider.value * 100) + " %" }
            }
        }

        LogView {
            Layout.fillWidth: true
            runner: wallpaperBackend.runner
        }

        FileDialog {
            id: fileDialog
            title: "Eigenes Bild wählen"
            nameFilters: ["Bilder (*.png *.jpg *.jpeg *.webp)"]
            onAccepted: page.customPath = wallpaperBackend.toLocalPath(selectedFile.toString())
        }
    }
}
