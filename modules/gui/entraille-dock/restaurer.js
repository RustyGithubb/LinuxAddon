// Remet le gestionnaire de tâches de Plasma (applis épinglées conservées) et l'état du panneau.
var etat = __ETAT__;
// Panneau de l'écran principal (0) : les autres écrans peuvent avoir le leur (ecrans.js).
// Panneau d'un écran débranché (screen -1) : jamais pris pour le principal.
var bas = panels().filter(function (p) { return p.location == "bottom" && p.screen >= 0; })
                 .sort(function (a, b) { return a.screen - b.screen; })[0];
if (bas) {
    bas.widgets("org.entraille.dock").forEach(function (w) {
        w.currentConfigGroup = ["General"];
        var l = w.readConfig("launchers");
        w.remove();
        var taches = bas.addWidget("org.kde.plasma.icontasks");
        if (l && l.length) {
            taches.currentConfigGroup = ["General"];
            taches.writeConfig("launchers", l);
        }
    });
    if (etat) {
        bas.height = etat.height;
        bas.floating = etat.floating;
        bas.hiding = etat.hiding;
    }
    print("OK");
}
