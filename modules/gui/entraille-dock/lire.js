// Affiche l'état actuel du panneau du bas (sauvegardé par install.sh).
// Panneau de l'écran principal (0) : les autres écrans peuvent avoir le leur (ecrans.js).
// Panneau d'un écran débranché (screen -1) : jamais pris pour le principal.
var bas = panels().filter(function (p) { return p.location == "bottom" && p.screen >= 0; })
                 .sort(function (a, b) { return a.screen - b.screen; })[0];
if (bas) {
    print(JSON.stringify({ height: bas.height, floating: bas.floating, hiding: bas.hiding }));
}
