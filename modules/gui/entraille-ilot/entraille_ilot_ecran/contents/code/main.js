// Écran du curseur → configuration de chaque îlot Entraille (clé ecranActif), par le script de Plasma.
// Utilisé quand ilot_ecrans vaut « tous » (notifications et activités sur l'écran du curseur seulement) ou
// « curseur » (seule la pilule de cet écran est affichée). Un appel D-Bus seulement quand l'écran change.
var dernier = "";
function maj() {
    var ecran = workspace.screenAt(workspace.cursorPos);
    if (!ecran || ecran.name == dernier) {
        return;
    }
    dernier = ecran.name;
    callDBus("org.kde.plasmashell", "/PlasmaShell", "org.kde.PlasmaShell", "evaluateScript",
        "panels().forEach(function (p) { p.widgets('org.entraille.ilot').forEach(function (w) {"
        + " w.currentConfigGroup = ['General']; w.writeConfig('ecranActif', '" + ecran.name + "'); }); });");
}
workspace.cursorPosChanged.connect(maj);
maj();
