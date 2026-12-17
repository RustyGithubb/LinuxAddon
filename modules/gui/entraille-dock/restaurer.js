// Remet le gestionnaire de tâches de Plasma (applis épinglées conservées) et l'état du panneau.
var etat = __ETAT__;
var bas = panels().filter(function (p) { return p.location == "bottom"; })[0];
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
