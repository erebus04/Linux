"""Layout-Seite: Vorlagen aus layouts/*.js über scripts/apply-layout.sh anwenden und zurücknehmen."""

from PySide6.QtCore import Property, QObject, Signal, Slot

from . import mikos, paths
from .runner import ScriptRunner

SCRIPT = paths.SCRIPTS_DIR / "apply-layout.sh"


def read_layouts() -> list[dict]:
    items = []
    values = mikos.defaults()
    if values:
        items.append({"name": "mikos", "title": "MikOS-Standard",
                      "description": "Leisten wie nach der Installation von MikOS "
                                     f"({values.get('LAYOUT_COMMAND', 'mikos-look --layout')})."})
    for js in sorted(paths.LAYOUTS_DIR.glob("*.js")):
        lines = js.read_text(encoding="utf-8").splitlines()
        title = lines[0].lstrip("/ ").split("–")[0].replace("Layout", "").strip(' "') if lines else js.stem
        desc = lines[1].lstrip("/ ").strip() if len(lines) > 1 else ""
        items.append({"name": js.stem, "title": title or js.stem, "description": desc})
    return items


class LayoutBackend(QObject):
    itemsChanged = Signal()

    def __init__(self, parent: QObject | None = None) -> None:
        super().__init__(parent)
        self._runner = ScriptRunner(self)
        self._items = read_layouts()

    def _get_items(self) -> list:
        return self._items

    def _get_runner(self) -> QObject:
        return self._runner

    items = Property("QVariantList", _get_items, notify=itemsChanged)
    runner = Property(QObject, _get_runner, constant=True)

    @Slot(str, result=bool)
    def apply(self, name: str) -> bool:
        return bool(name) and self._runner.start(SCRIPT, [name])

    @Slot(result=bool)
    def restore(self) -> bool:
        return self._runner.start(SCRIPT, ["--restore"])
