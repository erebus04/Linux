"""Startpunkt: Qt-Anwendung mit Kirigami-Oberfläche."""

import os
import sys

from PySide6.QtCore import QUrl
from PySide6.QtGui import QIcon
from PySide6.QtQml import QQmlApplicationEngine
from PySide6.QtQuickControls2 import QQuickStyle
from PySide6.QtWidgets import QApplication

from . import paths
from .layout import LayoutBackend
from .mikos import MikosBackend
from .wallpaper import WallpaperBackend

APP_ID = "io.github.erebus04.desktopstudio"


def main() -> int:
    QApplication.setApplicationName("desktop-studio")
    QApplication.setApplicationDisplayName("Desktop Studio")
    QApplication.setOrganizationDomain("github.io")
    QApplication.setDesktopFileName(APP_ID)
    if not os.environ.get("QT_QUICK_CONTROLS_STYLE"):
        QQuickStyle.setStyle("org.kde.desktop")   # sieht aus wie Plasma, folgt dem Farbschema

    app = QApplication(sys.argv)
    app.setWindowIcon(QIcon.fromTheme("preferences-desktop-theme-global"))

    wallpaper = WallpaperBackend(app)
    layout = LayoutBackend(app)
    mikos = MikosBackend(app)

    engine = QQmlApplicationEngine()
    ctx = engine.rootContext()
    ctx.setContextProperty("wallpaperBackend", wallpaper)
    ctx.setContextProperty("layoutBackend", layout)
    ctx.setContextProperty("mikosBackend", mikos)
    ctx.setContextProperty("scriptsUrl", QUrl.fromLocalFile(str(paths.SCRIPTS_DIR)).toString())
    engine.load(QUrl.fromLocalFile(str(paths.QML_DIR / "Main.qml")))
    if not engine.rootObjects():
        print("Oberfläche konnte nicht geladen werden. Sind die Pakete 'kirigami' und "
              "'qqc2-desktop-style' installiert und wird PySide6 aus den Arch-Paketen genutzt?",
              file=sys.stderr)
        return 1
    return app.exec()
