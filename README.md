# Linux – Nord-Desktop für CachyOS + KDE Plasma (5120×1440)

Skripte, Layouts und (später) eine kleine App für einen durchgängigen, dunklen
Nord-Desktop auf **CachyOS mit KDE Plasma 6**, abgestimmt auf einen
Super-Ultrawide-Monitor mit **5120×1440 (32:9)**.

| Bereich       | Entscheidung                                                   |
|---------------|----------------------------------------------------------------|
| Theme         | Colloid Dark, Nord-Variante; Breeze als Anwendungsstil         |
| Login         | SDDM + SilentSDDM, Preset `nord` bzw. `nord-custom`            |
| Wallpaper     | `archlinux-wallpaper`, zugeschnitten auf 5120×1440             |
| Fenster       | KZones/PlasmaZones, Zonen 25/50/25                             |
| Layout        | „Fokus“ – schmale Leiste oben, Dock blendet aus                |

## Aufbau

```
scripts/
  colloid-nord-setup.sh    PLM → SDDM, SilentSDDM, Colloid (KDE, GTK, Icons, Cursor)
  ultrawide-wallpaper.sh   Wallpaper zuschneiden, für Desktop, Sperrbildschirm, SDDM setzen
  apply-layout.sh          Plasma-Layout anwenden, sichern, wiederherstellen
layouts/
  fokus.js  cosmic.js  deepin.js  klassisch.js
app/                       Kirigami-App „Desktop Studio“ (Python + PySide6), siehe app/README.md
docs/                      Testanleitung (TESTEN.md), Abgleich mit MikOS, Vorschaubilder
```

## Schnellstart

```bash
git clone https://github.com/erebus04/Linux.git ~/Linux
cd ~/Linux/scripts

./colloid-nord-setup.sh          # Theme + SDDM (einmalig, danach neu starten)
./ultrawide-wallpaper.sh 2       # Wallpaper "small" überall setzen
./apply-layout.sh --list         # Layouts anzeigen
./apply-layout.sh fokus          # Layout anwenden (vorher automatische Sicherung)
./apply-layout.sh --restore      # zurück zum vorherigen Layout
```

Alle Skripte laufen als normaler Benutzer und fragen `sudo` nur bei Bedarf ab.
`colloid-nord-setup.sh` legt vorher einen Snapper-Snapshot an, wenn Snapper eingerichtet ist.

Für den ersten Test der App: Schritt für Schritt mit Checkliste in [docs/TESTEN.md](docs/TESTEN.md).

**MikOS:** Auf einem MikOS-System gibt MikOS die Grundeinstellungen vor (`/usr/share/mikos/defaults.conf`, Regeln in `docs/VORGABEN.md` im mikos-Repo). App und Skripte erkennen das und verbiegen dort nichts: kein Eingriff in den Anmeldebildschirm, keine eigenen Theme-Kopien, Rückweg zur Vorgabe nur über die MikOS-Befehle. Details in [docs/MIKOS-ABGLEICH.md](docs/MIKOS-ABGLEICH.md).

## Layouts

| Name        | Aufbau                                                        |
|-------------|---------------------------------------------------------------|
| `fokus`     | Schmale Leiste oben, Uhr mittig, Dock unten blendet aus       |
| `cosmic`    | Leiste oben, Dock unten mittig, weicht Fenstern aus           |
| `deepin`    | Ein schwebendes Dock mit Starter, Programmen, Tray und Uhr    |
| `klassisch` | Volle Leiste unten wie der Plasma-Standard                    |

Layouts sind kurze Skripte für die Plasma-Scripting-API. Neue Layouts lassen sich
in der Desktop-Shell-Skriptkonsole testen (`plasma-interactiveconsole`).
Sicherungen landen unter `~/.local/share/desktop-studio/layout-backups/` (die letzten 10).

## Quellen und Dank

- [Colloid](https://github.com/vinceliuice) – KDE-, GTK- und Icon-Themes von vinceliuice (GPL-3.0)
- [SilentSDDM](https://github.com/uiriansan/SilentSDDM) – SDDM-Theme von uiriansan
- [archlinux-wallpaper](https://github.com/xyproto/archlinux-wallpaper) – Wallpaper (CC0/SPL)
- Ideen für Layouts: Breeze (KDE), Garuda Dr460nized, CachyOS Nord, Feren OS

## Lizenz

GPL-3.0, siehe [LICENSE](LICENSE).
