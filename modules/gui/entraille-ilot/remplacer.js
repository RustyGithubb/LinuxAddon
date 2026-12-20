// Barre du haut → îlot. Retire les widgets de la barre (sauf le lanceur Entraille, gardé pour la touche
// Windows mais sans icône), garde la zone de notification (cachée par l'îlot) et le menu global (à gauche,
// comme macOS), ajoute l'îlot, règle le panneau. Affiche l'état d'origine (JSON) pour la sauvegarde.
var haut = panels().filter(function (p) { return p.location == "top"; })[0];
if (!haut) {
    print("ERREUR : aucun panneau en haut de l'écran.");
} else {
    var etat = { height: haut.height, floating: haut.floating, hiding: haut.hiding,
                 lengthMode: haut.lengthMode, alignment: haut.alignment, widgets: [] };
    haut.widgets().forEach(function (w) {
        if (w.type == "org.entraille.lanceur") {
            w.currentConfigGroup = ["General"];
            w.writeConfig("iconeCachee", true);
        } else if (w.type == "org.kde.plasma.systemtray" || w.type == "org.kde.plasma.appmenu") {
            // Zone de notification gardée (cachée par l'îlot) : elle reçoit les notifications et fournit les
            // icônes des applis en arrière-plan avec leur clic et leur menu. Notée pour la restauration.
            etat.widgets.push({ type: w.type, index: w.index });
        } else if (w.type != "org.entraille.ilot") {
            var item = { type: w.type, index: w.index };
            if (w.type == "org.kde.plasma.digitalclock") {
                w.currentConfigGroup = ["Appearance"];
                item.showDate = w.readConfig("showDate", false);
            }
            etat.widgets.push(item);
            w.remove();
        }
    });
    // Menu global : à gauche, comme la barre de menus de macOS (l'îlot se centre sur l'écran, pas sur sa place).
    if (haut.widgets("org.kde.plasma.appmenu").length == 0) {
        haut.addWidget("org.kde.plasma.appmenu");
    }
    haut.widgets("org.kde.plasma.appmenu")[0].index = 0;
    if (haut.widgets("org.entraille.ilot").length == 0) {
        haut.addWidget("org.entraille.ilot");
    }
    if (haut.widgets("org.kde.plasma.systemtray").length == 0) {
        haut.addWidget("org.kde.plasma.systemtray");
    }
    haut.height = 36;
    haut.floating = false;
    haut.hiding = "none";
    haut.lengthMode = "fill";
    print(JSON.stringify(etat));
}
