// Remplace le menu des applications (Kickoff, ou tout autre lanceur) de la barre du haut
// par le lanceur Entraille, à la même place. Affiche le lanceur d'origine pour la sauvegarde.
var LANCEURS = ["org.kde.plasma.kickoff", "org.kde.plasma.kicker", "org.kde.plasma.kickerdash"];
var haut = panels().filter(function (p) { return p.location == "top"; })[0];
if (!haut) {
    print("ERREUR : aucun panneau en haut de l'écran.");
} else {
    var origine = "";
    var place = 0;
    LANCEURS.forEach(function (type) {
        haut.widgets(type).forEach(function (w) {
            if (!origine) {
                origine = type;
                place = w.index;
            }
            w.remove();
        });
    });
    if (haut.widgets("org.entraille.lanceur").length == 0) {
        var l = haut.addWidget("org.entraille.lanceur");
        l.index = place;      // même place que le lanceur retiré (au début de la barre sinon)
    }
    print(origine || "aucun");
}
