# Desktop Studio testen

Anleitung für den ersten Test der App **Desktop Studio** auf einem Rechner mit
**CachyOS** und KDE Plasma. Dauer: etwa 15–20 Minuten.

**Stand der Prüfung.** Vorab geprüft sind: die Syntax aller Skripte und
QML-Dateien, die Python-Backends, die Vorschaubilder (inklusive des
verschobenen Ausschnitts bei „geolanes“), der Aufruf der Skripte samt
Protokoll und das Verhalten mit der echten MikOS-Vorgaben-Datei (Erkennung,
Werte auf der Theme-Seite, Wallpaper „mikos“, Startknopf in den Layouts,
Abbruch von `colloid-nord-setup.sh`). Nicht prüfbar war bisher alles, was eine laufende Plasma-Sitzung
braucht: das Fenster selbst, das Setzen von Wallpaper und Sperrbildschirm, die
Layouts und der Passwortdialog. Dort sind Fehler beim ersten Lauf möglich –
bitte die Protokolle aufheben (siehe [Was ich zur Fehlersuche brauche](#was-ich-zur-fehlersuche-brauche)).

Die Schritte sind so geordnet, dass das Risiko steigt: erst starten und
ansehen, dann Wallpaper (jederzeit änderbar), dann Layout (mit Sicherung),
zuletzt der Anmeldebildschirm.

## 0. Voraussetzungen prüfen

```bash
grep -E '^(NAME|ID)=' /etc/os-release           # muss CachyOS zeigen
echo $XDG_CURRENT_DESKTOP                       # sollte KDE zeigen
pacman -Qq | grep '^mikos-'                     # MikOS-Pakete installiert?
ls -l /usr/share/mikos/defaults.conf            # MikOS-Vorgaben vorhanden?
pacman -Q sddm plasma-login-manager 2>&1
```

- [ ] Es ist CachyOS mit KDE Plasma

Die Ausgabe bitte notieren. **Ist `/usr/share/mikos/defaults.conf` vorhanden**,
erkennt Desktop Studio MikOS und richtet sich nach dessen Vorgaben: Der
Anmeldebildschirm bleibt unangetastet, die Theme-Seite zeigt die MikOS-Werte,
und Wallpaper und Layout bieten „mikos“ als Vorgabe an. Dann gelten zusätzlich
die mit **MikOS** markierten Punkte, Schritt 7 entfällt, und Schritt 8a kommt
dazu. Details: [MIKOS-ABGLEICH.md](MIKOS-ABGLEICH.md).

## 1. Sicherung anlegen

```bash
sudo snapper -c root create -d "vor Desktop-Studio-Test"
cp ~/.config/plasma-org.kde.plasma.desktop-appletsrc ~/plasma-layout-sicherung
```

- [ ] Snapshot „vor Desktop-Studio-Test“ steht in `sudo snapper -c root list`

Die App legt vor jedem Layoutwechsel selbst eine Sicherung an. Die Kopie oben
ist der zusätzliche Rückweg, falls etwas schon beim ersten Mal schiefgeht.

## 2. Repo holen

Das Repo ist privat. Ist der SSH-Zugang zu GitHub schon eingerichtet (zum
Beispiel für MikOS), gleich zum `git clone` springen. Sonst einmalig:

```bash
ssh-keygen -t ed25519 -C "linux-$(hostname)"    # Eingabetaste für alle Fragen genügt
cat ~/.ssh/id_ed25519.pub
```

Die ausgegebene Zeile auf GitHub unter *Settings → SSH and GPG keys → New SSH key*
einfügen. Danach:

```bash
ssh -T git@github.com          # Begrüßung mit dem Benutzernamen = Zugang klappt
git clone git@github.com:erebus04/Linux.git ~/Linux
cd ~/Linux && git switch app-grundgeruest
```

Ist `~/Linux` schon vorhanden:

```bash
cd ~/Linux && git fetch && git switch app-grundgeruest && git pull
```

- [ ] `git branch --show-current` zeigt `app-grundgeruest`

## 3. Abhängigkeiten und Starter

```bash
cd ~/Linux/app
./install-local.sh 2>&1 | tee ~/desktop-studio-install.log
```

Das Skript installiert fehlende Pakete (`pyside6`, `kirigami`,
`qqc2-desktop-style`, `ksshaskpass`, `imagemagick`) und legt einen Eintrag im
Anwendungsmenü an.

```bash
pacman -Q pyside6 kirigami qqc2-desktop-style ksshaskpass imagemagick
pip list 2>/dev/null | grep -i pyside      # sollte leer sein
```

- [ ] Alle fünf Pakete sind installiert
- [ ] PySide6 ist **nicht** zusätzlich über pip installiert (die pip-Version
      findet die Kirigami-Module des Systems nicht)

## 4. App starten

Beim ersten Mal aus dem Terminal, damit Fehlermeldungen sichtbar bleiben:

```bash
~/Linux/app/desktop-studio 2>&1 | tee ~/desktop-studio.log
```

- [ ] Ein Fenster „Desktop Studio“ öffnet sich
- [ ] Es sieht aus wie die übrigen KDE-Programme (Farben, Schrift, Schaltflächen)
- [ ] Links eine Seitenleiste mit *Wallpaper*, *Layout* und *Theme*
- [ ] Die Seitenleiste lässt sich einklappen und die Seiten wechseln

Öffnet sich kein Fenster, steht der Grund im Terminal. Die häufigste Ursache
ist eine fehlende Kirigami- oder PySide6-Installation (Schritt 3).

## 5. Wallpaper

Beim allerersten Start fehlt meist das Paket `archlinux-wallpaper`. Die Seite
zeigt dann einen Hinweis und Platzhalter statt Vorschaubildern.

1. „small“ auswählen (ohne MikOS vorausgewählt).
2. Den Haken **„Anmeldebildschirm (SilentSDDM)“ entfernen** – der kommt erst in
   Schritt 7. Auf MikOS ist er gar nicht da.
3. *Anwenden* klicken.

Fehlt `archlinux-wallpaper`, erscheint ein KDE-Dialog für das sudo-Passwort.
Das Protokoll unten in der Seite zeigt jeden Schritt.

- [ ] Passwortdialog erscheint (nur beim ersten Mal) und nimmt das Passwort an
- [ ] Protokoll endet mit „✔ Fertig“
- [ ] Vorschaubilder erscheinen danach für alle sechs Wallpaper im 32:9-Format
- [ ] Desktop-Hintergrund ist „small“, ohne Ränder und unverzerrt
- [ ] Sperrbildschirm (Meta+L) zeigt dasselbe Bild
- [ ] **MikOS:** Hinweis „Der Anmeldebildschirm gehört zu MikOS …“ oben; kein Haken
      und keine Regler für den Anmeldebildschirm
- [ ] **MikOS:** erster Eintrag ist „mikos“ mit Gipfel-Vorschau und vorausgewählt;
      *Anwenden* setzt wieder das MikOS-Wallpaper

Dann ein eigenes Bild ausprobieren: *Eigenes Bild …* → beliebiges Foto wählen →
Haken wie oben → *Anwenden*.

- [ ] Eigenes Bild wird auf 5120×1440 zugeschnitten und gesetzt
- [ ] *Verwerfen* im Hinweis führt zurück zur Auswahl der sechs Wallpaper

## 6. Layout

Seite *Layout* öffnen. Die App sichert vor jedem Wechsel automatisch.

1. „Fokus“ auswählen → *Anwenden*. (Auf MikOS ist „MikOS-Standard“ vorausgewählt.)

- [ ] Protokoll zeigt „Sicherung: …“ und „Layout 'fokus' angewendet“
- [ ] Oben eine schmale Leiste: Startmenü, Arbeitsflächen, Uhr mittig, Systemabschnitt rechts
- [ ] Unten ein Dock, das sich ausblendet und beim Berühren des unteren Rands erscheint
- [ ] Fenster nutzen die volle Höhe bis zur oberen Leiste

2. *Rückgängig* klicken.

- [ ] Die vorherigen Leisten sind wieder da

Optional die anderen drei Layouts nacheinander anwenden und jeweils mit
*Rückgängig* zurückkehren.

- [ ] COSMIC-Stil: Leiste oben, Dock unten mittig, das Fenstern ausweicht
- [ ] Deepin-Stil: nur ein schwebendes Dock unten mit Uhr und Systemabschnitt
- [ ] Klassisch: eine Leiste unten über die volle Breite
- [ ] **MikOS:** In allen vier Layouts zeigt der Startknopf das Gipfel-Logo
- [ ] **MikOS:** „MikOS-Standard“ → *Anwenden* stellt die MikOS-Leiste her
      (Protokoll zeigt `mikos-look --layout`)

## 7. Anmeldebildschirm (nur ohne MikOS)

**Überspringen, wenn in Schritt 0 MikOS-Pakete angezeigt wurden.**

Voraussetzung ist SilentSDDM unter `/usr/share/sddm/themes/silent`, zum
Beispiel aus `scripts/colloid-nord-setup.sh`.

Auf der Wallpaper-Seite nur den Haken **„Anmeldebildschirm (SilentSDDM)“**
setzen, die anderen beiden entfernen, *Anwenden*. Danach im Fenster ansehen:

```bash
cd /usr/share/sddm/themes/silent
QT_IM_MODULE=qtvirtualkeyboard QML2_IMPORT_PATH=./components/ sddm-greeter-qt6 --test-mode --theme .
```

- [ ] Vorschau zeigt das gewählte Wallpaper, im Anmeldebereich weichgezeichnet
      und etwas abgedunkelt (die Anmeldung selbst funktioniert in der Vorschau
      nicht; Fenster schließen)

**Rückweg merken, bevor du neu startest:** Strg+Alt+F3 → anmelden →

```bash
sudo sed -i 's|^ConfigFile=.*|ConfigFile=configs/nord.conf|' /usr/share/sddm/themes/silent/metadata.desktop
```

Nach dem Neustart:

- [ ] Anmeldebildschirm zeigt das gewählte Wallpaper
- [ ] Anmeldung klappt

## 8. Theme-Seite (ohne MikOS)

- [ ] Seite *Theme* zeigt den Hinweis „Theme-Einrichtung folgt in Schritt 6“
- [ ] *Skript-Ordner öffnen* öffnet `~/Linux/scripts` in Dolphin

## 8a. Theme-Seite und Gegenproben (nur MikOS)

- [ ] Seite *Theme* zeigt „MikOS-Vorgaben“: Farbschema `ColloidDarkNord`,
      Fensterdekoration Plastik, Startbild nach der Anmeldung „keines“,
      Anwendungsstil Kvantum, Akzentfarbe Eisblau
- [ ] *Stand anzeigen* gibt die Ausgabe von `mikos-info` im Protokoll aus
- [ ] *MikOS-Design wiederherstellen* läuft durch (`mikos-look`), die Leisten bleiben

Gegenproben, nachdem in Schritt 5 und 6 Wallpaper und Layout geändert wurden:

```bash
mikos-look 2>&1 | tee ~/mikos-look-gegenprobe.log
pacman -Qkk mikos-settings mikos-sddm mikos-theme-kde mikos-theme-gtk mikos-icons mikos-desktop
ls /etc/sddm.conf.d/
~/Linux/scripts/colloid-nord-setup.sh
```

- [ ] `mikos-look` meldet keine beiseitegelegten Dateien
- [ ] `pacman -Qkk` meldet keine veränderten Dateien
- [ ] In `/etc/sddm.conf.d/` liegt keine `zz-silent-theme.conf`
- [ ] `colloid-nord-setup.sh` bricht sofort mit „MikOS erkannt …“ ab

## Wenn etwas schiefgeht

**Leisten sind kaputt oder fehlen:**

```bash
~/Linux/scripts/apply-layout.sh --restore
```

Hilft das nicht, die Kopie aus Schritt 1 zurückspielen:

```bash
systemctl --user stop plasma-plasmashell.service
cp ~/plasma-layout-sicherung ~/.config/plasma-org.kde.plasma.desktop-appletsrc
systemctl --user start plasma-plasmashell.service
```

**Wallpaper gefällt nicht:** in der App ein anderes wählen oder per Rechtsklick
auf den Desktop → *Hintergrund und Desktop einrichten*.

**Anmeldebildschirm ist falsch (ohne MikOS):** siehe Rückweg in Schritt 7.
**Mit MikOS** fasst die App den Anmeldebildschirm nicht an; sollte er trotzdem
abweichen, stellt `sudo pacman -S mikos-sddm` den Originalzustand wieder her –
und bitte melden, das wäre ein Fehler.

**Design weicht auf MikOS ab:** auf der Seite *Theme* „MikOS-Design
wiederherstellen“ oder im Terminal `mikos-look`.

**System startet gar nicht:** im Limine-Menü den Snapshot „vor Desktop-Studio-Test“ wählen.

**App wieder entfernen:**

```bash
~/Linux/app/install-local.sh --remove
rm -rf ~/.cache/desktop-studio ~/.local/share/desktop-studio
```

Die Pakete aus Schritt 3 bleiben installiert; `archlinux-wallpaper`,
`ksshaskpass` und `imagemagick` können bei Bedarf mit `sudo pacman -Rns`
entfernt werden.

## Was ich zur Fehlersuche brauche

Die Protokolle aus dem Home-Ordner:

- `~/desktop-studio-install.log`
- `~/desktop-studio.log`

Dazu den Text aus dem Protokoll unten in der App (markieren, kopieren), die
Ausgabe aus Schritt 0 und bei Darstellungsfehlern ein Bildschirmfoto.
