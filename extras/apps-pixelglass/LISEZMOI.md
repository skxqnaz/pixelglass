# Éditions PixelGlass de PRISM et VOID

Thèmes exclusifs : ils ne s'activent que sur un PC qui a PixelGlass
(`~/.local/share/pixelglass/themes/prism.css` et `void.css`).

1. Copie `pixelglass-theme.js` à côté du `main.js` de PRISM (ou de VOID).
2. Après la création de la fenêtre :
   ```js
   require('./pixelglass-theme')(mainWindow, 'prism')   // 'void' pour VOID
   ```
3. Rebuild la version Linux (workflow `prism-build-linux.yml`).

Sur Windows ou un autre Linux, le fichier CSS n'existe pas → l'appli reste comme avant.
Sur PixelGlass : typo pixel, verre, barres en blocs, couleur d'accent qui suit l'ambiance du ciel,
et le CSS se recharge à chaud quand tu le modifies (pratique pour l'ajuster).

Les règles CSS sont génériques (elles visent les classes qui contiennent `control`, `panel`, `progress`…) :
pour un rendu parfait, il faut les caler sur les vraies classes de PRISM/VOID.

VOID lite (Chromium) a déjà son édition PixelGlass sans rien toucher : nouvel onglet pixel animé
+ thème de couleurs (dossier `~/.local/share/pixelglass/void/`).
