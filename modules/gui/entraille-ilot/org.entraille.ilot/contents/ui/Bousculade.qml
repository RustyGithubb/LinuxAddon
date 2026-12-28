// Survol des trois bulles : celle qui est survolée s'étire et pousse ses voisines, chacune sur son ressort.
// La voisine directe réagit un peu après, la plus lointaine encore après : l'onde se propage.
// Clic : la bulle s'écrase (8 px en largeur, 4 en hauteur), ses voisines se rapprochent, puis tout rebondit.
// Souris partie : retour vif, sans rebond (règle d'animation).
import QtQuick

Item {
    id: b
    property int survol: -1             // bulle survolée : 0 gauche, 1 centre, 2 droite, -1 aucune
    property int ancre: -1              // panneau ouvert : il ne bouge pas, tout s'écarte de lui
    property real etirement: 14         // px gagnés en largeur par la bulle survolée

    property int appui: -1              // bulle sous le bouton de la souris, -1 aucune
    // Appui tenu au moins 90 ms : un clic bref se voit aussi.
    property int ecrasee: -1
    onAppuiChanged: {
        if (appui >= 0) {
            ecrasee = appui;
            tenue.restart();
        } else if (!tenue.running) {
            ecrasee = -1;
        }
    }
    Timer {
        id: tenue
        interval: 90
        onTriggered: b.ecrasee = b.appui
    }

    readonly property vector3d tasses: Qt.vector3d(tasse0.valeur, tasse1.valeur, tasse2.valeur)           // 0 à 1
    readonly property vector3d gonfles: Qt.vector3d(gonfle0.valeur, gonfle1.valeur, gonfle2.valeur)       // 0 à 1
    readonly property vector3d pousses: Qt.vector3d(pousse0.valeur, pousse1.valeur, pousse2.valeur)       // px
    readonly property bool enMouvement: gonfle0.running || gonfle1.running || gonfle2.running
        || tasse0.running || tasse1.running || tasse2.running || pousse0.running || pousse1.running || pousse2.running

    function poussee(i) {
        return survol < 0 ? 0 : Math.sign(i - survol) * (etirement / 2 - (ecrasee >= 0 ? 4 : 0));
    }
    component Gonfle: Ressort {
        property int bulle
        cible: b.survol === bulle ? 1 : 0
        reponse: b.survol >= 0 ? 340 : 240
        amortissement: b.survol >= 0 ? Style.rebond(0.42) : 1
        seuil: 0.004
    }
    component Pousse: Ressort {
        property int bulle
        readonly property int distance: b.survol >= 0 ? Math.abs(bulle - b.survol) : 0
        cible: b.poussee(bulle) - (b.ancre >= 0 ? b.poussee(b.ancre) : 0)
        reponse: b.survol < 0 ? 240 : distance === 2 ? 540 : 420
        amortissement: b.survol < 0 ? 1 : Style.rebond(0.36)
        seuil: 0.05
    }
    component Tasse: Ressort {
        property int bulle
        readonly property bool appuyee: b.ecrasee === bulle
        cible: appuyee ? 1 : 0
        reponse: appuyee ? 130 : 360
        amortissement: appuyee ? 1 : Style.rebond(0.35)
        seuil: 0.01
    }
    Tasse { id: tasse0; bulle: 0 }
    Tasse { id: tasse1; bulle: 1 }
    Tasse { id: tasse2; bulle: 2 }
    Gonfle { id: gonfle0; bulle: 0 }
    Gonfle { id: gonfle1; bulle: 1 }
    Gonfle { id: gonfle2; bulle: 2 }
    Pousse { id: pousse0; bulle: 0 }
    Pousse { id: pousse1; bulle: 1 }
    Pousse { id: pousse2; bulle: 2 }
}
