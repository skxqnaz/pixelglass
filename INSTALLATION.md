# Installer PixelGlass

Deux chemins, du plus simple au plus « clé en main ». **Dans les deux cas, teste
d'abord dans une machine virtuelle (VirtualBox/VMware) avant un vrai PC.**
L'installateur touche aux partitions ; « Effacer tout le disque » supprime tout.

---

## Chemin C — le plus simple, depuis Windows, SANS GitHub ⭐

Tu es sous Windows et tu veux PixelGlass à côté. Aucun dépôt, aucune ISO à
construire : **ISO officielle d'Arch + installateur sur une 2e clé/SD**.

Il te faut : une clé USB ≥ 4 Go (pour Arch, sera effacée) + une 2e clé ou carte SD
(pour l'installateur, non effacée).

1. Garde dans le **même dossier** : `Installer-PixelGlass-DualBoot.bat`,
   `pixelglass-dualboot.ps1` et le dossier `pixelglass/`.
2. **Double-clique `Installer-PixelGlass-DualBoot.bat`**, accepte les droits admin.
3. Laisse-toi guider : vérifs, **réduction de Windows** (sans perte), démarrage
   rapide coupé, **téléchargement de l'ISO officielle Arch + Rufus**, copie de
   l'installateur sur la 2e clé (étiquette `PIXELGLASS`), gravure de la clé Arch.
4. Redémarre sur la clé Arch (menu de boot : souvent **F12**), les deux clés
   branchées, et tape sur l'écran noir :

   ```
   loadkeys fr; mkdir -p /mnt2; mount -L PIXELGLASS /mnt2 && cd /mnt2/pixelglass && bash setup.sh
   ```
5. Choisis **l'option 2 (Dual-boot)**. Fini — Windows intact, menu au démarrage.

Un programme Windows ne peut pas installer Linux « en direct » : l'install réelle
se fait après le reboot sur la clé. L'assistant automatise tout le reste.
Le « Chemin B » (ISO unique bootable, zéro 2e clé) reste là si tu veux une ISO à
**distribuer** à d'autres — c'est le seul cas qui demande le dépôt + la CI.

---

## Chemin A — l'installateur sur une clé Arch officielle (dispo tout de suite)

Rien à compiler, rien à héberger. Il te faut juste la clé USB d'Arch Linux.

1. Télécharge l'ISO officielle Arch : <https://archlinux.org/download/>
2. Grave-la sur une clé USB avec **Rufus** (Windows, <https://rufus.ie>) ou
   **balenaEtcher** (<https://etcher.balena.io>). Mode « image dd » si Rufus demande.
3. Copie le dossier **`pixelglass/`** (celui-ci) sur une **2e clé USB** (ou sur la
   même, dans une partition de données) — ou garde-le sur un disque accessible.
4. Démarre le PC sur la clé Arch (menu de boot : F12 / F9 / Échap selon la marque).
5. Une fois sur l'invite `root@archiso`, branche la 2e clé et lance :

   ```bash
   # trouve la clé (souvent /dev/sdb1), monte-la, va dans le dossier :
   mount /dev/sdb1 /mnt 2>/dev/null; cd /mnt/pixelglass   # adapte sdb1 si besoin
   ./setup.sh
   ```

   Si tu ne sais pas quel périphérique c'est : `lsblk` liste les disques/clés.
6. Réponds aux questions (disque, dual-boot ou non, Wi-Fi, utilisateur). À la fin :
   `reboot`. PixelGlass démarre, et finit d'installer Spotify/Claude/l'éditeur au
   1er lancement (1-2 min en arrière-plan).

---

## Chemin B — l'ISO PixelGlass « tout-en-un » (bootable, comme l'ISO Arch) ⭐

**Une seule ISO.** Tu la graves comme l'ISO d'Arch, tu bootes dessus, et
**l'installateur démarre TOUT SEUL** (pas de commande, pas de 2e clé). C'est
l'expérience « à la Windows ». Le payload PixelGlass est déjà dans l'ISO.

Il faut juste **une machine Linux pour la fabriquer** (construire une ISO demande
`mkarchiso`, qui tourne sous Linux). Deux façons :

### B1 — tu la construis toi-même, sur ton Arch (SANS GitHub) ⭐
Tu as déjà un PixelGlass/Arch qui tourne → tu peux fabriquer l'ISO dessus :

```bash
sudo pacman -S archiso           # l'outil officiel de build d'ISO Arch
cd pixelglass                    # ce dossier (celui qui contient iso/ et build-iso-local.sh)
sudo ./build-iso-local.sh        # ~10-20 min
```
→ l'ISO sort dans `./out/pixelglass-AAAA.MM.JJ-x86_64.iso`. Grave-la, boote, c'est tout.

### B2 — tu laisses GitHub la construire (si tu n'as pas de machine Arch sous la main)
1. Dépôt GitHub vide **`pixelglass`** (<https://github.com/new>, sans README).
2. Pousse ce dossier :
   ```bash
   cd pixelglass
   git init && git add -A && git commit -m "PixelGlass"
   git branch -M main
   git remote add origin https://github.com/skxqnaz/pixelglass.git
   git push -u origin main
   ```
3. *Releases → Draft a new release → tag `v1.0.0` → Publish* (comme PRISM).
4. GitHub construit l'ISO (~15 min, onglet *Actions*) et l'attache à la release.

> La CI lance **exactement le même `build-iso-local.sh`** que toi en local.

### Ce que fait le build (B1 et B2, identique)
- part du profil officiel **releng** d'Arch (robuste : on ne réécrit pas une liste
  de paquets critique au boot) ;
- pose la surcouche `iso/overlay/` : clavier **AZERTY**, et **lancement automatique
  de l'installateur** au démarrage (`/root/.zlogin`) ;
- copie le payload PixelGlass dans `/root/pixelglass` ;
- lance `mkarchiso`.

### Graver l'ISO
Rufus (mode **DD**) ou balenaEtcher sous Windows ; ou sous Linux :
`sudo dd if=out/pixelglass-*.iso of=/dev/sdX bs=4M status=progress oflag=sync`
(remplace `/dev/sdX` par ta clé — vérifie avec `lsblk` !).

---

## Important / limites
- **Connexion Internet requise pendant l'install** (les paquets Arch se téléchargent
  à ce moment-là). L'installateur propose Ethernet ou Wi-Fi.
- **UEFI recommandé** (tout PC récent). Le dual-boot guidé est UEFI uniquement.
- Dual-boot : **réduis d'abord la partition Windows depuis Windows** (Gestion des
  disques → Réduire) pour laisser ≥ 30 Go d'espace *non alloué*, puis choisis
  l'option 2.
- Je ne peux pas booter une ISO de mon côté : ces scripts sont validés
  syntaxiquement, mais **le test final en VM reste à faire** avant distribution.
