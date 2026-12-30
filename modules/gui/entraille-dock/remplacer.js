// Remplace le gestionnaire de tâches du panneau du bas par Entraille Dock (applis épinglées conservées)
// et règle le panneau : plus haut (place du zoom), non flottant, masquage automatique.
// Panneau de l'écran principal (0) : les autres écrans peuvent avoir le leur (ecrans.js).
// Panneau d'un écran débranché (screen -1) : jamais pris pour le principal.
var bas = panels().filter(function (p) { return p.location == "bottom" && p.screen >= 0; })
                 .sort(function (a, b) { return a.screen - b.screen; })[0];
if (!bas) {
    print("ERREUR : aucun panneau en bas de l'écran.");
} else {
    var lanceurs = [];
    ["org.kde.plasma.icontasks", "org.kde.plasma.taskmanager"].forEach(function (type) {
        bas.widgets(type).forEach(function (w) {
            w.currentConfigGroup = ["General"];
            var l = w.readConfig("launchers");
            if (l) { lanceurs = lanceurs.concat(l); }
            w.remove();
        });
    });
    if (bas.widgets("org.entraille.dock").length == 0) {
        var dock = bas.addWidget("org.entraille.dock");
        if (lanceurs.length) {
            dock.currentConfigGroup = ["General"];
            dock.writeConfig("launchers", lanceurs);
        }
    }
    // Zoom au survol (theme.json, clé zoom_dock ; remplacé par install.sh avant l'envoi).
    bas.widgets("org.entraille.dock").forEach(function (w) {
        w.currentConfigGroup = ["General"];
        w.writeConfig("zoom", ZOOM_DOCK);
    });
    bas.floating = false;
    bas.hiding = "autohide";          // masquage automatique façon macOS
    bas.height = HAUTEUR_DOCK;        // zoom + nom de l’appli survolée (calcul écrit par install.sh)
    print("OK");
}
