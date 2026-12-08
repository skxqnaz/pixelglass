# Lancement automatique de l'installateur PixelGlass sur la console live (tty1).
# Les autres consoles (Ctrl+Alt+F2...) donnent un shell normal, comme secours.
if [[ -o login && "$(tty)" == /dev/tty1 && -z "${PG_STARTED:-}" ]]; then
    export PG_STARTED=1
    clear
    /usr/local/bin/pixelglass-install
    # si l'installateur se termine ou est annule, on retombe sur un shell :
    echo
    echo "  (Installateur termine/annule. Tape 'pixelglass-install' pour relancer,"
    echo "   ou 'reboot' pour redemarrer. Autres consoles : Ctrl+Alt+F2.)"
fi
