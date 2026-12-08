#!/usr/bin/env bash
# ✦ PixelGlass — installeur guidé « facile »
# À lancer DEPUIS LA CLÉ USB ARCH LIVE (en root), dans le dossier pixelglass décompressé :
#     ./setup.sh
# Il pose quelques questions simples (disque, dual-boot ou pas, Wi-Fi, utilisateur…)
# puis installe Arch + PixelGlass tout seul. À la fin : reboot, et PixelGlass démarre.
#
# ⚠️  IL TOUCHE AUX PARTITIONS. Teste-le D'ABORD dans une machine virtuelle
#     (VirtualBox) avant de l'utiliser sur un vrai PC ou de le partager.
#     L'option « Effacer tout le disque » supprime TOUT ce qu'il y a dessus.
set -uo pipefail

# ---------------------------------------------------------------- présentation
c_peach=$'\e[38;2;242;160;123m'; c_pink=$'\e[38;2;255;123;156m'; c_lilac=$'\e[38;2;169;139;255m'
c_cream=$'\e[38;2;255;246;234m'; c_dim=$'\e[2m'; c_off=$'\e[0m'; c_bold=$'\e[1m'
step() { printf '\n%s✦%s %s%s%s\n' "$c_peach" "$c_off" "$c_bold" "$*" "$c_off"; }
ok()   { printf '  %s✓%s %s\n' "$c_lilac" "$c_off" "$*"; }
warn() { printf '  %s!%s %s\n' "$c_pink" "$c_off" "$*"; }
die()  { printf '\n%s✗ %s%s\n\n' "$c_pink" "$*" "$c_off"; exit 1; }
ask()  { local p="$1" d="${2:-}" a; read -rp "$(printf '%s➜%s %s ' "$c_peach" "$c_off" "$p")" a; echo "${a:-$d}"; }

HERE="$(cd "$(dirname "$0")" && pwd)"

clear 2>/dev/null || true
cat <<EOF
${c_peach}
      ██
    ██████        ${c_cream}P I X E L G L A S S${c_peach}   ${c_dim}${c_cream}installeur guidé${c_off}${c_peach}
  ██████████      ${c_dim}${c_cream}Arch Linux + Hyprland · pixel art · verre façon macOS${c_off}${c_peach}
    ██████
      ██
${c_off}
EOF

# ---------------------------------------------------------------- vérifications de base
[ "$(id -u)" = 0 ] || die "Lance-le en root, depuis la clé Arch live : « ./setup.sh »."
command -v pacstrap >/dev/null || die "Ceci doit tourner depuis la CLÉ USB d'Arch Linux (environnement « live »), pas sur un système déjà installé."
[ -d "$HERE/home" ] && [ -f "$HERE/install.sh" ] || die "Lance-le depuis le dossier « pixelglass » décompressé (celui qui contient install.sh)."

loadkeys fr 2>/dev/null && ok "clavier en français (AZERTY)"

if [ -d /sys/firmware/efi/efivars ]; then FW=uefi; ok "démarrage UEFI détecté"
else FW=bios; warn "démarrage ancien (BIOS/Legacy) détecté"; fi

# ---------------------------------------------------------------- Internet
net_ok() { curl -fsS --max-time 8 https://archlinux.org >/dev/null 2>&1 || ping -c1 -W3 archlinux.org >/dev/null 2>&1; }
step "Connexion Internet"
if net_ok; then
    ok "déjà connecté (Ethernet ou Wi-Fi)"
else
    warn "pas de connexion."
    conn=$(ask "Tu es en [E]thernet (branche le câble) ou [W]i-Fi ? (E/W)" W)
    if [ "${conn^^}" = "W" ]; then
        dev=$(iwctl device list 2>/dev/null | grep -oE 'wlan[0-9]+|wlp[0-9a-z]+' | head -1)
        dev=${dev:-wlan0}
        ok "carte Wi-Fi : $dev"
        iwctl station "$dev" scan 2>/dev/null; sleep 2
        echo "  Réseaux trouvés :"; iwctl station "$dev" get-networks 2>/dev/null | sed 's/^/    /'
        ssid=$(ask "Nom exact de ton Wi-Fi :")
        pass=$(ask "Mot de passe du Wi-Fi :")
        iwctl --passphrase "$pass" station "$dev" connect "$ssid" 2>/dev/null
        sleep 4
    else
        warn "branche le câble Ethernet maintenant…"; sleep 5
    fi
    net_ok || die "Toujours pas d'Internet. Connecte-toi à la main (« iwctl ») puis relance ./setup.sh."
    ok "connecté"
fi

timedatectl set-ntp true 2>/dev/null && ok "horloge synchronisée"

# ---------------------------------------------------------------- miroirs frais
step "Miroirs de téléchargement"
pacman -Sy --noconfirm --needed archlinux-keyring reflector >/dev/null 2>&1 || true
if command -v reflector >/dev/null; then
    reflector --country France,Germany,Belgium,Netherlands --age 12 --protocol https \
        --sort rate --latest 20 --save /etc/pacman.d/mirrorlist >/dev/null 2>&1 \
        && ok "miroirs rapides sélectionnés (évite les erreurs de téléchargement)" \
        || warn "reflector a échoué, on garde les miroirs par défaut"
fi

# ---------------------------------------------------------------- choix du disque
step "Sur quel disque installer ?"
mapfile -t DISKS < <(lsblk -dnp -o NAME,SIZE,MODEL | grep -vE '/dev/(loop|sr|ram)')
[ "${#DISKS[@]}" -gt 0 ] || die "Aucun disque trouvé."
i=1; for d in "${DISKS[@]}"; do printf '    %s%d%s) %s\n' "$c_lilac" "$i" "$c_off" "$d"; i=$((i+1)); done
echo
printf '  %sLe disque et ses partitions actuelles :%s\n' "$c_dim" "$c_off"
lsblk -o NAME,SIZE,FSTYPE,LABEL,MOUNTPOINTS "$(echo "${DISKS[0]}" | awk '{print $1}')" 2>/dev/null | sed 's/^/    /'
echo
n=$(ask "Numéro du disque (1-${#DISKS[@]}) :" 1)
TARGET=$(echo "${DISKS[$((n-1))]:-}" | awk '{print $1}')
[ -b "$TARGET" ] || die "Disque invalide."
lsblk -o NAME,SIZE,FSTYPE,LABEL,PARTTYPENAME,MOUNTPOINTS "$TARGET" 2>/dev/null | sed 's/^/    /'

# NVMe/mmcblk → partitions suffixées « p1 », sinon « 1 »
case "$TARGET" in *[0-9]) P="${TARGET}p" ;; *) P="$TARGET" ;; esac

# ---------------------------------------------------------------- mode d'installation
step "Comment installer ?"
cat <<EOF
    ${c_lilac}1${c_off}) ${c_bold}Effacer tout le disque${c_off} et installer PixelGlass seul
       ${c_dim}(supprime TOUT : Windows, fichiers, tout. Le plus simple et le plus fiable.)${c_off}
    ${c_lilac}2${c_off}) ${c_bold}Dual-boot${c_off} : installer À CÔTÉ de Windows, dans l'espace libre
       ${c_dim}(garde Windows. À FAIRE AVANT : réduire la partition Windows depuis Windows${c_off}
       ${c_dim} → « Gestion des disques » → Réduire, pour laisser ≥ 30 Go d'espace NON alloué.)${c_off}
EOF
MODE=$(ask "Ton choix (1/2) :" 1)

detect_esp() {   # affiche la partition ESP (EFI System) existante sur $TARGET, si elle existe
    lsblk -lnp -o NAME,PARTTYPE "$TARGET" 2>/dev/null \
        | awk 'tolower($2)=="c12a7328-f81f-11d2-ba4b-00a0c93ec93b"{print $1; exit}'
}

ROOTPART=""; ESPPART=""; WIPE=0
if [ "$MODE" = 2 ]; then
    [ "$FW" = uefi ] || die "Le dual-boot guidé n'est prévu que pour les PC UEFI (Windows récent). Pour un vieux PC BIOS, fais-le à la main."
    ESPPART=$(detect_esp)
    [ -n "$ESPPART" ] || die "Pas de partition EFI de Windows trouvée sur ce disque. Es-tu sûr que Windows est là ? Sinon choisis l'option 1."
    # taille du plus grand bloc libre (secteurs de 512o la plupart du temps)
    freeG=$(sgdisk --first-aligned-in-largest --end-of-largest "$TARGET" 2>/dev/null \
        | awk 'NR==1{s=$1} NR==2{e=$1} END{if(e>s) printf "%d", (e-s)*512/1024/1024/1024}')
    if [ -z "${freeG:-}" ] || [ "${freeG:-0}" -lt 25 ]; then
        die "Pas assez d'espace libre non alloué sur $TARGET (il faut ≥ 30 Go).
    → Démarre Windows, ouvre « Gestion des disques », clic droit sur C: → « Réduire le volume »,
      libère au moins 30 Go, puis relance ./setup.sh et choisis l'option 2."
    fi
    ok "ESP Windows : $ESPPART · espace libre : ~${freeG} Go"
    warn "Dual-boot : je vais créer UNE nouvelle partition dans l'espace LIBRE, sans toucher à Windows."
else
    WIPE=1
    warn "Option « tout effacer » : ${c_pink}${c_bold}TOUT$c_off le contenu de $TARGET va être SUPPRIMÉ."
fi

# ---------------------------------------------------------------- réglages système
step "Réglages"
HOSTNAME=$(ask "Nom de la machine :" pixelglass)
USERNAME=$(ask "Ton nom d'utilisateur (minuscules, sans espace) :" ronnie)
USERNAME=$(echo "$USERNAME" | tr 'A-Z' 'a-z' | tr -cd 'a-z0-9_-')
while :; do
    read -rsp "$(printf '%s➜%s Mot de passe pour %s : ' "$c_peach" "$c_off" "$USERNAME")" USERPASS; echo
    read -rsp "$(printf '%s➜%s   confirme : ' "$c_peach" "$c_off")" USERPASS2; echo
    [ -n "$USERPASS" ] && [ "$USERPASS" = "$USERPASS2" ] && break
    warn "les mots de passe sont vides ou différents, recommence."
done
SAMEPW=$(ask "Même mot de passe pour l'administrateur (root) ? (O/n)" O)
if [ "${SAMEPW^^}" = "N" ]; then
    while :; do
        read -rsp "$(printf '%s➜%s Mot de passe root : ' "$c_peach" "$c_off")" ROOTPASS; echo
        read -rsp "$(printf '%s➜%s   confirme : ' "$c_peach" "$c_off")" ROOTPASS2; echo
        [ -n "$ROOTPASS" ] && [ "$ROOTPASS" = "$ROOTPASS2" ] && break
        warn "recommence."
    done
else
    ROOTPASS="$USERPASS"
fi

# ---------------------------------------------------------------- DERNIÈRE CONFIRMATION
step "Récapitulatif"
cat <<EOF
    Disque        : ${c_bold}$TARGET${c_off}
    Mode          : $([ "$WIPE" = 1 ] && echo "${c_pink}EFFACER TOUT LE DISQUE${c_off}" || echo "Dual-boot (garde Windows)")
    Machine       : $HOSTNAME
    Utilisateur   : $USERNAME
    Démarrage     : $FW
EOF
echo
if [ "$WIPE" = 1 ]; then
    warn "Tape exactement ${c_bold}EFFACER${c_off} pour confirmer la suppression totale de $TARGET."
    c=$(ask "Confirmation :")
    [ "$c" = "EFFACER" ] || die "Annulé. Rien n'a été touché."
else
    c=$(ask "On y va ? (oui/non)" non)
    [ "${c,,}" = "oui" ] || die "Annulé. Rien n'a été touché."
fi

# ---------------------------------------------------------------- partitionnement
step "Partitionnement"
if [ "$WIPE" = 1 ]; then
    sgdisk --zap-all "$TARGET" >/dev/null 2>&1
    wipefs -a "$TARGET" >/dev/null 2>&1 || true
    if [ "$FW" = uefi ]; then
        sgdisk -n1:0:+1G  -t1:ef00 -c1:"EFI"  "$TARGET" >/dev/null
        sgdisk -n2:0:0    -t2:8300 -c2:"root" "$TARGET" >/dev/null
        partprobe "$TARGET" 2>/dev/null; sleep 2
        ESPPART="${P}1"; ROOTPART="${P}2"
        mkfs.fat -F32 "$ESPPART" >/dev/null 2>&1
    else
        sgdisk -a1 -n1:0:+1M -t1:ef02 "$TARGET" >/dev/null   # BIOS boot partition (GRUB)
        sgdisk -n2:0:0 -t2:8300 -c2:"root" "$TARGET" >/dev/null
        partprobe "$TARGET" 2>/dev/null; sleep 2
        ROOTPART="${P}2"
    fi
    mkfs.ext4 -F "$ROOTPART" >/dev/null 2>&1
    ok "disque préparé"
else
    # dual-boot : créer la racine dans le plus grand bloc libre, NE PAS toucher au reste
    before=$(lsblk -lnp -o NAME "$TARGET")
    sgdisk -n0:0:0 -t0:8300 -c0:"PixelGlass" "$TARGET" >/dev/null
    partprobe "$TARGET" 2>/dev/null; sleep 2
    after=$(lsblk -lnp -o NAME "$TARGET")
    ROOTPART=$(comm -13 <(echo "$before" | sort) <(echo "$after" | sort) | head -1)
    [ -b "$ROOTPART" ] || die "Échec de création de la partition. Rien d'autre n'a été modifié."
    mkfs.ext4 -F "$ROOTPART" >/dev/null 2>&1
    ok "nouvelle partition : $ROOTPART (Windows et l'ESP intacts)"
fi

# ---------------------------------------------------------------- montage
step "Montage"
mount "$ROOTPART" /mnt || die "montage racine impossible"
EFIDIR=""
if [ "$FW" = uefi ]; then
    if [ "$WIPE" = 1 ]; then
        # ESP neuve de 1 Go → on peut y mettre /boot directement
        EFIDIR=/boot; mkdir -p /mnt/boot; mount "$ESPPART" /mnt/boot || die "montage EFI impossible"
    else
        # dual-boot : l'ESP de Windows est souvent minuscule (100 Mo) → on l'utilise juste
        # pour le petit fichier de démarrage ( /efi ), les noyaux restent sur la racine ( /boot )
        EFIDIR=/efi; mkdir -p /mnt/efi; mount "$ESPPART" /mnt/efi || die "montage EFI impossible"
    fi
fi
ok "monté"

# ---------------------------------------------------------------- installation du système
step "Installation d'Arch + PixelGlass (le plus long : 10-30 min selon la connexion)"
BASE=(base base-devel linux linux-firmware sudo networkmanager grub efibootmgr os-prober
      git curl reflector)
# paquets PixelGlass (même liste que install.sh)
PG=(hyprland hyprlock hypridle hyprpolkitagent hyprland-guiutils
    xdg-desktop-portal-hyprland xdg-desktop-portal-gtk qt5-wayland qt6-wayland
    waybar nwg-dock-hyprland swaync swaybg libnotify
    kitty thunar thunar-archive-plugin thunar-volman gvfs tumbler ffmpegthumbnailer
    file-roller mousepad btop fastfetch pavucontrol nwg-look chromium
    spotify-launcher spotify-player cava python-gobject python-cairo gtk3 gtk-layer-shell
    code nodejs npm python-pip
    iio-sensor-proxy libxkbcommon pango cairo wayland wayland-protocols scdoc fontconfig
    pipewire pipewire-pulse pipewire-alsa wireplumber brightnessctl playerctl
    network-manager-applet bluez bluez-utils blueman
    grim slurp wl-clipboard cliphist jq python python-pillow
    xdg-user-dirs xdg-utils fuse2 polkit desktop-file-utils gtk-update-icon-cache
    ttf-jetbrains-mono-nerd inter-font noto-fonts noto-fonts-emoji
    papirus-icon-theme adw-gtk-theme gnome-themes-extra)
if pacman -Si rofi-wayland >/dev/null 2>&1; then PG+=(rofi-wayland); else PG+=(rofi); fi
# on garde seulement les paquets qui existent (pour ne pas bloquer toute l'install)
AVAIL=(); for p in "${BASE[@]}" "${PG[@]}"; do pacman -Si "$p" >/dev/null 2>&1 && AVAIL+=("$p"); done
pacstrap -K /mnt "${AVAIL[@]}" || die "pacstrap a échoué (voir les messages ci-dessus). Rien n'est démarrable, relance après avoir vérifié la connexion."
ok "système de base + paquets installés"

genfstab -U /mnt >> /mnt/etc/fstab
ok "table des partitions (fstab) écrite"

# ---------------------------------------------------------------- configuration dans le nouveau système
step "Configuration du système"
cp -a "$HERE" "/mnt/home/.pixelglass-src"

# Les mots de passe ne sont PAS écrits dans le script (sinon un caractère spécial
# comme ' $ \ ` le casserait). On les met dans un fichier lu puis effacé dans le chroot.
install -m 600 /dev/null /mnt/root/.pg-creds
printf '%s\n' "$USERPASS" >  /mnt/root/.pg-creds
printf '%s\n' "$ROOTPASS" >> /mnt/root/.pg-creds

cat > /mnt/root/pg-chroot.sh <<CHROOT
#!/usr/bin/env bash
set -uo pipefail
ln -sf /usr/share/zoneinfo/Europe/Paris /etc/localtime
hwclock --systohc 2>/dev/null || true
sed -i 's/^#\\(fr_FR.UTF-8 UTF-8\\)/\\1/; s/^#\\(en_US.UTF-8 UTF-8\\)/\\1/' /etc/locale.gen
locale-gen >/dev/null 2>&1
echo 'LANG=fr_FR.UTF-8' > /etc/locale.conf
echo 'KEYMAP=fr' > /etc/vconsole.conf
echo '$HOSTNAME' > /etc/hostname
printf '127.0.0.1 localhost\\n::1 localhost\\n127.0.1.1 %s\\n' '$HOSTNAME' > /etc/hosts

# utilisateur + mots de passe + sudo
id '$USERNAME' >/dev/null 2>&1 || useradd -m -G wheel -s /bin/bash '$USERNAME'
# mots de passe lus depuis le fichier (gère les caractères spéciaux), puis effacés
_upw=\$(sed -n '1p' /root/.pg-creds); _rpw=\$(sed -n '2p' /root/.pg-creds)
printf '%s:%s\n' '$USERNAME' "\$_upw" | chpasswd
printf 'root:%s\n' "\$_rpw" | chpasswd
unset _upw _rpw
shred -u /root/.pg-creds 2>/dev/null || rm -f /root/.pg-creds
sed -i 's/^# %wheel ALL=(ALL:ALL) ALL/%wheel ALL=(ALL:ALL) ALL/' /etc/sudoers

# services
systemctl enable NetworkManager >/dev/null 2>&1
systemctl enable bluetooth >/dev/null 2>&1 || true

# connexion automatique sur tty1 (pas besoin de taper le login) → Hyprland démarre seul
mkdir -p /etc/systemd/system/getty@tty1.service.d
cat > /etc/systemd/system/getty@tty1.service.d/autologin.conf <<AUTO
[Service]
ExecStart=
ExecStart=-/usr/bin/agetty --autologin $USERNAME --noclear %I \\\$TERM
AUTO

# bootloader GRUB (+ détection de Windows pour le dual-boot)
if [ -d /sys/firmware/efi/efivars ]; then
    grub-install --target=x86_64-efi --efi-directory='$EFIDIR' --bootloader-id=PixelGlass >/dev/null 2>&1
else
    grub-install --target=i386-pc '$TARGET' >/dev/null 2>&1
fi
sed -i 's/^#\\?GRUB_DISABLE_OS_PROBER=.*/GRUB_DISABLE_OS_PROBER=false/' /etc/default/grub
grep -q GRUB_DISABLE_OS_PROBER /etc/default/grub || echo 'GRUB_DISABLE_OS_PROBER=false' >> /etc/default/grub
sed -i 's/^GRUB_TIMEOUT=.*/GRUB_TIMEOUT=5/' /etc/default/grub
grub-mkconfig -o /boot/grub/grub.cfg >/dev/null 2>&1

# clavier à l'écran wvkbd (compilé en AZERTY) — base-devel est présent
if ! command -v wvkbd-mobintl >/dev/null; then
    sudo -u '$USERNAME' bash -c '
        WV=\$(mktemp -d)
        if git clone -q --depth 1 --branch v0.21 https://github.com/jjsullivan5196/wvkbd "\$WV/wvkbd" \
           && { python3 "/home/.pixelglass-src/home/.local/share/pixelglass/wvkbd/wvkbd-azerty.py" "\$WV/wvkbd" || true; } \
           && make -C "\$WV/wvkbd" wvkbd-mobintl ; then
            mkdir -p /home/$USERNAME/.local/bin
            install -Dm755 "\$WV/wvkbd/wvkbd-mobintl" /home/$USERNAME/.local/bin/wvkbd-mobintl
        fi
        rm -rf "\$WV" ' >/dev/null 2>&1
fi

# copie des fichiers PixelGlass dans le dossier de l'utilisateur, puis install.sh --files
cp -a /home/.pixelglass-src /home/$USERNAME/pixelglass
chown -R '$USERNAME':'$USERNAME' /home/$USERNAME/pixelglass
sudo -u '$USERNAME' bash -c 'cd ~/pixelglass && ./install.sh --files' >/dev/null 2>&1
rm -rf /home/.pixelglass-src
CHROOT

chmod +x /mnt/root/pg-chroot.sh
arch-chroot /mnt /root/pg-chroot.sh && ok "système configuré (utilisateur, bootloader, clavier fr, PixelGlass)" \
    || warn "un souci pendant la config (voir ci-dessus) — le système démarre peut-être quand même"
rm -f /mnt/root/pg-chroot.sh
rm -f /mnt/root/.pg-creds   # filet de sécurité si le chroot s'est arrêté avant de l'effacer

# ---------------------------------------------------------------- fin
umount -R /mnt 2>/dev/null || true
cat <<EOF

${c_peach}✦ Installation terminée !${c_off}
  Retire la clé USB, puis tape : ${c_bold}reboot${c_off}
  Le PC redémarre, se connecte tout seul, et ${c_cream}PixelGlass se lance${c_off}.
  Au 1er démarrage, il finit d'installer Spotify/Claude/l'éditeur en arrière-plan (sois patient 1-2 min).
  $([ "$WIPE" = 1 ] || echo "Dual-boot : au démarrage, le menu GRUB te laisse choisir PixelGlass ou Windows.")

EOF
