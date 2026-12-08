#!/usr/bin/env bash
# =============================================================================
#  ultrawide-wallpaper.sh
#  Setzt ein dunkles Arch-Wallpaper (zugeschnitten auf 5120x1440) als
#    - Desktop-Hintergrund (Plasma)
#    - Sperrbildschirm-Hintergrund (Plasma)
#    - SDDM-Hintergrund (SilentSDDM, eigenes Preset "nord-custom")
#
#  Aufruf (als normaler Benutzer):
#    ./ultrawide-wallpaper.sh              # Auswahlmenü
#    ./ultrawide-wallpaper.sh 2            # Nummer aus der Liste
#    ./ultrawide-wallpaper.sh split        # Name aus der Liste
#    ./ultrawide-wallpaper.sh ~/Bilder/x.jpg   # beliebiges eigenes Bild
#
#  Optionen:
#    --size BxH      Zielauflösung (Standard: 5120x1440)
#    --blur N        Weichzeichner im SDDM-Login (Standard: 24, 0 = aus)
#    --dim X         Helligkeit im SDDM-Login, -1.0 … 1.0 (Standard: -0.15)
#    --no-desktop    Desktop-Hintergrund nicht ändern
#    --no-lock       Sperrbildschirm nicht ändern
#    --no-sddm       SDDM nicht ändern
#    --test          SilentSDDM danach im Testfenster anzeigen
#    -h, --help
# =============================================================================
set -Eeuo pipefail

# ----------------------------------------------------------------------------
# Einstellungen
# ----------------------------------------------------------------------------
SIZE="5120x1440"
LOGIN_BLUR=24
LOGIN_DIM=-0.15
DO_DESKTOP=1; DO_LOCK=1; DO_SDDM=1; DO_TEST=0
SRC_DIR=/usr/share/backgrounds/archlinux            # Paket archlinux-wallpaper
OUT_DIR="${HOME}/.local/share/wallpapers/ultrawide"
SDDM_THEME=/usr/share/sddm/themes/silent
SDDM_BASE_PRESET="nord"                              # Vorlage für das eigene Preset
SDDM_PRESET="nord-custom"                            # wird angelegt/aktualisiert

# Auswahl: Name | Beschreibung | vertikale Verschiebung des Ausschnitts (px, bezogen auf Zielbreite)
CATALOG=(
  "simple|dunkelgrau, Logo + Schriftzug mittig|0"
  "small|Nord-Grau, kleines Logo mittig|0"
  "split|fast schwarz, geometrische Linie|0"
  "geowaves|schwarz, feine Höhenlinien, Logo links|0"
  "geolanes|schwarz, feine Linien, Logo links oben|-320"
  "archwave|schwarz, Neon-Gitter (am auffälligsten)|0"
)

# ----------------------------------------------------------------------------
# Hilfsfunktionen
# ----------------------------------------------------------------------------
C_B=$'\e[1m'; C_G=$'\e[32m'; C_Y=$'\e[33m'; C_R=$'\e[31m'; C_C=$'\e[36m'; C_0=$'\e[0m'
step() { printf '\n%s==> %s%s\n' "${C_C}${C_B}" "$*" "${C_0}"; }
ok()   { printf '%s  ✔ %s%s\n' "${C_G}" "$*" "${C_0}"; }
warn() { printf '%s  ! %s%s\n' "${C_Y}" "$*" "${C_0}"; }
die()  { printf '%s  ✘ %s%s\n' "${C_R}" "$*" "${C_0}" >&2; exit 1; }
have() { command -v "$1" >/dev/null 2>&1; }
ask()  { local a; read -r -p "  $1 [j/N] " a; [[ "${a,,}" == j* || "${a,,}" == y* ]]; }
usage() { sed -n '2,25p' "$0" | sed 's/^# \{0,1\}//'; exit 0; }

# Setzt "key = value" innerhalb einer [Sektion] einer INI-Datei (legt fehlendes an).
set_ini() {
  local file="$1" section="$2" key="$3" value="$4" tmp
  tmp="$(mktemp)"
  awk -v sec="[$section]" -v key="$key" -v val="$value" '
    function emit() { print key " = " val; done = 1 }
    /^\[/ { if (insec && !done) emit(); insec = ($0 == sec); print; next }
    insec && $0 ~ "^[[:space:]]*" key "[[:space:]]*=" { if (!done) emit(); next }
    { print }
    END {
      if (!done) { if (!insec) { print ""; print sec }; emit() }
    }' "$file" > "$tmp"
  sudo install -m 644 "$tmp" "$file"
  rm -f "$tmp"
}

# Schneidet ein Bild auf die Zielgröße zu (füllt, Ausschnitt mittig + Verschiebung).
make_wallpaper() {
  local src="$1" dst="$2" off="${3:-0}" W H sw sh nh y
  W="${SIZE%x*}"; H="${SIZE#*x}"
  read -r sw sh < <(magick identify -format '%w %h\n' "${src}[0]")
  nh=$(( sh * W / sw ))
  if (( nh >= H )); then
    y=$(( (nh - H) / 2 + off ))
    (( y < 0 )) && y=0
    (( y > nh - H )) && y=$(( nh - H ))
    magick "${src}[0]" -resize "${W}x" -crop "${W}x${H}+0+${y}" +repage -strip "$dst"
  else
    # Bild ist breiter als das Ziel: auf Höhe skalieren und mittig beschneiden
    magick "${src}[0]" -resize "${W}x${H}^" -gravity center -extent "${W}x${H}" -strip "$dst"
  fi
}

# ----------------------------------------------------------------------------
# Argumente
# ----------------------------------------------------------------------------
CHOICE=""
while (($#)); do
  case "$1" in
    --size)       SIZE="${2:?}"; shift ;;
    --blur)       LOGIN_BLUR="${2:?}"; shift ;;
    --dim)        LOGIN_DIM="${2:?}"; shift ;;
    --no-desktop) DO_DESKTOP=0 ;;
    --no-lock)    DO_LOCK=0 ;;
    --no-sddm)    DO_SDDM=0 ;;
    --test)       DO_TEST=1 ;;
    -h|--help)    usage ;;
    -*)           die "Unbekannte Option: $1 (siehe --help)" ;;
    *)            CHOICE="$1" ;;
  esac
  shift
done
[[ "$SIZE" =~ ^[0-9]+x[0-9]+$ ]] || die "--size muss das Format BREITExHÖHE haben"
[[ $EUID -ne 0 ]] || die "Bitte als normaler Benutzer starten."

# ----------------------------------------------------------------------------
# Pakete
# ----------------------------------------------------------------------------
step "Pakete prüfen"
NEED=()
have magick || NEED+=(imagemagick)
[[ -d "$SRC_DIR" ]] || NEED+=(archlinux-wallpaper)
if ((${#NEED[@]})); then
  sudo pacman -S --needed --noconfirm "${NEED[@]}"
fi
ok "imagemagick und archlinux-wallpaper vorhanden"

# ----------------------------------------------------------------------------
# Auswahl
# ----------------------------------------------------------------------------
step "Wallpaper wählen"
SRC=""; NAME=""; SHIFT=0
if [[ -n "$CHOICE" && -f "$CHOICE" ]]; then
  SRC="$(realpath "$CHOICE")"; NAME="$(basename "${SRC%.*}")"
else
  if [[ -z "$CHOICE" ]]; then
    i=1
    for e in "${CATALOG[@]}"; do
      IFS='|' read -r n d _ <<<"$e"
      printf '   %s%d%s  %-10s %s\n' "$C_B" "$i" "$C_0" "$n" "$d"; ((i++))
    done
    read -r -p "  Nummer oder Pfad zu eigenem Bild: " CHOICE
    if [[ -f "$CHOICE" ]]; then SRC="$(realpath "$CHOICE")"; NAME="$(basename "${SRC%.*}")"; fi
  fi
  if [[ -z "$SRC" ]]; then
    i=1
    for e in "${CATALOG[@]}"; do
      IFS='|' read -r n _ s <<<"$e"
      if [[ "$CHOICE" == "$i" || "${CHOICE,,}" == "$n" ]]; then NAME="$n"; SHIFT="$s"; break; fi
      ((i++))
    done
    [[ -n "$NAME" ]] || die "Ungültige Auswahl: '$CHOICE'"
    SRC="$(ls "${SRC_DIR}/${NAME}".* 2>/dev/null | head -n1)"
    [[ -f "$SRC" ]] || die "Datei für '$NAME' nicht in ${SRC_DIR} gefunden"
  fi
fi
ok "Quelle: $SRC"

# ----------------------------------------------------------------------------
# Zuschneiden
# ----------------------------------------------------------------------------
step "Auf ${SIZE} zuschneiden"
mkdir -p "$OUT_DIR"
OUT="${OUT_DIR}/${NAME}-${SIZE}.png"
make_wallpaper "$SRC" "$OUT" "$SHIFT"
ok "Erzeugt: $OUT"

# ----------------------------------------------------------------------------
# Desktop + Sperrbildschirm
# ----------------------------------------------------------------------------
if ((DO_DESKTOP)); then
  step "Desktop-Hintergrund"
  if have plasma-apply-wallpaperimage && plasma-apply-wallpaperimage "$OUT" >/dev/null 2>&1; then
    ok "Desktop-Hintergrund gesetzt (alle Bildschirme/Aktivitäten)"
  else
    warn "plasma-apply-wallpaperimage fehlgeschlagen – läuft eine Plasma-Sitzung?"
  fi
fi

if ((DO_LOCK)); then
  step "Sperrbildschirm"
  if have kwriteconfig6; then
    for k in Image PreviewImage; do
      kwriteconfig6 --file kscreenlockerrc --group Greeter --group Wallpaper \
        --group org.kde.image --group General --key "$k" "file://${OUT}"
    done
    kwriteconfig6 --file kscreenlockerrc --group Greeter --key WallpaperPlugin org.kde.image
    ok "Sperrbildschirm-Hintergrund gesetzt"
  else
    warn "kwriteconfig6 nicht gefunden – Sperrbildschirm übersprungen"
  fi
fi

# ----------------------------------------------------------------------------
# SDDM (SilentSDDM)
# ----------------------------------------------------------------------------
if ((DO_SDDM)); then
  step "SDDM / SilentSDDM"
  if [[ ! -f "${SDDM_THEME}/metadata.desktop" ]]; then
    warn "SilentSDDM nicht unter ${SDDM_THEME} gefunden – zuerst colloid-nord-setup.sh ausführen"
  else
    BG_FILE="wallpaper-${NAME}-${SIZE}.png"
    sudo install -m 644 "$OUT" "${SDDM_THEME}/backgrounds/${BG_FILE}"
    ok "Bild nach ${SDDM_THEME}/backgrounds/ kopiert"

    CONF="${SDDM_THEME}/configs/${SDDM_PRESET}.conf"
    if [[ ! -f "$CONF" ]]; then
      [[ -f "${SDDM_THEME}/configs/${SDDM_BASE_PRESET}.conf" ]] \
        || die "Vorlage configs/${SDDM_BASE_PRESET}.conf fehlt"
      sudo cp "${SDDM_THEME}/configs/${SDDM_BASE_PRESET}.conf" "$CONF"
      ok "Eigenes Preset angelegt: configs/${SDDM_PRESET}.conf (Vorlage: ${SDDM_BASE_PRESET})"
    fi

    set_ini "$CONF" General     background-fill-mode '"fill"'
    for sec in LockScreen LoginScreen; do
      set_ini "$CONF" "$sec" background            "\"${BG_FILE}\""
      set_ini "$CONF" "$sec" use-background-color  false
    done
    set_ini "$CONF" LockScreen  blur       0
    set_ini "$CONF" LockScreen  brightness 0.0
    set_ini "$CONF" LoginScreen blur       "$LOGIN_BLUR"
    set_ini "$CONF" LoginScreen brightness "$LOGIN_DIM"
    sudo sed -i "s|^ConfigFile=.*|ConfigFile=configs/${SDDM_PRESET}.conf|" "${SDDM_THEME}/metadata.desktop"
    ok "Preset ${SDDM_PRESET} aktiv (Login: blur=${LOGIN_BLUR}, brightness=${LOGIN_DIM})"

    # alte, nicht mehr genutzte Wallpaper dieses Skripts aufräumen
    shopt -s nullglob
    for f in "${SDDM_THEME}"/backgrounds/wallpaper-*-"${SIZE}".png; do
      [[ "$(basename "$f")" == "$BG_FILE" ]] || sudo rm -f "$f"
    done
    shopt -u nullglob

    if ((DO_TEST)); then
      ( cd "$SDDM_THEME" && ./test.sh ) || warn "Testlauf meldete einen Fehler"
    fi
  fi
fi

step "Fertig"
echo "  Wallpaper: $OUT"
((DO_SDDM)) && echo "  SDDM-Hintergrund greift beim nächsten Login (oder mit --test vorab ansehen)."
exit 0
