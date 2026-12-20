// Bulles de Plasma rendues invisibles (opacité 0) : l'îlot Entraille les remplace.
// - Bulles d'affichage : volume, luminosité, micro, disposition du clavier…
// - Bulles de notification de l'applet de notifications (caché dans la barre). KWin refuse de les déplacer :
//   install.sh les fait apparaître en haut au centre (PopupPosition=TopCenter), sous l'îlot, qui est au-dessus.
// KWin crée une nouvelle fenêtre à chaque apparition de bulle : chaque nouvelle fenêtre est traitée.
// (resourceClass de plasmashell : org.kde.plasmashell, d'où le test sur resourceName.)
function cacher(w) {
    if (w.resourceName == "plasmashell" && (w.onScreenDisplay || w.notification || w.criticalNotification)) {
        w.opacity = 0;
    }
}
workspace.windowList().forEach(cacher);
workspace.windowAdded.connect(cacher);
