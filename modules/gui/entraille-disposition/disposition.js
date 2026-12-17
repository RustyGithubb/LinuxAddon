// Disposition Entraille : barre de menu en haut + dock centré en bas.
// Exécuté par plasmashell (API de script Plasma). Remplace tous les panneaux existants.

panels().forEach(function (p) { p.remove(); });

// Barre du haut : lanceur, menu global de l'appli active, ..., zone de notification, horloge.
var barre = new Panel;
barre.location = "top";
barre.height = Math.round(gridUnit * 1.6);
barre.floating = false;
barre.hiding = "none";
barre.addWidget("org.kde.plasma.kickoff");
barre.addWidget("org.kde.plasma.appmenu");
barre.addWidget("org.kde.plasma.panelspacer");
barre.addWidget("org.kde.plasma.systemtray");
var horloge = barre.addWidget("org.kde.plasma.digitalclock");
horloge.currentConfigGroup = ["Appearance"];
horloge.writeConfig("showDate", true);
horloge.writeConfig("dateDisplayFormat", "BesideTime");

// Dock : flottant, centré, ajusté à son contenu, icônes seules.
var dock = new Panel;
dock.location = "bottom";
dock.height = Math.round(gridUnit * 3.5);   // hauteur du dock = taille des icônes
dock.floating = true;
dock.alignment = "center";
dock.lengthMode = "fit";
dock.hiding = "none";
dock.addWidget("org.kde.plasma.icontasks");
