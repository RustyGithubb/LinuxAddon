// Ajoute le presse-papiers Entraille (sans icône) à la barre du haut et lui donne le raccourci Windows+V.
var haut = panels().filter(function (p) { return p.location == "top"; })[0];
if (!haut) {
    print("ERREUR : aucun panneau en haut de l'écran.");
} else {
    var w = haut.widgets("org.entraille.pressepapiers")[0] || haut.addWidget("org.entraille.pressepapiers");
    w.globalShortcut = "Meta+V";
    print("OK");
}
