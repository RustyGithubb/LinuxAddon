// Îlot → barre du haut d'origine (__ETAT__ : état sauvegardé par install.sh, ou null).
// Panneau de l'écran principal (0) : les autres écrans peuvent avoir le leur (ecrans.js).
// Barre d'un écran débranché (screen -1) : jamais prise pour la principale.
var haut = panels().filter(function (p) { return p.location == "top" && p.screen >= 0; })
                 .sort(function (a, b) { return a.screen - b.screen; })[0];
var etat = __ETAT__;
if (haut) {
    haut.widgets("org.entraille.ilot").forEach(function (w) { w.remove(); });
    // Zone de notification gardée (remise à sa place d'origine ci-dessous) ; applet de notifications seul
    // ajouté par une ancienne version de l'îlot.
    haut.widgets("org.kde.plasma.systemtray").forEach(function (w) { w.remove(); });
    haut.widgets("org.kde.plasma.notifications").forEach(function (w) { w.remove(); });
    // Menu global gardé à gauche par l'îlot : remis à sa place d'origine ci-dessous (sauvegarde).
    if (etat) {
        haut.widgets("org.kde.plasma.appmenu").forEach(function (w) { w.remove(); });
    }
    haut.widgets("org.entraille.lanceur").forEach(function (w) {
        w.currentConfigGroup = ["General"];
        w.writeConfig("iconeCachee", false);
    });
    if (etat) {
        var remis = [];
        etat.widgets.forEach(function (item) {
            var w = haut.addWidget(item.type);
            if (item.type == "org.kde.plasma.digitalclock" && item.showDate !== undefined) {
                w.currentConfigGroup = ["Appearance"];
                w.writeConfig("showDate", item.showDate);
            }
            remis.push({ w: w, index: item.index });
        });
        // Position d'origine (sauvegardes récentes) : placés dans l'ordre croissant.
        remis.filter(function (r) { return r.index !== undefined; })
             .sort(function (a, b) { return a.index - b.index; })
             .forEach(function (r) { r.w.index = r.index; });
        haut.height = etat.height;
        haut.floating = etat.floating;
        haut.hiding = etat.hiding;
        haut.lengthMode = etat.lengthMode;
        haut.alignment = etat.alignment;
        print("OK");
    } else {
        // Sans sauvegarde : barre minimale (zone de notification et horloge), hauteur par défaut.
        haut.addWidget("org.kde.plasma.systemtray");
        haut.addWidget("org.kde.plasma.digitalclock");
        haut.height = 32;
        haut.hiding = "none";      // le tiroir de l'îlot a pu laisser la barre en masquage auto
        print("SANS_SAUVEGARDE");
    }
}
