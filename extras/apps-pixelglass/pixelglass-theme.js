// ✦ pixelglass-theme.js — édition PixelGlass pour tes applis Electron (PRISM, VOID…)
//
// Le thème ne s'active QUE sur l'OS PixelGlass : il cherche
//   ~/.local/share/pixelglass/themes/<appli>.css
// S'il n'existe pas (Windows, autre Linux…), rien ne change.
//
// Utilisation, dans le main.js de l'appli, après avoir créé la fenêtre :
//   require('./pixelglass-theme')(mainWindow, 'prism')     // ou 'void'
//
// Bonus : la classe <html class="pixelglass" data-sky="dusk"> suit l'ambiance du ciel
// de l'OS (aube / jour / crépuscule / nuit), mise à jour chaque minute.
const fs = require('fs');
const os = require('os');
const path = require('path');

module.exports = function pixelglassTheme(win, app) {
  if (process.platform !== 'linux') return false;
  const cssFile = path.join(os.homedir(), '.local/share/pixelglass/themes', `${app}.css`);
  if (!fs.existsSync(cssFile)) return false;

  const runtime = process.env.XDG_RUNTIME_DIR || '/tmp';
  const phaseFile = path.join(runtime, 'pixelglass-sky', 'phase');
  const readPhase = () => {
    try { return fs.readFileSync(phaseFile, 'utf8').trim(); } catch { return 'dusk'; }
  };
  let key = null;

  const apply = async () => {
    if (win.isDestroyed()) return;
    const wc = win.webContents;
    try {
      if (key) await wc.removeInsertedCSS(key);
      key = await wc.insertCSS(fs.readFileSync(cssFile, 'utf8'));
      await wc.executeJavaScript(
        `document.documentElement.classList.add('pixelglass');` +
        `document.documentElement.dataset.sky=${JSON.stringify(readPhase())};`
      );
    } catch (e) { /* fenêtre en cours de rechargement : on réessaiera */ }
  };

  win.webContents.on('did-finish-load', apply);
  if (!win.webContents.isLoading()) apply();

  // ambiance du ciel + rechargement à chaud du CSS
  const timer = setInterval(() => {
    if (win.isDestroyed()) return clearInterval(timer);
    win.webContents.executeJavaScript(
      `document.documentElement.dataset.sky=${JSON.stringify(readPhase())};`
    ).catch(() => {});
  }, 60_000);
  fs.watchFile(cssFile, { interval: 1500 }, apply);
  win.on('closed', () => { clearInterval(timer); fs.unwatchFile(cssFile, apply); });
  return true;
};
