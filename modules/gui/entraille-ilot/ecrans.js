// Pilule sur les autres écrans (theme.json, clé ilot_ecrans ; MODE remplacé par install.sh) :
//   "principal" : îlot sur l'écran 0 seulement, barres du haut ajoutées par ce script retirées ;
//   "tous" / "curseur" : une barre du haut avec l'îlot (menu global, îlot, zone de notification, comme
//   l'écran principal) sur chaque autre écran. Une barre du haut déjà présente sans îlot est laissée telle quelle.
// Les barres ajoutées portent la marque entrailleEcran (configuration de l'îlot) : seules celles-là sont retirées.
var mode = MODE;
var hauts = panels().filter(function (p) { return p.location == "top"; })
                    .sort(function (a, b) { return a.screen - b.screen; });
// Écran débranché (screen -1) : sa barre reste dans la liste, sans être prise pour la principale.
var principal = hauts.filter(function (p) { return p.screen >= 0; })[0];
var bilan = [];
hauts.forEach(function (p) {
    if (p === principal) {
        return;
    }
    var ajoutee = p.widgets("org.entraille.ilot").some(function (w) {
        w.currentConfigGroup = ["General"];
        return w.readConfig("entrailleEcran", false) == true || w.readConfig("entrailleEcran", "") == "true";
    });
    if (ajoutee && mode == "principal") {
        bilan.push("écran " + p.screen + " : barre retirée");
        p.remove();
    } else if (ajoutee) {
        p.height = 36;
        p.hiding = "windowsgobelow";
    }
});
if (principal && mode != "principal") {
    for (var i = 0; i < screenCount; i++) {
        if (i == principal.screen) {
            continue;
        }
        var deja = panels().filter(function (p) { return p.location == "top" && p.screen == i; })[0];
        if (deja) {
            if (deja.widgets("org.entraille.ilot").length == 0) {
                bilan.push("écran " + i + " : barre du haut existante, laissée sans îlot");
            }
            continue;
        }
        var p = new Panel("org.kde.panel");
        p.screen = i;
        p.location = "top";
        p.addWidget("org.kde.plasma.appmenu");
        var ilot = p.addWidget("org.entraille.ilot");
        ilot.currentConfigGroup = ["General"];
        ilot.writeConfig("entrailleEcran", true);
        p.addWidget("org.kde.plasma.systemtray");
        p.height = 36;
        p.floating = false;
        p.hiding = "windowsgobelow";
        p.lengthMode = "fill";
        bilan.push("écran " + i + " : barre avec îlot ajoutée");
    }
}
print("OK " + (bilan.length ? bilan.join(" ; ") : "rien à changer"));
