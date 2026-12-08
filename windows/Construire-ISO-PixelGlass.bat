@echo off
title PixelGlass - Construire l'ISO (Docker, sans GitHub)
cd /d "%~dp0"
color 0E

echo.
echo   ########   P I X E L G L A S S  -  construction de l'ISO
echo   ########   (via Docker, sur ton PC, sans GitHub)
echo.

rem --- Docker installe ? ---
where docker >nul 2>&1
if errorlevel 1 (
  echo   [x] Docker n'est pas installe.
  echo.
  echo       Installe "Docker Desktop" :  https://www.docker.com/products/docker-desktop/
  echo       Lance-le, attends l'icone "running" en bas, PUIS relance ce fichier.
  echo.
  pause & exit /b 1
)

rem --- Docker demarre ? ---
docker info >nul 2>&1
if errorlevel 1 (
  echo   [x] Docker Desktop ne repond pas.
  echo       Ouvre "Docker Desktop", attends qu'il soit demarre, puis relance ce fichier.
  echo.
  pause & exit /b 1
)

rem --- payload present ? ---
if not exist "%~dp0pixelglass\build-iso-local.sh" (
  echo   [x] Dossier "pixelglass" introuvable a cote de ce fichier.
  echo       Decompresse TOUT le zip dans le meme dossier, puis relance.
  echo.
  pause & exit /b 1
)

if not exist "%~dp0out" mkdir "%~dp0out"

echo   [i] Construction en cours dans un conteneur Arch Linux.
echo       La 1ere fois, ca telecharge Arch (~500 Mo) puis build l'ISO : 10-20 min.
echo       Laisse la fenetre ouverte.
echo.

docker run --rm --privileged ^
  -v "%~dp0pixelglass":/src ^
  -v "%~dp0out":/out ^
  archlinux:latest ^
  bash -c "pacman -Sy --noconfirm archlinux-keyring && pacman -Syu --noconfirm && pacman -S --noconfirm --needed archiso && cd /src && bash build-iso-local.sh /out"

if errorlevel 1 (
  echo.
  echo   [x] La construction a echoue.
  echo       - verifie que Docker Desktop tourne et que tu as Internet ;
  echo       - si l'erreur parle de "loop" / "mount", dis-le moi, je te donne le reglage.
  echo.
  pause & exit /b 1
)

echo.
echo   ================================================================
echo    ISO PRETE !  Elle est dans le dossier :  %~dp0out
echo.
echo    Etape suivante :
echo     1. grave l'ISO (fichier .iso du dossier "out") avec Rufus, en mode DD,
echo        sur une cle USB (>= 4 Go, elle sera effacee) ;
echo     2. boote dessus (menu de boot : souvent F12) ;
echo     3. l'installateur PixelGlass demarre TOUT SEUL. Choisis l'option 2 (Dual-boot).
echo   ================================================================
echo.
pause
