// Affiche l'état actuel du panneau du bas (sauvegardé par install.sh).
var bas = panels().filter(function (p) { return p.location == "bottom"; })[0];
if (bas) {
    print(JSON.stringify({ height: bas.height, floating: bas.floating, hiding: bas.hiding }));
}
