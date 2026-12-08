# ✦ PixelGlass

Un bureau Arch Linux + Hyprland en **pixel art**, avec du **verre dépoli façon macOS** : barre de menus en haut, dock en verre en bas, lanceur type Spotlight, centre de contrôle, écran de verrouillage. Le fond d'écran est un **lac de montagne en pixel art qui suit l'heure** (aube, jour, crépuscule, nuit), généré à la résolution exacte de ton écran.

Fait pour **Hyprland 0.55 ou plus récent** (la config est en Lua, le nouveau format obligatoire depuis la 0.57).

![aperçu](apercu-crepuscule.png)

---

## 🚀 Installation facile (recommandé) — `setup.sh`

Plus besoin de faire `archinstall` à la main. Un seul script fait **tout** : il pose quelques questions simples (disque, dual-boot ou pas, Wi-Fi, utilisateur) puis installe Arch **et** PixelGlass tout seul.

1. Prépare une clé USB avec **Ventoy**, copie dessus l'**ISO d'Arch** + le dossier `pixelglass` (ou son zip, décompressé).
2. Démarre le PC sur la clé → choisis l'ISO d'Arch → attends l'écran noir (`root@archiso`).
3. Monte la clé et lance le script. Par exemple, si ta clé Ventoy est montée :
   ```bash
   # trouve la clé avec « lsblk », monte-la, puis :
   cd /chemin/vers/pixelglass
   ./setup.sh
   ```
4. Laisse-toi guider. À la fin : `reboot`, enlève la clé → **le PC se connecte tout seul et PixelGlass démarre**.

Le script met le clavier en français, rafraîchit les miroirs (pour éviter les erreurs de téléchargement), installe le bootloader (avec détection de Windows pour le dual-boot), et finit Spotify/Claude/l'éditeur au 1er démarrage.

> ⚠️ **Avant de l'utiliser pour de vrai ou de le partager : teste-le dans une machine virtuelle.** Il touche aux partitions, et l'option « tout effacer » supprime tout le disque. Voir la section **« Tester en VM »** plus bas.

> 💡 **Dual-boot** : garde Windows. À faire **avant**, depuis Windows : « Gestion des disques » → clic droit sur C: → « Réduire le volume » → libère **au moins 30 Go**. Le script installe PixelGlass dans cet espace libre sans toucher à Windows.

---

## Tester en VM (à faire avant le vrai PC)

1. Installe **VirtualBox** (gratuit, sur Windows).
2. Nouvelle machine → Type **Linux**, Version **Arch Linux (64-bit)**, 4 Go de RAM, 30 Go de disque. **Active l'EFI** : Configuration → Système → coche « Activer EFI ».
3. Démarre-la sur l'ISO d'Arch, branche le dossier `pixelglass` (dossier partagé, ou re-télécharge le zip dans la VM), et lance `./setup.sh` avec l'option **1 (tout effacer)** — ça efface le disque *de la VM*, aucun risque pour ton vrai PC.
4. Si ça boote sur PixelGlass dans la VM, c'est bon : tu peux le faire sur le vrai PC (ou le partager).

---

## Installer à la main (si tu préfères, ou si setup.sh coince)

### 1. Installer Arch sur le portable (si ce n'est pas déjà fait)

1. Télécharge l'ISO sur archlinux.org, mets-la sur une clé USB (Rufus ou Ventoy depuis Windows), démarre dessus.
2. Wi-Fi : `iwctl` → `station wlan0 connect "NomDuWifi"` → `exit`.
3. Lance `archinstall` et choisis :
   - **Profil : `Minimal`** (PixelGlass installe tout le reste)
   - **Audio : `pipewire`**
   - **Réseau : `NetworkManager`**
   - **Langue : `fr_FR.UTF-8`**, clavier `fr`
   - crée ton utilisateur avec les droits **sudo**
4. Redémarre, enlève la clé, connecte-toi.

### 2. Installer PixelGlass

Copie le dossier `pixelglass` sur le portable (clé USB, ou `git clone` si tu le mets sur ton GitHub), puis :

```bash
cd pixelglass
./install.sh
```

Le script : installe les paquets (en sautant ceux qui n'existeraient plus), sauvegarde tes anciennes configs, copie tout, génère le ciel, active réseau/Bluetooth/son, et fait démarrer Hyprland tout seul quand tu te connectes sur tty1. Il vérifie aussi la config avec `Hyprland --verify-config`.

Redémarre → connecte-toi → c'est parti. Si tu as déjà un écran de connexion (SDDM…), choisis juste « Hyprland ».

`./install.sh --no-pkgs` = recopier uniquement les configs (après une modif, par ex.).

---

## Raccourcis

| Touches | Action |
|---|---|
| `SUPER + Espace` | Lanceur (Spotlight) |
| `SUPER + Entrée` | Terminal |
| `SUPER + E` / `B` / `P` | Fichiers / VOID / PRISM |
| `SUPER + A` / `SUPER + MAJ + A` | Spotify / Spotify Lite |
| `SUPER + MAJ + M` | Widget musique (afficher / masquer) |
| `SUPER + X` | PixelGlass Code |
| `SUPER + MAJ + T` / `SUPER + K` | Mode tablette / clavier à l'écran |
| `SUPER + C` / `SUPER + MAJ + C` / `SUPER + ALT + C` | Claude Code / question rapide / claude.ai |
| `SUPER + Q` | Fermer la fenêtre |
| `SUPER + F` / `M` / `T` | Plein écran / agrandir / flottante |
| `SUPER + 1…0` (`& é " '`…) | Bureaux 1 à 10 (marche en AZERTY) |
| `SUPER + MAJ + 1…0` | Envoyer la fenêtre sur un bureau |
| `SUPER + N` | Centre de contrôle |
| `SUPER + V` | Historique du presse-papiers |
| `SUPER + ,` | Réglages |
| `SUPER + D` | Afficher / masquer le dock |
| `SUPER + L` | Verrouiller |
| `SUPER + Échap` | Éteindre / redémarrer / veille |
| `SUPER + MAJ + W` | Ambiance du ciel suivante |
| `Impr. écran` / `SUPER + MAJ + S` | Capture écran / zone |
| 3 doigts ← → | Changer de bureau |

La liste complète est aussi dans **Réglages → Raccourcis clavier**.

---

## Ce qu'il y a dedans

- **Barre du haut** (Waybar) : ✦ = menu PixelGlass (clic) / éteindre (clic droit), nom de l'appli active en gras comme sur Mac, bureaux en cœurs et points pixel, musique en cours au centre, puis ciel, Bluetooth, Wi-Fi, son, batterie, date, notifications. Toutes les icônes viennent de **PixelGlass Icons**, une police d'icônes pixel faite exprès (grille 12×12).
- **Dock en verre** (nwg-dock-hyprland) : Fichiers, Terminal, VOID, PRISM, Notes, Moniteur, Réglages + lanceur. Les icônes sont des tuiles pixel art 24×24 façon macOS, agrandies sans flou. Points pixel sous les applis ouvertes.
- **Centre de contrôle** (swaync) : tuiles Wi-Fi / Bluetooth / micro / ciel / capture / presse-papiers / réglages / éteindre, curseurs volume et luminosité (curseur carré), lecteur média, calendrier, notifications.
- **Lanceur** (rofi) façon Spotlight, en verre.
- **Écran de verrouillage** (hyprlock) : heure en gros pixels sur ton ciel flouté.
- **Veille auto** (hypridle) : luminosité baissée à 2 min 30, verrouillage à 5 min, écran éteint à 5 min 30, veille à 20 min.
- **Ciel pixel** : 4 ambiances qui changent seules (6 h aube, 9 h jour, 18 h crépuscule, 21 h nuit). Clic sur l'icône du ciel dans la barre pour changer, clic droit pour revenir en auto.
- Typo : **Departure Mono** (police pixel libre, licence OFL) pour l'interface, JetBrains Mono pour le terminal.

## VOID et PRISM

- **PRISM** : l'icône est dans le dock. Pour la version Linux, mets `extras/prism-build-linux.yml` dans ton dépôt `skxqnaz/prism` (dans `.github/workflows/`) et pousse un tag (`git tag v1.1.0 && git push --tags`) : GitHub fabrique l'AppImage tout seul. Ensuite, sur le portable : `pixelglass-get-prism` (le script d'install le fait déjà si la release existe). Ou bien pose un `PRISM.AppImage` dans `pixelglass/apps/` avant d'installer. PRISM devient le lecteur vidéo par défaut.
- **VOID** : en attendant une vraie version Linux, l'icône lance **VOID lite** = Chromium allégé (profil à part, moins de processus, services Google en arrière-plan coupés). Dès qu'un `VOID*.AppImage` existe dans `~/.local/share/pixelglass/apps/` (ou une commande `void-browser`), c'est lui qui est lancé. Page d'accueil réglable dans `~/.config/pixelglass/env`.

## Spotify

Trois morceaux, tous dans le style PixelGlass :

- **Spotify (le vrai)** — `SUPER + A` ou l'icône vinyle du dock. C'est le client officiel (paquet `spotify-launcher` d'Arch, qui télécharge Spotify directement depuis Spotify), habillé avec le thème **PixelGlass** via Spicetify : typo pixel pour les titres, cartes arrondies, barre de lecture en blocs, ombres pixel. Il tourne en Wayland natif et la fenêtre est légèrement translucide. Ambiance au choix dans `~/.config/pixelglass/env` : `SPOTIFY_SCHEME="dusk"`, `"night"` ou `"day"`. Le thème se réapplique tout seul quand Spotify se met à jour ; si une mise à jour de Spotify casse Spicetify, Spotify se lance quand même, juste sans le thème (et te prévient).
- **Spotify Lite** — `SUPER + MAJ + A` ou la cassette. `spotify_player` dans un petit terminal flottant : ~30 Mo de RAM au lieu de ~400, pochette, paroles, égaliseur, ton compte Premium. Au premier lancement, une page de connexion Spotify s'ouvre dans le navigateur.
- **Widget musique** — posé sur le bureau (en bas à gauche, sous les fenêtres) dès que quelque chose joue : pochette **pixelisée**, couleur d'accent tirée de la pochette, égaliseur en blocs qui suit le vrai son (cava), progression en blocs, boutons. Il marche aussi avec PRISM, VOID, YouTube… Clic sur la pochette = ouvrir le lecteur. Position : `MUSIC_WIDGET_POS` dans `~/.config/pixelglass/env`. Dans la barre du haut : clic droit sur la musique = afficher/masquer le widget, clic molette = ouvrir Spotify.

## Claude dans PixelGlass

- **Claude Code** (`SUPER + C`, ou clic droit sur ✦ violet dans la barre) : le vrai Claude Code (installeur officiel) dans un terminal flottant, ouvert dans `~/Projets`. Premier lancement : connexion à ton compte Claude dans le navigateur.
- **Question rapide** (`SUPER + MAJ + C`, ou clic sur ✦ violet) : tu tapes ta question dans une barre façon Spotlight, la réponse s'affiche dans une bulle-terminal ; `c` pour continuer la conversation.
- **Claude (claude.ai)** (`SUPER + ALT + C`, ou l'icône dans le dock) : le chat dans sa propre fenêtre d'appli.
- **MCP PixelGlass** : Claude a des « mains » sur ton bureau. Dans Claude Code tu peux dire « mets l'ambiance nuit », « mets la musique suivante », « baisse le son à 30 % », « regarde mon écran et dis-moi ce qui cloche », « ouvre Spotify », « va sur le bureau 3 »… Outils : état du bureau, notification, ciel, musique, volume, luminosité, capture d'écran (Claude voit l'image), fenêtres, bureaux, ouvrir une appli ou un lien. Le serveur est dans `~/.local/share/pixelglass/mcp/` (Python, sans dépendance) et `/mcp` dans Claude Code le montre.

## PixelGlass Code (l'éditeur)

`SUPER + X` ou l'icône `</>` du dock. C'est **Code - OSS** (la version libre de VS Code, paquet officiel d'Arch) avec :
- le thème **PixelGlass** (fait maison : mêmes couleurs que tout l'OS, crochets colorés, terminal assorti) ;
- des réglages propres (JetBrains Mono, curseur bloc, défilement doux, télémétrie coupée) ;
- l'extension officielle **Claude Code** (depuis Open VSX) : Claude dans un panneau de l'éditeur, qui voit ton fichier ouvert et ta sélection, propose ses modifs en diff. L'extension lance un petit serveur MCP local (`ide`) : quand tu tapes `claude` dans le terminal de l'éditeur ou `/ide` dans Claude Code, il se branche directement sur l'appli. Le MCP PixelGlass y est dispo aussi.

`pixelglass-code-setup` réinstalle le thème et l'extension si besoin (sans écraser tes réglages).

## Éditions exclusives PixelGlass

- **VOID lite** a sa propre édition : un **nouvel onglet pixel animé** (ciel qui suit l'heure, étoiles qui scintillent, lucioles la nuit, horloge, recherche en verre, raccourcis) + un **thème de couleurs** PixelGlass pour la barre d'onglets. Ça n'existe que sur PixelGlass.
- **PRISM** (et le vrai VOID plus tard) : `extras/apps-pixelglass/` contient `pixelglass-theme.js`, deux lignes à mettre dans le `main.js` de l'appli. Sur PixelGlass, l'appli charge `~/.local/share/pixelglass/themes/prism.css` (typo pixel, verre, barres en blocs, accent qui suit le ciel) ; partout ailleurs elle reste normale.

## Mode tablette (PC tactiles, 2-en-1)

Bouton tablette dans la barre (ou tuile du centre de contrôle, ou `SUPER + MAJ + T`). Sur les 2-en-1, il s'active **tout seul** quand tu replies l'écran (capteur « Tablet Mode Switch »).

- **Tout passe en ×2 / ×3** : barre de 48 px en police pixel 22 px, dock avec icônes 72 px, coins plus ronds. Comme c'est des multiples exacts de la grille pixel, ça reste net.
- **Barre tactile** : grille d'applis, clavier, verrou de rotation, Claude, fermer la fenêtre ✕, retour au mode bureau.
- **Lanceur Launchpad** : grande grille d'icônes de 72 px à toucher.
- **Clavier à l'écran AZERTY** (wvkbd, aux couleurs PixelGlass, plaque en verre) : il reste caché et **ne sort que quand tu touches un champ où on peut écrire**, puis se range tout seul. Rangée d'accents français en haut (é è ê à ç ù â î ô œ), puis chiffres, AZERTY, apostrophe ; appui long sur une lettre = ses variantes. Bouton ⌨ ou `SUPER + K` pour le forcer. En mode bureau (clavier physique), il ne sort jamais tout seul.
- **Rotation auto** avec l'accéléromètre (iio-sensor-proxy) : l'écran **et** le tactile tournent ensemble. Verrou dans la barre.
- **Gestes** : glisser depuis le bord de l'écran pour changer de bureau ; le curseur disparaît quand tu touches l'écran.
- **Fenêtres en grand**, une appli à la fois, comme sur iPad.

## Personnaliser

- `~/.config/hypr/user.lua` : tes réglages Hyprland (écran, clavier, raccourcis…), jamais écrasés.
- `~/.config/pixelglass/env` : dock auto-masqué, page d'accueil de VOID.
- Couleurs : `~/.config/waybar/style.css`, `~/.config/swaync/style.css`, `~/.config/rofi/pixelglass.rasi`.
- Régénérer le ciel (après un changement d'écran) : `pixelglass-sky --regen`.

## Si un truc coince

- Journal du démarrage : `$XDG_RUNTIME_DIR/pixelglass-session.log`
- Config Hyprland : `Hyprland --verify-config -c ~/.config/hypr/hyprland.lua`
- Relancer le dock / la barre : `pixelglass-dock`, `pkill waybar; waybar &`
- Revenir en arrière : tes anciennes configs sont dans `~/.config/pixelglass-backup-<date>/`.
