#!/usr/bin/env bash
# ✦ PixelGlass — installation sur Arch Linux (Hyprland ≥ 0.55, config Lua)
#   ./install.sh            installation complète (post-install, en utilisateur normal)
#   ./install.sh --no-pkgs  configs + apps en ligne, sans (ré)installer les paquets
#   ./install.sh --files    copie uniquement les fichiers (configs/scripts/icônes/polices/fonds) —
#                           utilisé dans un chroot / par l'ISO ; les apps en ligne se font au 1er démarrage
set -uo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
STAMP="$(date +%Y%m%d-%H%M%S)"
LOG="$HERE/install-$STAMP.log"
DO_PKGS=1; DO_SERVICES=1; DO_ONLINE=1; NEED_NET=1
case "${1:-}" in
    --no-pkgs) DO_PKGS=0; DO_SERVICES=0 ;;                       # garde les apps en ligne
    --files)   DO_PKGS=0; DO_SERVICES=0; DO_ONLINE=0; NEED_NET=0 ;;  # fichiers seulement
esac

c_peach=$'\e[38;2;242;160;123m'; c_pink=$'\e[38;2;255;123;156m'; c_lilac=$'\e[38;2;169;139;255m'
c_cream=$'\e[38;2;255;246;234m'; c_dim=$'\e[2m'; c_off=$'\e[0m'
step() { printf '\n%s✦%s %s\n' "$c_peach" "$c_off" "$*"; }
ok()   { printf '  %s✓%s %s\n' "$c_lilac" "$c_off" "$*"; }
warn() { printf '  %s!%s %s\n' "$c_pink" "$c_off" "$*"; }
die()  { printf '\n%s✗ %s%s\n' "$c_pink" "$*" "$c_off"; exit 1; }

cat <<EOF
${c_peach}
      ██
    ██████        ${c_cream}P I X E L G L A S S${c_peach}
  ██████████      ${c_dim}${c_cream}Hyprland · pixel art · verre façon macOS${c_off}${c_peach}
    ██████
      ██
${c_off}
EOF

# ---------------------------------------------------------------- vérifications
[ "$(id -u)" -eq 0 ] && die "Lance ce script avec ton utilisateur normal (pas en root) : il demandera sudo tout seul."
command -v pacman >/dev/null || die "pacman introuvable : ce script est fait pour Arch Linux."
[ -d "$HERE/home" ] || die "Dossier « home » manquant : lance install.sh depuis le dossier PixelGlass décompressé."

if [ "$NEED_NET" = 1 ]; then
    step "Connexion Internet…"
    if curl -fsS --max-time 8 https://archlinux.org >/dev/null 2>&1 || ping -c1 -W3 archlinux.org >/dev/null 2>&1; then
        ok "en ligne"
    else
        die "Pas d'Internet. Connecte-toi (ex. « nmtui ») puis relance."
    fi
fi
if [ "$DO_PKGS" = 1 ] || [ "$DO_SERVICES" = 1 ]; then
    sudo -v || die "sudo est nécessaire pour installer les paquets."
    # garde sudo actif pendant l'install
    ( while true; do sudo -n true; sleep 50; kill -0 "$$" 2>/dev/null || exit; done ) 2>/dev/null &
fi

# ---------------------------------------------------------------- paquets
PKGS=(
    # bureau
    hyprland hyprlock hypridle hyprpolkitagent hyprland-guiutils
    xdg-desktop-portal-hyprland xdg-desktop-portal-gtk qt5-wayland qt6-wayland
    waybar nwg-dock-hyprland swaync swaybg libnotify
    # applis
    kitty thunar thunar-archive-plugin thunar-volman gvfs tumbler ffmpegthumbnailer
    file-roller mousepad btop fastfetch pavucontrol nwg-look chromium
    # musique
    spotify-launcher spotify-player cava python-gobject python-cairo gtk3 gtk-layer-shell
    # dev
    code git base-devel nodejs npm python-pip ripgrep reflector
    # tablette / tactile (+ dépendances pour compiler le clavier à l'écran wvkbd)
    iio-sensor-proxy libxkbcommon pango cairo wayland wayland-protocols scdoc fontconfig
    # système
    pipewire pipewire-pulse pipewire-alsa wireplumber brightnessctl playerctl
    networkmanager network-manager-applet bluez bluez-utils blueman
    grim slurp wl-clipboard cliphist jq curl python python-pillow
    xdg-user-dirs xdg-utils fuse2 polkit desktop-file-utils gtk-update-icon-cache
    # polices & thèmes
    ttf-jetbrains-mono-nerd inter-font noto-fonts noto-fonts-emoji
    papirus-icon-theme adw-gtk-theme gnome-themes-extra
)

if [ "$DO_PKGS" = 1 ]; then
    step "Mise à jour d'Arch + installation des paquets (ça peut prendre quelques minutes)"
    # miroirs frais → évite les téléchargements qui échouent en plein milieu
    if sudo pacman -Sy --noconfirm --needed reflector >/dev/null 2>&1; then
        sudo reflector --country France,Germany,Belgium,Netherlands --age 12 \
            --protocol https --sort rate --latest 20 \
            --save /etc/pacman.d/mirrorlist >/dev/null 2>&1 && ok "miroirs rafraîchis (reflector)"
    fi
    sudo pacman -Syy >/dev/null 2>&1 || true
    # rofi : version Wayland (selon l'époque, paquet « rofi-wayland » ou « rofi »)
    if pacman -Si rofi-wayland >/dev/null 2>&1; then PKGS+=(rofi-wayland); else PKGS+=(rofi); fi
    avail=(); missing=()
    for p in "${PKGS[@]}"; do
        if pacman -Si "$p" >/dev/null 2>&1 || pacman -Qi "$p" >/dev/null 2>&1; then avail+=("$p"); else missing+=("$p"); fi
    done
    [ "${#missing[@]}" -gt 0 ] && warn "introuvables dans les dépôts (ignorés) : ${missing[*]}"
    if sudo pacman -Syu --needed --noconfirm "${avail[@]}" 2>&1 | tee -a "$LOG"; then
        ok "${#avail[@]} paquets OK"
    else
        warn "pacman a signalé une erreur (voir $LOG). Je réessaie paquet par paquet…"
        for p in "${avail[@]}"; do sudo pacman -S --needed --noconfirm "$p" >>"$LOG" 2>&1 || warn "échec : $p"; done
    fi
fi

# version de Hyprland (config Lua = 0.55 minimum)
if command -v Hyprland >/dev/null; then
    hv=$(Hyprland --version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -1)
    if [ -n "$hv" ] && [ "$(printf '%s\n0.55.0\n' "$hv" | sort -V | head -1)" != "0.55.0" ]; then
        warn "Hyprland $hv détecté : PixelGlass demande 0.55 ou plus (config Lua). Fais « sudo pacman -Syu »."
    else
        ok "Hyprland ${hv:-?}"
    fi
fi

# ---------------------------------------------------------------- sauvegarde
step "Sauvegarde de tes anciennes configs"
BK="$HOME/.config/pixelglass-backup-$STAMP"
for d in hypr waybar rofi swaync kitty nwg-dock-hyprland fastfetch gtk-3.0 gtk-4.0; do
    if [ -e "$HOME/.config/$d" ]; then
        mkdir -p "$BK"; cp -a "$HOME/.config/$d" "$BK/" && ok "~/.config/$d → $BK/"
    fi
done
[ -d "$BK" ] || ok "rien à sauvegarder"
USER_LUA=""
[ -f "$HOME/.config/hypr/user.lua" ] && USER_LUA="$(cat "$HOME/.config/hypr/user.lua")"
[ -f "$HOME/.config/hypr/hyprland.conf" ] && mv "$HOME/.config/hypr/hyprland.conf" "$HOME/.config/hypr/hyprland.conf.old-$STAMP"

# ---------------------------------------------------------------- copie
step "Copie de PixelGlass"
cp -a "$HERE/home/." "$HOME/"
chmod +x "$HOME"/.local/bin/pixelglass-*
[ -n "$USER_LUA" ] && printf '%s\n' "$USER_LUA" > "$HOME/.config/hypr/user.lua"
[ -f "$HOME/.config/hypr/user.lua" ] || cat > "$HOME/.config/hypr/user.lua" <<'EOF'
-- Tes réglages perso (chargés après PixelGlass, jamais écrasés par une mise à jour)
-- Exemples :
-- hl.monitor({ output = "eDP-1", mode = "1920x1080@60", position = "0x0", scale = 1 })
-- hl.config({ input = { kb_layout = "us" } })
-- hl.bind("SUPER + C", hl.dsp.exec_cmd("code"))
EOF
ok "configs, scripts, icônes, polices"

# swaync : chemin du thème d'origine importé par notre style
SWAYNC_CSS=$(ls /etc/xdg/swaync/style.css /usr/share/swaync/style.css /usr/local/etc/xdg/swaync/style.css 2>/dev/null | head -1)
if [ -n "$SWAYNC_CSS" ] && [ "$SWAYNC_CSS" != "/etc/xdg/swaync/style.css" ]; then
    sed -i "s|file:///etc/xdg/swaync/style.css|file://$SWAYNC_CSS|" "$HOME/.config/swaync/style.css"
fi

# dock : applis épinglées
mkdir -p "$HOME/.cache"
cat > "$HOME/.cache/nwg-dock-pinned" <<'EOF'
thunar
kitty
void
prism
spotify
code-oss
claude
pixelglass-settings
EOF
ok "dock : Fichiers · Terminal · VOID · PRISM · Spotify · Code · Claude · Réglages"

# ---------------------------------------------------------------- polices, icônes, thème
step "Polices, icônes et thème"
fc-cache -f >/dev/null 2>&1 && ok "polices (Departure Mono + PixelGlass Icons)"
command -v gtk-update-icon-cache >/dev/null && gtk-update-icon-cache -f -t "$HOME/.local/share/icons/PixelGlass" >/dev/null 2>&1
ok "thème d'icônes PixelGlass"
update-desktop-database "$HOME/.local/share/applications" >/dev/null 2>&1 || true
if command -v gsettings >/dev/null; then
    gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'   2>/dev/null
    gsettings set org.gnome.desktop.interface gtk-theme 'adw-gtk3-dark'    2>/dev/null
    gsettings set org.gnome.desktop.interface icon-theme 'PixelGlass'      2>/dev/null
    gsettings set org.gnome.desktop.interface font-name 'Inter 10'         2>/dev/null
    gsettings set org.gnome.desktop.interface cursor-theme 'Adwaita'       2>/dev/null
    ok "GTK sombre + icônes"
fi
xdg-user-dirs-update >/dev/null 2>&1 || true

# ---------------------------------------------------------------- fonds d'écran
step "Génération du ciel pixel (4 ambiances)"
DATA="$HOME/.local/share/pixelglass"
mkdir -p "$DATA/walls"
if python3 "$DATA/wallgen.py" --width 1920 --height 1080 --out "$DATA/walls" >/dev/null 2>&1; then
    echo "1920x1080" > "$DATA/walls/.size"
    ok "fonds générés (ils se recalculent à la vraie résolution au 1er démarrage)"
else
    cp "$DATA/walls-fallback/"*.png "$DATA/walls/" 2>/dev/null && ok "fonds de secours copiés"
fi
ln -sfn "$DATA/walls/night.png" "$DATA/current.png"

# ---------------------------------------------------------------- services
if [ "$DO_SERVICES" = 1 ]; then
    step "Services (réseau, Bluetooth, son) + clavier console en français"
    sudo systemctl enable --now NetworkManager.service >/dev/null 2>&1 && ok "NetworkManager"
    sudo systemctl enable --now bluetooth.service      >/dev/null 2>&1 && ok "Bluetooth" || warn "Bluetooth indisponible (pas grave)"
    systemctl --user enable --now pipewire.socket pipewire-pulse.socket wireplumber.service >/dev/null 2>&1 && ok "PipeWire"
    # clavier AZERTY dans la console (tty) → plus besoin de « loadkeys fr » à chaque fois
    echo "KEYMAP=fr" | sudo tee /etc/vconsole.conf >/dev/null 2>&1 && ok "clavier console en français (AZERTY)"
fi

# ---------------------------------------------------------------- tablette (clavier à l'écran)
if [ "$DO_PKGS" = 1 ]; then
step "Mode tablette : clavier à l'écran"
if command -v wvkbd-mobintl >/dev/null || [ -x "$HOME/.local/bin/wvkbd-mobintl" ]; then
    ok "clavier à l'écran déjà là"
else
    WV=$(mktemp -d)
    if git clone -q --depth 1 --branch v0.21 https://github.com/jjsullivan5196/wvkbd "$WV/wvkbd" >>"$LOG" 2>&1 \
       && { python3 "$HOME/.local/share/pixelglass/wvkbd/wvkbd-azerty.py" "$WV/wvkbd" >>"$LOG" 2>&1 || true; } \
       && make -C "$WV/wvkbd" wvkbd-mobintl >>"$LOG" 2>&1 \
       && install -Dm755 "$WV/wvkbd/wvkbd-mobintl" "$HOME/.local/bin/wvkbd-mobintl"; then
        ok "clavier à l'écran AZERTY (wvkbd 0.21) compilé"
    elif git clone -q https://aur.archlinux.org/wvkbd.git "$WV/aur" >>"$LOG" 2>&1 \
       && (cd "$WV/aur" && makepkg -si --noconfirm >>"$LOG" 2>&1); then
        ok "clavier à l'écran (wvkbd, AUR)"
    else
        warn "clavier à l'écran pas installé (voir $LOG) — le reste du mode tablette marche"
    fi
    rm -rf "$WV"
fi
if command -v libinput >/dev/null && libinput list-devices 2>/dev/null | grep -qi 'Capabilities:.*touch'; then
    ok "écran tactile détecté : bouton tablette dans la barre (ou SUPER+MAJ+T)"
fi
fi  # fin tablette (DO_PKGS)

# ---------------------------------------------------------------- apps en ligne (Spotify, Claude, éditeur, PRISM)
mkdir -p "$HOME/Projets"
if [ "$DO_ONLINE" = 1 ]; then
    step "Spotify (thème), Claude Code (+ MCP), éditeur, PRISM"
    PRISM_LOCAL=$(ls "$HERE"/apps/PRISM*.AppImage "$HERE"/apps/prism*.AppImage 2>/dev/null | head -1)
    [ -n "$PRISM_LOCAL" ] && "$HOME/.local/bin/pixelglass-get-prism" "$PRISM_LOCAL" >>"$LOG" 2>&1
    if "$HOME/.local/bin/pixelglass-firstrun" --force; then
        ok "Spotify habillé, Claude branché, éditeur configuré (détails : ~/.cache ou journal firstrun)"
    else
        warn "certaines finitions se feront au 1er démarrage (lance « pixelglass-firstrun » si besoin)"
    fi
else
    ok "finitions (Spotify/Claude/éditeur/PRISM) prévues au 1er démarrage"
fi

# ---------------------------------------------------------------- démarrage
step "Démarrage de Hyprland"
DM=$(systemctl list-unit-files --state=enabled 2>/dev/null | grep -oE '^(sddm|gdm|lightdm|ly|greetd|lxdm)[^ ]*' | head -1)
START_CMD='command -v start-hyprland >/dev/null && exec start-hyprland || exec Hyprland'
SNIPPET="
# ✦ PixelGlass : lance Hyprland en se connectant sur tty1
if [ -z \"\${WAYLAND_DISPLAY:-}\" ] && [ \"\$(tty)\" = \"/dev/tty1\" ]; then
    $START_CMD
fi"
if [ -n "$DM" ]; then
    ok "gestionnaire de connexion détecté ($DM) : choisis « Hyprland » à l'écran de connexion"
else
    for rc in "$HOME/.bash_profile" "$HOME/.zprofile"; do
        if [ "$rc" = "$HOME/.zprofile" ] && [ ! -f "$rc" ] && [ "$(basename "${SHELL:-}")" != "zsh" ]; then continue; fi
        grep -q "PixelGlass : lance Hyprland" "$rc" 2>/dev/null || printf '%s\n' "$SNIPPET" >> "$rc"
    done
    ok "connexion sur tty1 → Hyprland démarre tout seul"
fi

# ---------------------------------------------------------------- vérification de la config
if [ "$DO_ONLINE" = 1 ]; then
step "Vérification de la config Hyprland"
if command -v Hyprland >/dev/null; then
    out=$(Hyprland --verify-config -c "$HOME/.config/hypr/hyprland.lua" 2>&1 | tail -n 15)
    if echo "$out" | grep -qiE 'error|erreur|failed'; then
        warn "Hyprland signale un souci :"; echo "$out" | sed 's/^/    /'
    else
        ok "config valide"
    fi
fi
if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
    hyprctl reload >/dev/null 2>&1; "$HOME/.local/bin/pixelglass-session" & disown
    ok "rechargé dans la session en cours"
fi
fi  # fin vérification (DO_ONLINE)

[ "$DO_ONLINE" = 1 ] || { ok "Fichiers PixelGlass copiés (mode --files)"; exit 0; }

cat <<EOF

${c_peach}✦ C'est prêt !${c_off}
  ${c_cream}Redémarre${c_off} (ou déconnecte-toi), connecte-toi sur tty1 → PixelGlass se lance.
  ${c_dim}SUPER+Espace lanceur · SUPER+Entrée terminal · SUPER+, réglages · SUPER+Échap éteindre${c_off}
  ${c_dim}Tes réglages perso : ~/.config/hypr/user.lua · Journal : $LOG${c_off}

EOF
