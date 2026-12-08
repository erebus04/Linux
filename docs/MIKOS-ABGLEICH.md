# Abgleich Desktop Studio ↔ MikOS

**Grundsatz:** Auf einem MikOS-System verbiegt Desktop Studio nichts. MikOS legt
die Grundeinstellungen fest; die App übernimmt sie als Vorgabe und ändert nur
das, was der Benutzer ausdrücklich für sich ändern will – und nie Dateien, die
zu einem MikOS-Paket gehören.

**Wann:** sobald die Grundeinstellungen für das erste MikOS-Release eingefroren
sind. Bis dahin gilt die Übergangsregel aus [TESTEN.md](TESTEN.md): auf MikOS den
Haken „Anmeldebildschirm“ entfernen und `colloid-nord-setup.sh` nicht ausführen.

## Berührungspunkte (Stand 08.12.2026)

| Bereich | MikOS | Desktop Studio heute | Konflikt | Regel für die App |
|---|---|---|---|---|
| Erkennung | Pakete `mikos-*`, Look-and-Feel `org.mikos.desktop` | erkennt MikOS nicht | – | MikOS erkennen (z. B. `pacman -Q mikos-settings`) und dann die Regeln unten anwenden |
| Theme | `mikos-theme-kde/-gtk`, `mikos-icons` aus den Forks; `mikos-look` setzt Kvantum `ColloidNordDark`, GTK `Colloid-Dark-Nord`, Icons `Colloid-Nord-Dark`, Cursor `Colloid-cursors`, Farbschema `MikOSNord` | `colloid-nord-setup.sh` installiert Colloid aus Upstream ins Benutzerprofil, Anwendungsstil Breeze | Kopien im Benutzerprofil haben Vorrang vor den Paketen und überdecken die MikOS-Farben; `mikos-look` schiebt sie wieder beiseite | Auf MikOS ruft die Theme-Seite nur `mikos-look` auf; `colloid-nord-setup.sh` bricht auf MikOS mit Hinweis ab |
| Anmeldebildschirm | `mikos-sddm` besitzt `/usr/share/sddm/themes/silent` (Fork mit MikOS-Preset) und `/etc/sddm.conf.d/zz-mikos.conf` | `ultrawide-wallpaper.sh` legt `configs/nord-custom.conf` an und ändert `metadata.desktop`; `colloid-nord-setup.sh` schreibt `zz-silent-theme.conf` | Änderungen an Paketdateien; `zz-silent-theme.conf` wird nach `zz-mikos.conf` gelesen und überstimmt sie | Auf MikOS keine Schreibzugriffe unter `/usr/share/sddm` und `/etc/sddm.conf.d`; SDDM-Haken ausgeblendet. Soll der Login-Hintergrund aus der App änderbar sein, braucht es eine von MikOS vorgesehene Stelle (in MikOS festzulegen) |
| Wallpaper | „MikOS Gipfel“ unter `/usr/share/wallpapers/MikOS` (u. a. 5120×1440), gesetzt von `mikos-look` | Katalog nur `archlinux-wallpaper`, Vorauswahl „small“ | Vorauswahl weicht ab | Auf MikOS ist „MikOS Gipfel“ erster Eintrag und Vorauswahl |
| Layout | Standardlayout im Look-and-Feel `org.mikos.desktop` (schwebende Leiste unten, volle Breite), angewendet mit `mikos-look --layout` | vier eigene Layouts, Vorschlag „Fokus“ | keiner, solange der Benutzer wählt; aber kein Weg zurück zum MikOS-Standard | Eintrag „MikOS-Standard“, der das Layout aus dem Look-and-Feel nutzt (keine Kopie); Startknopf in den App-Layouts mit MikOS-Logo |
| Flatpak | `mikos-look` gibt `~/.themes` und Kvantum frei | setzt zusätzlich `GTK_THEME` | doppelte bzw. abweichende Freigaben | Auf MikOS keine eigenen Flatpak-Freigaben |

## Ablauf beim Freeze

- [ ] MikOS hält seine Vorgaben (Theme-Namen, SDDM-Preset, Wallpaper, Layout) in
      einer Datei fest, die die App lesen kann – Vorschlag:
      `/usr/share/mikos/defaults.conf` aus `mikos-settings`. So stehen die Werte an
      einer Stelle und laufen nicht auseinander.
- [ ] Desktop Studio liest diese Datei, statt eigene Werte fest einzubauen, und
      setzt die Regeln aus der Tabelle um.
- [ ] **Gegentest 1 – nichts verbogen:** frische MikOS-Installation → App öffnen,
      nichts ändern, schließen → `mikos-look` erneut ausführen meldet keine
      beiseitegelegten Dateien; die Vorauswahl in der App entspricht den
      MikOS-Werten.
- [ ] **Gegentest 2 – Paketdateien unangetastet:** in der App Wallpaper und
      Layout ändern → `pacman -Qkk mikos-sddm mikos-theme-kde mikos-theme-gtk mikos-icons mikos-desktop`
      meldet keine veränderten Dateien.
- [ ] **Gegentest 3 – Updates überschreiben nichts:** nach `mikos-update` bleiben
      die Benutzerwahl aus der App und die MikOS-Pakete beide intakt.
