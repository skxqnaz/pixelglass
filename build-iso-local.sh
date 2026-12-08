#!/usr/bin/env bash
# ===========================================================================
#  Construit l'ISO bootable PixelGlass — EN LOCAL, sur une machine Arch Linux
#  (c'est aussi ce que lance la CI GitHub). Pas besoin de GitHub pour l'utiliser.
#
#  Prerequis :  sudo pacman -S archiso
#  Usage     :  sudo ./build-iso-local.sh [dossier_de_sortie]
#               (par defaut, l'ISO sort dans ./out/)
#
#  Resultat  :  une ISO « tout-en-un ». Tu la graves (Rufus/Etcher/dd), tu bootes
#               dessus, et l'installateur PixelGlass demarre TOUT SEUL.
# ===========================================================================
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
OUT="${1:-$HERE/out}"

[ "$(id -u)" = 0 ] || { echo "  Lance-moi en root :  sudo ./build-iso-local.sh"; exit 1; }
command -v mkarchiso >/dev/null || { echo "  Installe d'abord archiso :  sudo pacman -S archiso"; exit 1; }
[ -d "$HERE/iso/overlay" ] || { echo "  Lance-moi depuis le dossier pixelglass (celui qui contient iso/)."; exit 1; }
RELENG=/usr/share/archiso/configs/releng
[ -d "$RELENG" ] || { echo "  Profil releng introuvable ($RELENG). Le paquet archiso est-il installe ?"; exit 1; }

echo "  * Preparation du profil (releng + surcouche PixelGlass)…"
WORK="$(mktemp -d)"; PROFILE="$WORK/profile"
trap 'rm -rf "$WORK"' EXIT

cp -r "$RELENG" "$PROFILE"
cp -rT "$HERE/iso/overlay" "$PROFILE/airootfs"

# payload = tout le depot, sauf ce qui ne sert pas dans l'ISO
mkdir -p "$PROFILE/airootfs/root/pixelglass"
( cd "$HERE" && tar \
    --exclude=./.git --exclude=./.github --exclude=./iso \
    --exclude=./out --exclude=./windows \
    -cf - . ) | tar -C "$PROFILE/airootfs/root/pixelglass" -xf -

# paquets de l'installateur
cat "$HERE/iso/extra-packages.txt" >> "$PROFILE/packages.x86_64"

# identite de l'ISO
sed -i 's/^iso_name=.*/iso_name="pixelglass"/'                   "$PROFILE/profiledef.sh"
sed -i 's/^iso_label=.*/iso_label="PIXELGLASS"/'                 "$PROFILE/profiledef.sh"
sed -i 's/^iso_publisher=.*/iso_publisher="PixelGlass"/'         "$PROFILE/profiledef.sh"
sed -i 's/^iso_application=.*/iso_application="PixelGlass Live"/' "$PROFILE/profiledef.sh"

# droits d'execution de nos scripts
sed -i '/^file_permissions=(/a\  ["/usr/local/bin/pixelglass-install"]="0:0:0755"\n  ["/root/pixelglass/setup.sh"]="0:0:0755"\n  ["/root/pixelglass/install.sh"]="0:0:0755"' "$PROFILE/profiledef.sh"

echo "  * Construction de l'ISO (mkarchiso) — ca prend 10-20 min…"
mkdir -p "$OUT"
mkarchiso -v -w "$WORK/work" -o "$OUT" "$PROFILE"

echo
echo "  ✦ ISO prete :"
ls -lh "$OUT"/*.iso
echo
echo "  Grave-la sur une cle (Rufus en mode DD, ou :  sudo dd if=\"\$(ls $OUT/*.iso)\" of=/dev/sdX bs=4M status=progress oflag=sync )"
echo "  Boote dessus → l'installateur PixelGlass demarre tout seul."
