# Paramètres du thème Entraille — audit (2026-12-20)

Tous les réglages qui peuvent devenir des paramètres de la future app de réglage du thème, rangés par
onglet selon leur provenance : **Général**, **Pilule** (entraille-ilot), **Dock** (entraille-dock),
**Spotlight** (entraille-lanceur).

**Légende**
- **TJ** : déjà dans `modules/gui/entraille-variables/theme.json`. Les autres valeurs sont encore en dur dans
  le fichier indiqué.
- **Contrôle** proposé :
  - `couleur` : sélecteur de couleur ;
  - `curseur` : curseur numérique (bornes conseillées) ;
  - `inter` : interrupteur ;
  - `liste` : choix dans une liste ;
  - `texte` : champ de texte ;
  - `éditeur` : liste modifiable.
- **Application** :
  - `R` : réinstallation du module (`install.sh`) ;
  - `P` : redémarrage de Plasma ;
  - `K` : `kwinrc` lu à chaud ;
  - `C` : recompilation (`sudo`).
- **★** : réglages à proposer en priorité, les plus visibles.

Les valeurs « à trancher » de l'audit des variables sont des paramètres séparés, à garder ou à lier :
- `fond_ilot` et `fond_fenetre` ;
- `texte` et `texte_ilot` ;
- `orange` et `orange_ilot` ;
- les durées propres au dock et au lanceur.

---

## Onglet Général

### Ombre (commune à toutes les interfaces)
| Paramètre | Valeur | Contrôle | Source | TJ | Appl. |
|---|---|---|---|---|---|
| ★ Ombres | activées | inter | `ombre` (désactivées : taille, opacité, décalage à 0) | oui | C |
| ★ Taille de l'ombre | 24 px | curseur 0–48 | `ombre_taille` (fenêtres ; popups ¾, dock ½, pilule 1/10–3/10, menus Qt 25 %) | oui | C |
| ★ Opacité de l'ombre | 0,5 | curseur 0–1 | `ombre_opacite` | oui | C |
| Décalage de l'ombre | 4 px | curseur 0–12 | `ombre_decalage` (décoration native, Spotlight, dock, pilule) | oui | C |

### Matière (commune à toutes les interfaces)
| Paramètre | Valeur | Contrôle | Source | TJ | Appl. |
|---|---|---|---|---|---|
| ★ Matière | opaque | liste (opaque, transparent, verre, verre_degrade, aquarelle) | `matiere` (pilule, dock, Spotlight, popups Plasma ; popups : aquarelle → verre) | oui | R+P |
| Opacité de la teinte | 0,6 | curseur 0–1 | `matiere_opacite` (sauf verre dégradé) | oui | R+P |
| ★ Teinte en haut (verre dégradé) | 0,75 | curseur 0–1 | `matiere_opacite_haut` | oui | R+P |
| ★ Teinte en bas (verre dégradé) | 0,25 | curseur 0–1 | `matiere_opacite_bas` | oui | R+P |
| Intensité du flou | 3 | curseur 1–15 | `matiere_flou` (KWin `[Effect-blur] BlurStrength` ; aquarelle × 8 px) | oui | R+P |
| Saturation ajoutée | 0,3 | curseur 0–1 | `matiere_saturation` | oui | R+P |

### Couleurs du thème (KDE, Qt, GTK, fenêtres)
| Paramètre | Valeur | Contrôle | Source | TJ | Appl. |
|---|---|---|---|---|---|
| ★ Fond des fenêtres | #1c1c1c | couleur | couleurs, gtk, kvantum, plasma, fenêtres, décoration, lanceur | oui | R+C |
| ★ Fond de la barre de titre / en-têtes | #202020 | couleur | couleurs, gtk, fenêtres, décoration | oui | R+C |
| Fond des contenus (listes, champs) | #141414 | couleur | couleurs, gtk4, kvantum | oui | R |
| Fond des dialogues, popovers, infobulles | #242424 | couleur | gtk4, kvantum, couleurs | oui | R |
| Fond complémentaire (panneaux KDE) | 16,16,16 | couleur | `Entraille.colors` | oui | R |
| Fond des boutons Qt | 46,46,46 / alterné 52 | couleur | `Entraille.colors`, `kvconfig` (`button.color` #343434) | oui | R |
| ★ Texte | #e6e6e6 | couleur | partout (sauf îlot) | oui | R |
| Texte secondaire | #8c8c8c | couleur | couleurs, dock, lanceur | oui | R |
| Texte inactif / désactivé (Qt) | #cfcfcf / #6e6e6e | couleur | `kvconfig` | oui | R |
| ★ Accent (liens, focus) | #c8c8c8 | couleur | gtk4, kvantum, couleurs | oui | R |
| ★ Sélection | #585858 (texte blanc) | couleur | gtk4, kvantum, couleurs, lanceur | oui | R |
| Erreur / avertissement / succès | #e06c6c / #deb464 / #82be82 | couleur ×3 | couleurs, gtk4 | oui | R |
| Fond destructif GTK | #b8524c | couleur | `entraille-gtk4.css` | oui | R |
| Accent du système (KDE) | supprimé (gris neutre) | inter « suivre le fond d'écran » | `entraille-couleurs/install.sh` | non | R |

### Fenêtres (décoration native et Aurorae)
| Paramètre | Valeur | Contrôle | Source | TJ | Appl. |
|---|---|---|---|---|---|
| ★ Rayon des coins des fenêtres | 10 px | curseur 0–20 | décoration, fenêtres | oui | C / R |
| Hauteur de la barre de titre | 28 px | curseur 22–40 | `entraille.cpp` `HAUTEUR` | oui | C |
| ★ Diamètre des boutons fermer / réduire / agrandir | 14 px | curseur 10–20 | décoration, `Entraillerc` | oui | C / R |
| Écart entre boutons, marge du bord | 8 / 12 px | curseur | `entraille.cpp`, `Entraillerc` | oui | C / R |
| Côté des boutons | droite (IAX) | liste gauche / droite, ordre | `entraille-fenetres/install.sh` | non | R |
| ★ Couleurs des boutons | rouge #ec5f58, orange #ecaa3c, vert #58be5a | couleur ×3 | décoration, fenêtres, gtk, firefox, dock, lanceur | oui | R+C |
| Boutons de fenêtre inactive / désactivés | #3a3a3a / #2e2e2e | couleur | idem | oui | R+C |
| Symbole au survol | #321e1c | couleur | idem | oui | R+C |
| Reflet du haut de la barre (active / inactive) | #2e2e2e / #262626 | couleur | décoration, fenêtres | oui | R+C |
| Contour fin (active / inactive) | #0a0a0a / #0c0c0c, 1 px | couleur, curseur | décoration, fenêtres | oui (couleurs) | R+C |
| Séparation barre / contenu | 18,18,18 | couleur | `entraille.cpp` | oui | C |
| Texte du titre (active / inactive) | #dcdcdc / #787878 | couleur | décoration, `Entraillerc` | oui | R+C |
| Alignement du titre | centré | liste | `Entraillerc` | oui | R |
| Ombre d'une fenêtre inactive | 0,55 × opacité commune | curseur 0–1 | `ombre_inactive` (décoration, Aurorae) | oui | C / R |
| Zone de redimensionnement invisible | 5 px | curseur | `entraille.cpp` `POIGNEE` | oui | C |
| Moteur de décoration | native (C++) ou Aurorae | liste | entraille-decoration / entraille-fenetres | non | R |

### Menus, popups, panneaux (thème Plasma)
| Paramètre | Valeur | Contrôle | Source | TJ | Appl. |
|---|---|---|---|---|---|
| ★ Rayon des menus et popups | 10 px | curseur | plasma, gtk3, kvantum (menu), dock | oui | R |
| Rayon des infobulles et petits éléments | 6 px | curseur | plasma, gtk, kvantum | oui | R |
| Opacité des popups (matière opaque) | 0,97 | curseur 0,8–1 | `entraille-plasma/generer.py` | oui | R |
| Contour blanc des popups | 8 % | curseur | plasma, îlot, dock | oui | R |
| Ombre des popups | ombre commune : ¾ de la taille, sans décalage | — | `entraille-plasma/generer.py` | oui | R |
| Flou derrière les popups | suit la matière (verre, aquarelle) | — | `Entraille/plasmarc` (`@@matiere:floue@@`) | oui | R |

### Applications Qt (Kvantum)
| Paramètre | Valeur | Contrôle | Source | TJ | Appl. |
|---|---|---|---|---|---|
| Rayon des boutons, champs, onglets | 6 px | curseur | `kvantum/generer.py` | oui | R |
| Gris des boutons (repos, survol, appui, coché) | 52 / 62 / 78 / 88 | curseur ×4 | `kvantum/generer.py` `CADRES` | oui | R |
| Contour des boutons (opacité) | 7 à 10 % | curseur | idem | oui | R |
| Contour d'un champ actif | 35 % | curseur | idem | oui | R |
| Barre de défilement : largeur, opacité | 10 px, 22 % (38 / 52 % survol / appui) | curseur | `kvconfig`, `generer.py` | oui | R |
| Curseurs (sliders) : épaisseur, poignée | 4 px, 16 px | curseur | `kvconfig` | oui | R |
| Taille des icônes (petites, grandes, boutons) | 16 / 32 / 16 | liste | `kvconfig` | oui | R |
| Espacements et marges des mises en page | 6 / 6 px | curseur | `kvconfig` | oui | R |
| Ombre des menus / infobulles | ombre commune : 25 % / 17 % de la taille | — | `kvconfig` (`@@ombre_taille:p25@@`) | oui | R |
| Gris des symboles (flèches, coches) | 200 (désactivé 90) | curseur | `kvantum/generer.py` | oui | R |

### GTK et Firefox
| Paramètre | Valeur | Contrôle | Source | TJ | Appl. |
|---|---|---|---|---|---|
| Diamètre et écart des boutons de barre de titre GTK | 16 px, 3 px | curseur | `entraille-gtk*.css` | oui | R |
| Fond des cartes GTK | blanc 4 % | curseur | `entraille-gtk4.css` | oui | R |
| Fonds de la barre latérale GTK | #181818 / #161616 | couleur | `entraille-gtk4.css` | oui | R |
| Boutons ronds dans Firefox | activé | inter | entraille-firefox | non | R |
| Barre de titre native dans Rider | activée | inter | entraille-rider | non | R |

### Animations des fenêtres
| Paramètre | Valeur | Contrôle | Source | TJ | Appl. |
|---|---|---|---|---|---|
| ★ Durée d'ouverture / de fermeture | 250 / 180 ms | curseur 0–600 | `entraille_ouverture` | oui | K |
| Échelle de départ (ouverture) / d'arrivée (fermeture) | 0,90 / 0,94 | curseur 0,5–1 | idem | oui | K |
| ★ Durée de l'agrandissement (fenêtres) | 400 ms | curseur 100–800 | `entraille_agrandir` | oui | K |
| Courbe de l'agrandissement | InOutCubic | liste (QEasingCurve) | idem | oui | K |
| Durée de l'effet génie (réduction) | 450 ms | curseur | `entraille-animations/install.sh` | oui | K |
| Effets KDE remplacés (scale, glide, fade, squash, maximize) | désactivés | inter par effet | idem | non | K |

### Curseur et disposition
| Paramètre | Valeur | Contrôle | Source | TJ | Appl. |
|---|---|---|---|---|---|
| Thème de curseur | MacTahoe-cursors | liste (thèmes installés) | `entraille-curseur/install.sh` | oui | R |
| Taille du curseur | réglage KDE | curseur | (KDE) | non | — |
| Hauteur de la barre du haut | 1,6 × gridUnit | curseur | `disposition.js` | non | R |
| Dock flottant, masquage | flottant, jamais masqué | inter, liste | `disposition.js` | non | R |

---

## Onglet Pilule (entraille-ilot)

### Forme et apparence
| Paramètre | Valeur | Contrôle | Source | TJ | Appl. |
|---|---|---|---|---|---|
| ★ Largeur de l'îlot (pilule, déplié, hub) | 440 px | curseur 320–600 | `main.qml` `largeurIlot` | oui | R+P |
| Hauteur de la pilule | 36 px | curseur 24–44 | `main.qml` `hauteurPilule` | oui | R+P |
| Écart avec le haut de l'écran | 5 px | curseur 0–12 | `main.qml` `ecartHaut` | oui | R+P |
| ★ Pilule collée au bord (encoche) | non | inter | `Style.ilotColle` | oui | R+P |
| Rayon des raccords de l'encoche | 10 px | curseur | `Style.oreilleEncoche` | oui | R+P |
| ★ Couleur de fond (pilule, barre, déplié) | #000000 | couleur | `Style.fond` (partagée avec le dock) | oui | R+P |
| Rayon de l'îlot déplié | 28 px | curseur | `Style.rayonIlot` | oui | R+P |
| Ombre de la pilule | ombre commune : portée 1/10 (repliée) / 3/10 (dépliée), décalage ¼ / ½ | — | `main.qml`, `barre.frag` | oui | R+P |
| Étirement de la bulle survolée (×1,04 = 14 px) | ×1,04 | curseur 1–1,1 | `main.qml` `bousculade` | oui | R+P |
| ★ Élasticité des bulles (0 aucun rebond, 0,5 d'origine) | 0,5 | curseur 0–1 | `Style.qml` `rebond()` | oui | R+P |
| Marges intérieures (pilule / déplié) | 16 / 22 px | curseur | `main.qml` | oui | R+P |

### Couleurs et styles
| Paramètre | Valeur | Contrôle | Source | TJ | Appl. |
|---|---|---|---|---|---|
| Texte / texte doux | #f0f0f0 / #9a9a9a | couleur | `Style.qml` | oui | R+P |
| Encre (icône sur fond clair) | #3a3a3c | couleur | `Style.qml` | oui | R+P |
| ★ Teintes des contrôles (bleu, orange, jaune, violet, vert, rouge) | #0a84ff, #ff9f0a, #ffd60a, #5e5ce6… | couleur ×6 | `Style.qml` | oui | R+P |
| Gris translucides (survol, tuile, contrôle…) | 10 / 12 / 18 / 20 / 28 % | curseur | `Style.qml` | oui | R+P |
| Remplissage des grands curseurs | blanc 92 % | curseur | `Style.qml` | oui | R+P |
| Tailles de texte (légende, corps, titre, heure) | 11 / 13 / 15 / 38 px | curseur | `Style.qml` | oui | R+P |
| Rayons (tuile, ligne, bouton) | 20 / 12 / 8 px | curseur | `Style.qml` | oui | R+P |
| Boutons ronds (petit, moyen, grand), icône | 28 / 36 / 46, 18 px | curseur | `Style.qml` | oui | R+P |

### Mouvement
| Paramètre | Valeur | Contrôle | Source | TJ | Appl. |
|---|---|---|---|---|---|
| ★ Durée du ressort (dépliage, pages) | 420 ms | curseur | `Style.ressort` | oui | R+P |
| Durées rapide / fondu | 150 / 260 ms | curseur | `Style.qml` | oui | R+P |
| Délai avant repli (souris sortie) | 300 ms | curseur 100–1500 | `main.qml` `delaiFermeture` | oui | R+P |
| Délai avant fermeture du hub | 1200 ms | curseur | `main.qml` `delaiFermetureHub` | oui | R+P |
| Glissement des pages | 48 px | curseur | `main.qml` `glissement` | oui | R+P |

### Comportement
| Paramètre | Valeur | Contrôle | Source | TJ | Appl. |
|---|---|---|---|---|---|
| ★ Barre étendue quand une fenêtre est agrandie | activée | inter | `main.qml` (B5) | oui | R+P |
| Affichage du volume / de la luminosité dans la pilule | 1600 ms | curseur, inter | `dureeActivite` | oui | R+P |
| Chargeur branché / débranché | 2500 ms | curseur, inter | `dureeBatterie` | oui | R+P |
| Batterie faible : seuils, durée | 20 / 10 / 5 %, 4000 ms | éditeur, curseur | `seuilsFaible`, `dureeFaible` | oui | R+P |
| ★ Notifications dans la pilule : durée | 5000 ms (critique 10 s) | curseur, inter | `dureeNotif` | oui | R+P |
| Hauteur d'une notification | 88 px | curseur | `hauteurNotif` | oui | R+P |
| Position des notifications KDE | en haut au centre | liste | `install.sh` (`plasmanotifyrc`) | oui | R |
| ★ Bouton musique dans la pilule | affiché | inter | `main.qml` | oui | R+P |
| ★ Ranger la pilule en plein écran (`ranger_plein_ecran`) | activé | inter | `main.qml` | oui | R+P |
| ★ Pilule sur plusieurs écrans (`ilot_ecrans`) | principal | liste (principal, tous, curseur) | `ecrans.js`, `main.qml`, script KWin `entraille_ilot_ecran` | oui | R+P |
| Format de la date (pilule / déplié) | « ddd d MMM » / « dddd d MMMM » | texte | `main.qml` | oui | R+P |
| Lignes visibles des listes (Wi-Fi, Bluetooth, audio) | 6 | curseur | `lignesMax` | oui | R+P |
| Icônes des applis en arrière-plan | affichées | inter | `main.qml` | oui | R+P |
| ★ Quotas Claude dans l'îlot déplié (`quotas_claude`) | activé | inter | `Quotas.qml` | oui | R+P |
| ★ Étagère de fichiers (`etagere_ilot`) | activée | inter | `main.qml`, `PageEtagere.qml` | oui | R+P |
| Bouton « Copier » sur les codes reçus (`codes_notif`) | activé | inter | `main.qml` `chercherCode` | oui | R+P |
| Accent tiré du fond d'écran (`accent_fond_ecran`) | coupé | inter | `main.qml`, `Style.qml` | oui | R+P |
| Onde sonore (`onde_sonore`) | coupée | inter | `Onde.qml` | oui | R+P |
| Widgets KDE pris en charge (presse-papiers, clé USB…) | liste fixe | éditeur | `widgetUtile` | non | R+P |

### Hub de réglages
| Paramètre | Valeur | Contrôle | Source | TJ | Appl. |
|---|---|---|---|---|---|
| ★ Tuiles affichées et ordre | connexions, écrans, réglages, Ne pas déranger, luminosité, volume | éditeur | grille de `main.qml` | non | R+P |
| Colonnes de la grille, écart | 5, 12 px | curseur | `main.qml` `cote`, `ecart` | écart oui, colonnes non | R+P |
| Ronds des connexions affichés | Wi-Fi, Bluetooth, avion, économie | éditeur | `main.qml` | non | R+P |
| Taille des icônes des grands curseurs | 0,495 × case | curseur | `CurseurVertical.qml` | oui | R+P |

---

## Onglet Dock (entraille-dock)

| Paramètre | Valeur | Contrôle | Source | TJ | Appl. |
|---|---|---|---|---|---|
| ★ Taille du dock (`taille_dock` : icônes, écart, marge, arrondi, point) | 100 % | curseur 60–150 | `main.qml`, `install.sh` (hauteur du panneau) | oui | R+P |
| ★ Zoom au survol (taille max / repos) | 1,7 | curseur 1–2,5 | `config/main.xml` `zoom` | oui (écrit dans la config du dock) | à chaud |
| ★ Dock sur plusieurs écrans (`dock_ecrans`) | principal | liste (principal, tous) | `ecrans.js` | oui | R+P |
| ★ Étendue de la vague de zoom | 1,7 icône | curseur 0,5–3 | `largeurVague` | oui | R+P |
| Temps de suivi du zoom / montée-descente | 0,12 s / 0,18 s | curseur | `tempsSuivi`, `tempsApparition` | oui | R+P |
| Glissement lors d'un déplacement | 0,14 s | curseur | `tempsOrdre` | oui | R+P |
| Marge fond ↔ icônes, écart entre icônes, marge basse | 6 / 6 / 6 px | curseur ×3 | `pad`, `ecart`, `marge` | oui | R+P |
| ★ Rayon du fond | 10 px | curseur | `rayon` | oui (`rayon_popup`) | R+P |
| ★ Couleur de fond | #000000 | couleur | partagée avec la pilule | oui (`fond_ilot`) | R+P |
| Contour du fond | blanc 8 % | curseur | partagé | oui | R+P |
| Ombre du fond et des aperçus | ombre commune : ½ taille et décalage ; fond : `Matiere.qml` (`ombre.frag`, hors de la forme) ; aperçus : 4 couches (opacité × 0,2 → × 0,05) | — | `main.qml` | oui | R+P |
| Nom de l'appli au survol | affiché, 24 px réservés | inter | `hauteurEtiquette` | oui | R+P |
| Point des applis ouvertes (actif / inactif) | #e6e6e6 / #8c8c8c | couleur | `main.qml` | oui | R+P |
| ★ Aperçus des fenêtres au survol | activés, après 450 ms | inter, curseur | `delaiApercu` | oui | R+P |
| Taille d'un aperçu | 220 × 138 px | curseur ×2 | `largeurApercu`, `hauteurApercu` | oui | R+P |
| Rayon des aperçus | 8 px | curseur | `rayonApercu` | oui | R+P |
| Animation des aperçus (entrée, sortie, décalage) | 340 / 170 / 40 ms | curseur ×3 | `main.qml` | oui | R+P |
| Bouton fermer de l'aperçu | 22 px, rouge | curseur | `main.qml` | rouge oui | R+P |
| Applis épinglées | liste | éditeur | `config/main.xml` `launchers` | non (config Plasma) | à chaud |
| Le génie vise l'icône du dock | activé | inter | dock + animations | oui | R |

---

## Onglet Spotlight (entraille-lanceur)

| Paramètre | Valeur | Contrôle | Source | TJ | Appl. |
|---|---|---|---|---|---|
| ★ Largeur de la palette | 640 px | curseur 480–900 | `largeur` | oui | R+P |
| ★ Position verticale | 16 % du haut | curseur 0–0,5 | `hauteurRelative` | oui | R+P |
| Rayon de la palette | 16 px | curseur | `rayon` | oui | R+P |
| Marge intérieure | 14 px | curseur | `marge` | oui | R+P |
| Fond | #1c1c1c à 95,7 % | couleur, curseur | `fond` | oui | R+P |
| ★ Voile derrière la palette | noir 25 % | curseur 0–0,6 | `main.qml` | oui | R+P |
| Contour / sélection | blanc 7 % / 8 % | curseur | `trait`, `selection` | oui | R+P |
| ★ Durée du fondu (ouverture / fermeture) | 140 ms | curseur | `fondu` | oui | R+P |
| Hauteur max des résultats | 55 % de l'écran | curseur | `main.qml` | oui | R+P |
| Tailles de texte (champ, résultats, détails) | 18 / 14 / 11–12 px | curseur | `main.qml` | champ et résultats oui, détails non | R+P |
| ★ Sources et mots-clés (Applis, Fichiers, Calcul…) | 10 sources | éditeur (activer, mots-clés) | `sources` | activation oui, mots-clés non | R+P |
| Types de fichiers (PDF, PNG, JPG, Documents) | 4 types | éditeur | `types` | non | R+P |
| Commandes rapides (shutdown, restart, sleep) | 3 | éditeur | `commandes` | non | R+P |
| Boutons d'alimentation affichés | verrouiller, veille, déconnexion, redémarrer, éteindre | éditeur | `alimentation` | oui (affichage) | R+P |
| Heure dans la palette | affichée | inter | `main.qml` | oui | R+P |
| Icône dans la barre du haut | cachée par l'îlot | inter | `config/main.xml` `iconeCachee` | non (config Plasma) | à chaud |
| Raccourci d'ouverture | touche Windows | liste | (KDE, raccourci global) | non | — |

---

### Alt+Tab (entraille-alt-tab)
| Paramètre | Valeur | Contrôle | Source | TJ | Appl. |
|---|---|---|---|---|---|
| Largeur des miniatures (`largeur_alt_tab`) | 220 px | curseur | `main.qml` | oui | R |

Le presse-papiers (`entraille-presse-papiers`) n'a pas de réglage propre : il suit la palette de Spotlight.

## Pistes pour l'app de réglage
- **Ce qui peut être réglé sans réinstallation**
  - Les clés KWin (animations) et la configuration Plasma des widgets : zoom et épinglés du dock, icône du
    lanceur.
  - Pour l'îlot, le dock et le lanceur, faire passer les valeurs ci-dessus par `Plasmoid.configuration`
    (`config/main.xml`) permettrait un réglage en direct, sans redémarrer Plasma.
- **Ce qui demande de reconstruire** : les fichiers générés (Plasma, Kvantum, Aurorae, couleurs, GTK) et la
  décoration native (`sudo`). L'app relancera l'`install.sh` du module concerné.
- **Déplacements à prévoir** : les valeurs encore en dur (colonne TJ = non) iront dans `theme.json` au fur et à
  mesure que l'app les expose. Les listes (sources, tuiles, commandes) iront plutôt dans un fichier de
  configuration à part que dans `theme.json`.
