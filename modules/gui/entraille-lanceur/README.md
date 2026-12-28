# entraille-lanceur

Lanceur centré façon Spotlight, ouvert par la **touche Windows**, sur le principe de la recherche
Ctrl+Espace de WorkTable. Remplace le menu des applications (Kickoff) de la barre du haut.

## Fonctionnement (étape 1)
- Widget `org.entraille.lanceur` (`X-Plasma-Provides: org.kde.plasma.launchermenu` : c'est lui que la touche
  Windows active). Dans la barre du haut : une loupe, qui ouvre aussi le lanceur.
- Fenêtre plein écran transparente, sans flou (`Window` sans cadre, au-dessus, sur l'écran de la barre) : voile léger, palette de 640 px centrée à
  16 % du haut, fond noir et liseré blanc de la pilule et du dock (`fond_ilot`, `contour_alpha`), textes et tuiles de l'îlot, rayon 16, ombre, fondu de 140 ms et léger agrandissement (96 → 100 %, ressort commun `Ressort.qml`). Clic à côté, Échap ou perte du focus : fermeture.
- Recherche : moteur de KRunner (`Milou.ResultsModel`) → applis, fichiers, réglages, calcul, conversions, web…
  Résultats groupés (titres en majuscules), lignes de 40 px (icône, titre en 16 px, détail ; les applis sans détail, titre seul centré à côté de l'icône), « Entrée ↵ » sur la ligne choisie. **10 résultats au plus** : fenêtres ouvertes d'abord, puis applis, puis le reste (ordre de KRunner gardé dans chaque groupe ; `maxResultats`, `priorite()` dans `main.qml`).
- Clavier : ↑ ↓ (en boucle), Entrée lance, Échap ferme. Survol à la souris = sélection, clic = lancement.

## Tags (étape 2)
Un **mot-clé suivi d'une espace** devient un tag (pastille) qui précise la recherche ; Retour arrière dans un
champ vide ou clic sur la pastille (entièrement arrondie) le retire. Majuscules et accents ignorés.

| Mots-clés | Tag | Source KRunner |
|---|---|---|
| app, appli, application(s) | Applis | `krunner_services` |
| fichier(s), fic, file(s) | Fichiers | `baloosearch` |
| dossier(s), lieu(x) | Dossiers | `krunner_placesrunner` |
| reglage(s), param, parametres, settings | Réglages | `krunner_systemsettings` |
| calc, calcul | Calcul | `calculator` |
| conv, conversion, convertir | Conversion | `unitconverter` |
| fen, fenetre(s) | Fenêtres | `windows` |
| cmd, commande, shell | Commande | `krunner_shell` |
| recent(s) | Récents | `krunner_recentdocuments` |
| web | Web | `krunner_webshortcuts` |
| pdf · png · jpg, jpeg · doc, docx, odt | PDF · PNG · JPG · Documents | fichiers filtrés par extension |

Un seul tag de source à la fois (le nouveau remplace l'ancien) ; un tag de type peut s'ajouter à « Fichiers »
(seul, il implique les fichiers). Listes en tête de `main.qml` (`sources`, `types`).

## Heure et alimentation (étape 3)
Rangée du bas : heure (22 px) et date (majuscule en tête) à gauche ; à droite, **ronds d'alimentation** de 34 px
(DA des boutons de l'écran de verrouillage) avec un symbole fin, discret au repos et net au survol de la rangée ;
le nom de l'action remplace la date au survol. Verrouiller (cadenas) et Veille (lune) en vert, Déconnexion
(sortie) et Redémarrer (flèche circulaire) en orange, Éteindre en rouge
(`org.kde.plasma.private.sessions` → `SessionManagement`). Un rond n'apparaît que si l'action est possible. Déconnexion / redémarrage / extinction passent par la confirmation de KDE.

**Commandes tapées** : `shutdown`, `restart`, `sleep` (texte seul, sans tag) proposent en première ligne
« Éteindre l'ordinateur », « Redémarrer l'ordinateur », « Mettre en veille » (point de couleur) ; Entrée ou clic
l'exécute. Liste `commandes` en tête de `main.qml`.

**Minuteur** (avec `entraille-ilot`, sans effet sinon) : `timer 10` (minutes), `timer 90s`, `timer 1h30`,
`timer 2:30`, `timer stop` ; `minuteur` marche aussi. 24 h au plus. Écrit la clé `minuteur` de l'îlot.

## Icône cachée
Réglage `iconeCachee` (`contents/config/main.xml`, groupe General) : vrai → aucune icône dans la barre, le lanceur
s'ouvre seulement par la touche Windows. Posé par `entraille-ilot` (barre remplacée par l'îlot).

## Dépendances
- **`entraille-variables`** (requis) : valeurs du thème (couleurs, rayons, tailles, durées) lues à l'installation
  par `../entraille-variables/theme.py` (`~/.config/entraille/theme.json`, sinon valeurs de référence). Le fond
  de la palette est la matière commune du thème : `entraille-variables/qml/Matiere.qml` et `fond-ecran.sh`,
  copiés dans le widget à l'installation (ombre portée en matière opaque seulement).
- `entraille-verre` (facultatif) : flou de KWin pour la matière « verre » ; sans lui, teinte translucide seule.
- Barre du haut (`entraille-disposition`). Modules QML : `org.kde.milou`, `org.kde.kitemmodels`, `org.kde.plasma.private.sessions`.
- Pas de `sudo`.

## Fichiers touchés
- `~/.local/share/plasma/plasmoids/org.entraille.lanceur/`
- `~/.config/plasma-org.kde.plasma.desktop-appletsrc` (barre du haut : lanceur remplacé à la même place)
- Sauvegarde : `~/.local/state/linuxaddon/entraille-lanceur/origine` (lanceur d'origine)
