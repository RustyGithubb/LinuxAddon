// Remet le lanceur d'origine (__ORIGINE__) à la place du lanceur Entraille.
var haut = panels().filter(function (p) { return p.location == "top"; })[0];
if (haut) {
    var origine = "__ORIGINE__";
    haut.widgets("org.entraille.lanceur").forEach(function (w) {
        var place = w.index;
        w.remove();
        if (origine != "aucun" && haut.widgets(origine).length == 0) {
            var l = haut.addWidget(origine);
            l.index = place;
        }
    });
    print("OK");
}
