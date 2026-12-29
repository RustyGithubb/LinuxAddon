#!/usr/bin/env python3
"""Adapte LockScreenUi.qml (entraille-verrouillage) à l'écran de connexion. Usage : adapter.py <fichier>.

Seuls changent les accès propres à une session ouverte. Un passage introuvable arrête tout : l'écran de verrouillage a
changé, l'adaptation est à revoir.
"""
import sys
from pathlib import Path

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
     "    Connections {\n"
     "        target: greeterEventFilter\n"
     "        function onKeyPressed() { if (lockScreenRoot.enabled) Qt.callLater(() => lockScreenRoot.uiVisible = true); }\n"
     "    }\n\n"
     "    function valider() {\n"),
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
