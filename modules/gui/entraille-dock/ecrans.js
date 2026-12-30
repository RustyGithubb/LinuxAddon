// Dock sur les autres écrans (theme.json, clé dock_ecrans ; MODE, ZOOM_DOCK et HAUTEUR_DOCK remplacés par install.sh) :
//   "principal" : dock sur l'écran 0 seulement, panneaux du bas ajoutés par ce script retirés ;
//   "tous" : un panneau du bas avec le dock sur chaque autre écran, mêmes applis épinglées (copiées à la
//   création) et même réglage que l'écran principal. Un panneau du bas déjà présent sans dock est laissé tel quel.
// Les panneaux ajoutés portent la marque entrailleEcran (configuration du dock) : seuls ceux-là sont retirés.
var mode = MODE;
var bas = panels().filter(function (p) { return p.location == "bottom"; })
                  .sort(function (a, b) { return a.screen - b.screen; });
// Écran débranché (screen -1) : son panneau reste dans la liste, sans être pris pour le principal.
var principal = bas.filter(function (p) { return p.screen >= 0; })[0];
var bilan = [];
bas.forEach(function (p) {
    if (p === principal) {
        return;
    }
    var ajoute = p.widgets("org.entraille.dock").some(function (w) {
        w.currentConfigGroup = ["General"];
        return w.readConfig("entrailleEcran", false) == true || w.readConfig("entrailleEcran", "") == "true";
    });
    if (ajoute && mode == "principal") {
        bilan.push("écran " + p.screen + " : dock retiré");
        p.remove();
    } else if (ajoute) {
        p.height = HAUTEUR_DOCK;     // taille du dock changée depuis la création du panneau
    }
});
if (principal && mode != "principal") {
    var lanceurs = [];
    principal.widgets("org.entraille.dock").forEach(function (w) {
        w.currentConfigGroup = ["General"];
        lanceurs = w.readConfig("launchers") || [];
    });
    for (var i = 0; i < screenCount; i++) {
        if (i == principal.screen) {
            continue;
        }
        var deja = panels().filter(function (p) { return p.location == "bottom" && p.screen == i; })[0];
        if (deja) {
            if (deja.widgets("org.entraille.dock").length == 0) {
                bilan.push("écran " + i + " : panneau du bas existant, laissé sans dock");
            }
            continue;
        }
        var p = new Panel("org.kde.panel");
        p.screen = i;
        p.location = "bottom";
        var dock = p.addWidget("org.entraille.dock");
        dock.currentConfigGroup = ["General"];
        dock.writeConfig("entrailleEcran", true);
        dock.writeConfig("zoom", ZOOM_DOCK);
        if (lanceurs.length) {
            dock.writeConfig("launchers", lanceurs);
        }
        p.floating = false;
        p.hiding = "autohide";
        p.height = HAUTEUR_DOCK;
        bilan.push("écran " + i + " : dock ajouté");
    }
}
print("OK " + (bilan.length ? bilan.join(" ; ") : "rien à changer"));
