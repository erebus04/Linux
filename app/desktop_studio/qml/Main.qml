import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

Kirigami.ApplicationWindow {
    id: root

    title: "Desktop Studio"
    width: Kirigami.Units.gridUnit * 62
    height: Kirigami.Units.gridUnit * 42
    minimumWidth: Kirigami.Units.gridUnit * 36
    minimumHeight: Kirigami.Units.gridUnit * 26

    function openPage(component) {
        pageStack.clear()
        pageStack.push(component)
    }

    QQC2.ActionGroup { id: pageGroup }

    globalDrawer: Kirigami.GlobalDrawer {
        isMenu: false
        modal: false
        collapsible: true
        title: "Desktop Studio"
        titleIcon: "preferences-desktop-theme-global"

        actions: [
            Kirigami.Action {
                text: "Wallpaper"
                icon.name: "preferences-desktop-wallpaper"
                checkable: true
                checked: true
                QQC2.ActionGroup.group: pageGroup
                onTriggered: root.openPage(wallpaperPage)
            },
            Kirigami.Action {
                text: "Layout"
                icon.name: "preferences-desktop-plasma"
                checkable: true
                QQC2.ActionGroup.group: pageGroup
                onTriggered: root.openPage(layoutPage)
            },
            Kirigami.Action {
                text: "Theme"
                icon.name: "preferences-desktop-theme-global"
                checkable: true
                QQC2.ActionGroup.group: pageGroup
                onTriggered: root.openPage(themePage)
            }
        ]
    }

    pageStack.initialPage: wallpaperPage

    Component { id: wallpaperPage; WallpaperPage {} }
    Component { id: layoutPage; LayoutPage {} }
    Component { id: themePage; ThemePage {} }
}
