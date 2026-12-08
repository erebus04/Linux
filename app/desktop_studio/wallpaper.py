"""Wallpaper-Seite: Auswahl, Vorschaubilder und Aufruf von scripts/ultrawide-wallpaper.sh.

Die Auswahl (Name, Beschreibung, Verschiebung des Ausschnitts) wird direkt aus dem
CATALOG im Skript gelesen, damit es nur eine Stelle gibt, an der sie gepflegt wird.
"""

import re
from pathlib import Path

from PySide6.QtCore import Property, QObject, Qt, QUrl, Signal, Slot
from PySide6.QtGui import QImage

from . import mikos, paths
from .runner import ScriptRunner

SCRIPT = paths.SCRIPTS_DIR / "ultrawide-wallpaper.sh"
CATALOG_LINE = re.compile(r'^\s*"([^"|]+)\|([^"|]*)\|(-?\d+)"\s*$')
TARGET_W = 5120                     # Breite, auf die sich die Verschiebung im Skript bezieht
THUMB_W, THUMB_H = 640, 180         # 32:9


def read_catalog(script: Path = SCRIPT) -> list[dict]:
    items, inside = [], False
    for line in script.read_text(encoding="utf-8").splitlines():
        if line.startswith("CATALOG=("):
            inside = True
            continue
        if inside:
            if line.strip() == ")":
                break
            match = CATALOG_LINE.match(line)
            if match:
                name, desc, shift = match.groups()
                items.append({"name": name, "description": desc, "shift": int(shift)})
    return items


def find_source(name: str) -> Path | None:
    for ext in ("png", "jpg", "jpeg", "webp"):
        candidate = paths.WALLPAPER_SRC / f"{name}.{ext}"
        if candidate.is_file():
            return candidate
    return None


def make_thumbnail(src: Path, shift: int, out: Path) -> bool:
    """Schneidet wie das Skript einen 32:9-Ausschnitt aus und speichert ihn verkleinert."""
    img = QImage(str(src))
    if img.isNull():
        return False
    sw, sh = img.width(), img.height()
    crop_h = round(sw * THUMB_H / THUMB_W)
    if crop_h <= sh:
        y = (sh - crop_h) // 2 + round(shift * sw / TARGET_W)
        y = max(0, min(y, sh - crop_h))
        part = img.copy(0, y, sw, crop_h)
    else:
        crop_w = round(sh * THUMB_W / THUMB_H)
        part = img.copy((sw - crop_w) // 2, 0, crop_w, sh)
    out.parent.mkdir(parents=True, exist_ok=True)
    return part.scaled(THUMB_W, THUMB_H, Qt.AspectRatioMode.IgnoreAspectRatio,
                       Qt.TransformationMode.SmoothTransformation).save(str(out))


class WallpaperBackend(QObject):
    itemsChanged = Signal()

    def __init__(self, parent: QObject | None = None) -> None:
        super().__init__(parent)
        self._runner = ScriptRunner(self)
        self._runner.finished.connect(lambda _code: self.refresh())
        self._items: list[dict] = []
        self._installed = False
        self._mikos = False
        self.refresh()

    def _get_items(self) -> list:
        return self._items

    def _get_installed(self) -> bool:
        return self._installed

    def _get_runner(self) -> QObject:
        return self._runner

    def _get_mikos(self) -> bool:
        return self._mikos

    items = Property("QVariantList", _get_items, notify=itemsChanged)
    mikos = Property(bool, _get_mikos, notify=itemsChanged)
    sourceInstalled = Property(bool, _get_installed, notify=itemsChanged)
    runner = Property(QObject, _get_runner, constant=True)

    @Slot()
    def refresh(self) -> None:
        items = []
        self._installed = paths.WALLPAPER_SRC.is_dir()
        values = mikos.defaults()
        self._mikos = bool(values)
        if self._mikos:
            # MikOS: die Vorgabe zuerst; ausgewählt wird sie über den Namen "mikos"
            preview = ""
            image = mikos.wallpaper_image(values.get("WALLPAPER_PATH", ""))
            if image:
                thumb = paths.CACHE_DIR / "thumbs" / f"mikos_{image.stem}_{int(image.stat().st_mtime)}.png"
                if thumb.is_file() or make_thumbnail(image, 0, thumb):
                    preview = QUrl.fromLocalFile(str(thumb)).toString()
            items.append({"name": "mikos",
                          "description": f"{values.get('WALLPAPER_NAME', 'MikOS')} – MikOS-Vorgabe",
                          "preview": preview})
        for entry in read_catalog():
            preview = ""
            src = find_source(entry["name"])
            if src:
                thumb = paths.CACHE_DIR / "thumbs" / f"{entry['name']}_{entry['shift']}.png"
                if thumb.is_file() or make_thumbnail(src, entry["shift"], thumb):
                    preview = QUrl.fromLocalFile(str(thumb)).toString()
            items.append({"name": entry["name"], "description": entry["description"], "preview": preview})
        self._items = items
        self.itemsChanged.emit()

    @Slot(str, result=str)
    def toLocalPath(self, url: str) -> str:
        return QUrl(url).toLocalFile() or url

    @Slot(str, bool, bool, bool, int, float, result=bool)
    def apply(self, target: str, desktop: bool, lock: bool, sddm: bool, blur: int, dim: float) -> bool:
        """target ist ein Name aus dem Katalog oder ein Pfad zu einem eigenen Bild."""
        if not target:
            return False
        if self._mikos:
            sddm = False   # Anmeldebildschirm gehört auf MikOS dem Paket mikos-sddm
        args = [target, "--blur", str(int(blur)), "--dim", f"{dim:.2f}"]
        if not desktop:
            args.append("--no-desktop")
        if not lock:
            args.append("--no-lock")
        if not sddm:
            args.append("--no-sddm")
        return self._runner.start(SCRIPT, args)
