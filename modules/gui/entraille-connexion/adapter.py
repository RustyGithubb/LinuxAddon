#!/usr/bin/env python3
"""Adapte LockScreenUi.qml (entraille-verrouillage) à l'écran de connexion. Usage : adapter.py <fichier>.

Seuls changent les accès propres à une session ouverte. Un passage introuvable arrête tout : l'écran de verrouillage a
changé, l'adaptation est à revoir.
"""
import sys
from pathlib import Path

# KDE coupe l'écran environ 0,2 s après avoir accepté le mot de passe : trop court pour animer la sortie. Elle se joue donc
# avant l'envoi (authenticator.depart, Connexion.qml) : panneau et heure effacés, fond presque noir. Accepté : noir complet,
# d'où part l'écran de chargement. Refusé : tout revient, puis le champ est secoué.
DEPART = """    property real noir: 0
    Rectangle {
        anchors.fill: parent
        color: "black"
        opacity: ui.noir
    }
    Connections {
        target: authenticator
        function onDepart() {
            retour.stop();
            lockScreenRoot.enabled = false;
            lockScreenRoot.uiVisible = false;
            partir.start();
        }
    }
    ParallelAnimation {
        id: partir
        NumberAnimation { target: ui; property: "sortie"; to: 1; duration: ui.fondu; easing.type: Easing.InOutQuad }
        NumberAnimation { target: ui; property: "noir"; to: 0.65; duration: ui.fondu; easing.type: Easing.InQuad }
    }
    NumberAnimation { id: finirNoir; target: ui; property: "noir"; to: 1; duration: 120 }
    function revenir() {
        partir.stop();
        lockScreenRoot.enabled = true;
        lockScreenRoot.uiVisible = true;
        retour.start();
    }
    SequentialAnimation {
        id: retour
        ParallelAnimation {
            NumberAnimation { target: ui; property: "sortie"; to: 0; duration: ui.fondu; easing.type: Easing.InOutQuad }
            NumberAnimation { target: ui; property: "noir"; to: 0; duration: ui.fondu; easing.type: Easing.OutQuad }
        }
        ScriptAction { script: { champ.forceActiveFocus(); secousse.start(); } }
    }

"""

CHANGEMENTS = [
    # Éteindre : objet de l'écran de connexion (l'autre passe par la session ouverte).
    ("import org.kde.plasma.private.sessions\n", "import org.kde.plasma.login as PlasmaLogin\n"),
    ("    SessionManagement { id: sessionManagement }\n",
     "    readonly property var sessionManagement: PlasmaLogin.SessionManagement\n"),
    ("SessionManagement.ConfirmationMode.Skip", "PlasmaLogin.SessionManagement.ConfirmationMode.Skip"),
    ("function onAboutToSuspend()", "ignoreUnknownSignals: true\n        function onAboutToSuspend()"),
    # Changer d'utilisateur : le suivant de la liste, s'il y en a plusieurs.
    ("ok: sessionManagement.canSwitchUser", "ok: root.plusieurs"),
    ("sessionManagement.switchUser()", "root.utilisateurSuivant()"),
    # Clavier : l'écran de connexion ne transmet les touches que par ce signal tant que le champ est caché.
    # Après l'événement en cours : la touche Entrée qui réveille l'écran ne valide rien.
    ("    function valider() {\n",
     DEPART
     + "    Connections {\n"
     "        target: greeterEventFilter\n"
     "        function onKeyPressed() { if (lockScreenRoot.enabled) Qt.callLater(() => lockScreenRoot.uiVisible = true); }\n"
     "    }\n\n"
     "    function valider() {\n"),
    # Départ et retour de l'écran (voir DEPART).
    ("            if (authenticator.hadPrompt) {\n                ui.deverrouiller();\n",
     "            if (authenticator.hadPrompt) {\n                finirNoir.start();\n"),
    ("            secousse.start();\n        }\n        function onSucceeded()",
     "            ui.revenir();\n        }\n        function onSucceeded()"),
    # La session s'ouvre d'elle-même : le programme de connexion ne doit pas se fermer.
    ("        onFinished: Qt.quit()\n", ""),
    ('i18ndc("plasma_shell_org.kde.plasma.desktop", "@info:status", "Unlocking failed")',
     'i18nd("plasma_login", "Login Failed")'),
]

fichier = Path(sys.argv[1])
texte = fichier.read_text()
for avant, apres in CHANGEMENTS:
    if texte.count(avant) != 1:
        sys.exit(f"LockScreenUi.qml a changé, adaptation à revoir : {avant.strip()!r}")
    texte = texte.replace(avant, apres)
fichier.write_text(texte)
