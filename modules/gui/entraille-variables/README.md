# entraille-variables

Variables du thème **Entraille** : une seule source pour les couleurs, opacités, rayons, tailles et durées
partagées par les modules (fenêtres, décoration, Plasma, Kvantum, GTK, Firefox, couleurs, animations, îlot,
dock, lanceur). Base de la future interface de réglage du thème.

## Fonctionnement
- `theme.json` : valeurs de référence, par section (`couleurs`, `opacites`, `formes`, `animations`, `matiere`,
  `ilot`…). Chaque clé est unique toutes sections confondues.
- `~/.config/entraille/theme.json` : réglages de l'utilisateur, copiés à l'installation, prioritaires sur la
  référence (clés absentes : valeur de référence).
- Les fichiers des modules contiennent des repères `@@cle@@` (ou `@@cle:filtre@@`), remplacés par `theme.py`
  au moment de l'installation de chaque module (sur la copie installée, jamais dans le dépôt). Les générateurs
  Python (`generer.py`) importent `theme.py` directement.
- Filtres : `rgb` (`236,95,88`), `rgbe` (`236, 95, 88`), `qml` (`236 / 255, …` pour `Qt.rgba`), `fonce`
  (× 0,8, boutons appuyés), `verre` (matière → `true` / `false`), `floue` (verres ou aquarelle → `true`) ; enchaînables : `@@rouge:fonce:rgbe@@`.
- Un changement de valeur prend effet en réinstallant les modules concernés (`./install.sh`).
- **Matière** (section `matiere`, une seule pour toutes les interfaces) : `opaque`, `transparent`, `verre`
  (flou de ce qui est derrière, demandé à KWin par la fenêtre) ou `aquarelle` (fond d'écran flouté) ;
  `matiere_opacite`, `matiere_flou`, `matiere_saturation`. `verre_degrade` : verre dont la teinte fond de
  `matiere_opacite_haut` (0,75) à `matiere_opacite_bas` (0,25) ; les textes de l'îlot, de Spotlight et du
  presse-papiers (`qml/Texte.qml`) y prennent un fin contour sombre et le gris doux est éclairci, pour rester
  lisibles au-dessus d'une fenêtre claire. `qml/Matiere.qml` dessine ce fond pour une surface
  arrondie : les modules qui l'utilisent le copient dans leurs fichiers QML puis le rendent avec `theme.py`.
  En aquarelle, `qml/fond-ecran.sh <écran>` donne le fond du bureau de l'écran de Plasma indiqué (activité en
  cours) ; `Matiere.qml` lui passe sa propriété `ecran` (`Plasmoid.containment.screen` dans le dock et le lanceur).
- **Ressort** : `qml/Ressort.qml`, mouvement commun (`cible` → `valeur`), copié comme `Matiere.qml` par les
  modules qui l'utilisent (`entraille-ilot`, `entraille-dock`, `entraille-lanceur`, `entraille-verrouillage`, `entraille-deconnexion`). Il garde sa vitesse quand la cible change en route, ne tourne
  que pendant le mouvement et saute à la cible si les animations de KDE sont coupées. Réglages : `reponse` (ms),
  `amortissement` (1 = sans rebond), `seuil`. Banc d'essai : `qml-qt6 banc/ressort.qml` (clic ou Espace),
  mesures avec `-- auto`.
- **Règle d'animation** (tout Entraille) :
  - position, taille, zoom, arrondi : `Ressort` ; rebond (0,72) seulement pour les grandes formes qui s'ouvrent
    (apparition du dock : 0,42, course trop courte pour que 0,72 se voie) ;
  - opacité, couleur, flou : fondu court ;
  - fermeture : jamais de rebond ;
  - animations de KDE coupées : les ressorts sautent à leur cible ;
  - îlot, volontairement plus élastique (demande de Dorian) : 0,45 vers la barre étendue, 0,5 à 0,6 déplié, 0,35 à 0,42 au survol et au clic,
    le tout réglé par `elasticite_pilule` (`Style.rebond()`) ;
    rangement environ deux fois plus rapide que le déploiement ;
  - exceptions : étirement des fenêtres (courbe fixe), génie de KWin,
    séquences fixes (secousse, clignotement), zoom du dock (déjà sur un ressort amorti).
- `variables.toml` (racine du dépôt) reste l'inventaire des valeurs et de leurs usages.

```
theme.py valeur rouge:rgb     # 236,95,88
theme.py rendre <dossier>     # remplace les @@…@@ sur place
```

## Installation
```
./install.sh     # copie theme.json dans ~/.config/entraille/ (garde un fichier existant)
./uninstall.sh   # retire ~/.config/entraille/theme.json
```
- Sans `sudo`. Dépendance : `python3`.
- Requis par : entraille-couleurs, entraille-fenetres, entraille-decoration, entraille-plasma,
  entraille-kvantum, entraille-gtk, entraille-firefox, entraille-animations, entraille-ilot, entraille-dock,
  entraille-lanceur, entraille-deconnexion, entraille-chargement, entraille-konsole, entraille-connexion, entraille-demarrage, entraille-editeur, entraille-configuration, entraille-discover, entraille-moniteur, entraille-consoles (ils lisent `theme.py` dans ce dossier ; sans `~/.config/entraille/theme.json`, ils
  prennent les valeurs de référence).

## Fichiers touchés
- `~/.config/entraille/theme.json` (ajouté)
