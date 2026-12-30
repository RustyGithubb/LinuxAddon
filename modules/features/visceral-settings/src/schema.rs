//! Description des réglages du thème Entraille (PARAMETRES.md, racine du dépôt) : un onglet = une
//! liste de sections, une section = une liste de réglages. Les onglets ne codent aucun réglage en
//! dur : ils parcourent ce schéma.

use crate::app::Tab;

/// Contrôle d'un réglage.
#[derive(Clone, Copy)]
pub enum Ctrl {
    Color,
    /// Curseur : bornes, pas, unité, décimales.
    Slider {
        min: f64,
        max: f64,
        step: f64,
        unit: &'static str,
        decimals: usize,
    },
    Toggle,
    Choice(&'static [&'static str]),
    Text,
}

/// Ce qu'il faut pour qu'un changement s'applique.
#[derive(Clone, Copy, PartialEq, Eq)]
pub enum Apply {
    /// Réinstallation du module.
    Reinstall,
    /// Réinstallation et redémarrage de Plasma.
    Plasma,
    /// Clés KWin lues à chaud.
    Kwin,
    /// Recompilation (sudo).
    Compile,
}

impl Apply {
    pub fn label(self) -> &'static str {
        match self {
            Apply::Reinstall => t!("Réinstallation", "Reinstall"),
            Apply::Plasma => t!("Réinstallation, redémarre Plasma", "Reinstall, restarts Plasma"),
            Apply::Kwin => t!("Direct", "Live"),
            Apply::Compile => t!("Recompilation, sudo", "Rebuild, sudo"),
        }
    }
}

pub struct Param {
    /// Clé de theme.json ; `None` : valeur encore en dur dans un module (pas encore migrée).
    pub key: Option<&'static str>,
    pub label: &'static str,
    pub hint: &'static str,
    pub ctrl: Ctrl,
    pub apply: Apply,
    /// Modules à réinstaller quand la valeur change.
    pub modules: &'static [&'static str],
    /// Valeur affichée tant que le réglage n'est pas migré.
    pub fixed: &'static str,
}

pub struct Section {
    pub title: &'static str,
    pub params: &'static [Param],
}

const fn p(key: &'static str, label: &'static str, hint: &'static str, ctrl: Ctrl, apply: Apply, modules: &'static [&'static str]) -> Param {
    Param { key: Some(key), label, hint, ctrl, apply, modules, fixed: "" }
}

/// Réglage pas encore migré dans theme.json (valeur affichée, grisée).
const fn fixe(label: &'static str, hint: &'static str, fixed: &'static str, ctrl: Ctrl, apply: Apply) -> Param {
    Param { key: None, label, hint, ctrl, apply, modules: &[], fixed }
}

const fn px(min: f64, max: f64) -> Ctrl {
    Ctrl::Slider { min, max, step: 1.0, unit: " px", decimals: 0 }
}
const fn ms(min: f64, max: f64) -> Ctrl {
    Ctrl::Slider { min, max, step: 10.0, unit: " ms", decimals: 0 }
}
const fn ratio(min: f64, max: f64) -> Ctrl {
    Ctrl::Slider { min, max, step: 0.01, unit: "", decimals: 2 }
}

use Apply::*;
use Ctrl::{Color, Toggle};

// Modules par famille de fichiers.
const COULEURS_QT_GTK: &[&str] = &["entraille-couleurs", "entraille-kvantum", "entraille-configuration", "entraille-discover", "entraille-moniteur", "entraille-gtk"];
const FENETRES: &[&str] = &["entraille-decoration", "entraille-fenetres"];
const BOUTONS: &[&str] = &[
    "entraille-decoration",
    "entraille-fenetres",
    "entraille-gtk",
    "entraille-firefox",
    "entraille-dock",
    "entraille-lanceur",
    "entraille-verrouillage",
    "entraille-deconnexion",
    "entraille-ilot",
    "entraille-konsole",
    "entraille-editeur",
    "entraille-configuration",
    "entraille-discover",
    "entraille-moniteur",
];
const ANIMATIONS: &[&str] = &["entraille-animations"];
// Ombre commune (section « ombre » de theme.json).
const OMBRE: &[&str] = &[
    "entraille-decoration",
    "entraille-fenetres",
    "entraille-plasma",
    "entraille-kvantum",
    "entraille-configuration",
    "entraille-discover",
    "entraille-moniteur",
    "entraille-lanceur",
    "entraille-dock",
    "entraille-ilot",
    "entraille-presse-papiers",
];
const OMBRE_DECALAGE: &[&str] = &["entraille-decoration", "entraille-lanceur", "entraille-dock", "entraille-ilot", "entraille-presse-papiers"];

const GENERAL: &[Section] = &[
    Section {
        title: "Partagés",
        params: &[
            p(
                "fond_fenetre",
                "Fond des fenêtres",
                "Applis, panneaux, popups",
                Color,
                Compile,
                &[
                    "entraille-couleurs",
                    "entraille-kvantum",
                    "entraille-configuration",
                    "entraille-discover",
                    "entraille-moniteur",
                    "entraille-gtk",
                    "entraille-plasma",
                    "entraille-decoration",
                    "entraille-fenetres",
                    "entraille-editeur",
                ],
            ),
            p(
                "texte",
                "Texte",
                "Applis, dock, verrouillage",
                Color,
                Reinstall,
                &[
                    "entraille-couleurs",
                    "entraille-kvantum",
                    "entraille-configuration",
                    "entraille-discover",
                    "entraille-moniteur",
                    "entraille-gtk",
                    "entraille-dock",
                    "entraille-verrouillage",
                    "entraille-konsole",
                    "entraille-editeur",
                ],
            ),
            p("texte_discret", "Texte secondaire", "Applis, points du dock", Color, Reinstall, &["entraille-couleurs", "entraille-dock", "entraille-konsole", "entraille-editeur"]),
            p(
                "selection",
                "Sélection",
                "Applis, Spotlight",
                Color,
                Reinstall,
                &["entraille-couleurs", "entraille-kvantum", "entraille-configuration", "entraille-discover", "entraille-moniteur", "entraille-gtk", "entraille-lanceur", "entraille-presse-papiers", "entraille-editeur"],
            ),
            p(
                "fond_ilot",
                "Fond de la pilule et du dock",
                "Pilule, barre, déplié, dock, Spotlight, verrouillage, déconnexion",
                Color,
                Plasma,
                &["entraille-ilot", "entraille-dock", "entraille-lanceur", "entraille-verrouillage", "entraille-presse-papiers", "entraille-alt-tab", "entraille-deconnexion"],
            ),
            p(
                "rouge",
                "Rouge (bouton fermer)",
                "Fenêtres, GTK, Firefox, pilule, dock, Spotlight, verrouillage, déconnexion",
                Color,
                Compile,
                &[
                    "entraille-decoration",
                    "entraille-fenetres",
                    "entraille-gtk",
                    "entraille-firefox",
                    "entraille-dock",
                    "entraille-lanceur",
                    "entraille-ilot",
                    "entraille-verrouillage",
                    "entraille-deconnexion",
                    "entraille-alt-tab",
                    "entraille-konsole",
                    "entraille-editeur",
                    "entraille-configuration",
                    "entraille-discover",
                    "entraille-moniteur",
                ],
            ),
            p("orange", "Orange (bouton réduire)", "Fenêtres, GTK, Firefox, Spotlight, verrouillage, déconnexion", Color, Compile, BOUTONS),
            p(
                "vert",
                "Vert (bouton agrandir)",
                "Fenêtres, GTK, Firefox, pilule, Spotlight, verrouillage",
                Color,
                Compile,
                &[
                    "entraille-decoration",
                    "entraille-fenetres",
                    "entraille-gtk",
                    "entraille-firefox",
                    "entraille-dock",
                    "entraille-lanceur",
                    "entraille-ilot",
                    "entraille-verrouillage",
                    "entraille-konsole",
                    "entraille-editeur",
                    "entraille-configuration",
                    "entraille-discover",
                    "entraille-moniteur",
                ],
            ),
            p("glyphe", "Symbole des boutons ronds", "Croix, tiret au survol ; texte des boutons de Spotlight", Color, Compile, BOUTONS),
            p(
                "contour_alpha",
                "Contour blanc",
                "Popups, pilule, dock, Spotlight",
                ratio(0.0, 0.3),
                Reinstall,
                &["entraille-plasma", "entraille-ilot", "entraille-dock", "entraille-lanceur", "entraille-presse-papiers", "entraille-alt-tab", "entraille-configuration", "entraille-discover", "entraille-moniteur"],
            ),
            p(
                "bord_bouton_alpha",
                "Contour des boutons ronds",
                "GTK, Firefox, dock, Spotlight, déconnexion",
                ratio(0.0, 0.6),
                Reinstall,
                &[
                    "entraille-gtk",
                    "entraille-firefox",
                    "entraille-dock",
                    "entraille-lanceur",
                    "entraille-deconnexion",
                    "entraille-ilot",
                    "entraille-konsole",
                    "entraille-configuration",
                    "entraille-discover",
                    "entraille-moniteur",
                ],
            ),
            p(
                "rayon_popup",
                "Rayon des menus et popups",
                "Plasma, GTK, Qt, fond du dock",
                px(0.0, 20.0),
                Reinstall,
                &["entraille-plasma", "entraille-gtk", "entraille-kvantum", "entraille-configuration", "entraille-discover", "entraille-moniteur", "entraille-dock"],
            ),
            p("duree_agrandir", "Agrandissement", "Fenêtres", ms(100.0, 800.0), Kwin, &["entraille-animations"]),
            p(
                "courbe_agrandir",
                "Courbe de l'agrandissement",
                "Fenêtres",
                Ctrl::Choice(&["Linear", "InOutCubic", "OutCubic", "InOutQuad", "OutQuad", "InOutSine", "OutBack"]),
                Kwin,
                &["entraille-animations"],
            ),
            // Ombre commune du thème : fenêtres, popups, menus Qt, Spotlight, dock, pilule (rapport fixe par surface).
            p("ombre", "Ombres", "Toutes les ombres du thème", Toggle, Plasma, OMBRE),
            p("ombre_taille", "Taille de l'ombre", "Fenêtres ; popups ¾, dock ½, pilule 1/10 à 3/10", px(0.0, 48.0), Plasma, OMBRE),
            p("ombre_opacite", "Opacité de l'ombre", "0 à 1", ratio(0.0, 1.0), Plasma, OMBRE),
            p("ombre_decalage", "Décalage de l'ombre", "Vers le bas (pas d'Aurorae ni de popups)", px(0.0, 12.0), Plasma, OMBRE_DECALAGE),
            p("ombre_inactive", "Ombre d'une fenêtre inactive", "Part de l'opacité", ratio(0.0, 1.0), Kwin, FENETRES),
        ],
    },
    Section {
        title: "Matière",
        params: &[
            p(
                "matiere",
                "Matière",
                "Opaque, transparent, verre (flou de ce qui est derrière), verre dégradé (plus teinté en haut), aquarelle (fond d'écran flouté)",
                Ctrl::Choice(&["opaque", "transparent", "verre", "verre_degrade", "aquarelle"]),
                Plasma,
                MATIERE,
            ),
            p(
                "matiere_opacite",
                "Opacité de la teinte",
                "Pilule, dock, Spotlight, verrouillage, déconnexion ; popups en verre ; 0 à 1 (sauf verre dégradé)",
                alpha(),
                Plasma,
                MATIERE,
            ),
            p("matiere_opacite_haut", "Teinte en haut", "Verre dégradé seulement, 0 à 1", alpha(), Plasma, MATIERE),
            p("matiere_opacite_bas", "Teinte en bas", "Verre dégradé seulement, 0 à 1", alpha(), Plasma, MATIERE),
            p(
                "matiere_flou",
                "Intensité du flou",
                "Verre (flou de KDE, toutes fenêtres) et aquarelle, 1 à 15",
                Ctrl::Slider { min: 1.0, max: 15.0, step: 1.0, unit: "", decimals: 0 },
                Plasma,
                &["entraille-verre", "entraille-ilot", "entraille-dock", "entraille-lanceur", "entraille-verrouillage", "entraille-deconnexion"],
            ),
            p("matiere_saturation", "Saturation ajoutée", "Verre et aquarelle, 0 à 1", alpha(), Plasma, MATIERE),
        ],
    },
    Section {
        title: "Couleurs du thème",
        params: &[
            p(
                "fond_barre_titre",
                "Fond de la barre de titre",
                "Barre de titre, en-têtes",
                Color,
                Compile,
                &["entraille-couleurs", "entraille-gtk", "entraille-decoration", "entraille-fenetres"],
            ),
            p(
                "fond_vue",
                "Fond des contenus",
                "Listes, champs de saisie",
                Color,
                Reinstall,
                &["entraille-couleurs", "entraille-kvantum", "entraille-configuration", "entraille-discover", "entraille-moniteur", "entraille-gtk", "entraille-konsole", "entraille-editeur"],
            ),
            p("fond_dialogue", "Fond des dialogues", "Dialogues, popovers, infobulles", Color, Reinstall, COULEURS_QT_GTK),
            p("fond_complementaire", "Fond complémentaire", "Panneaux KDE", Color, Reinstall, &["entraille-couleurs"]),
            p("fond_bouton_qt", "Fond des boutons Qt", "Repos", Color, Reinstall, &["entraille-couleurs", "entraille-editeur", "entraille-configuration", "entraille-discover", "entraille-moniteur"]),
            p("fond_bouton_qt_alt", "Fond des boutons Qt (alterné)", "Alterné, Kvantum", Color, Reinstall, &["entraille-couleurs", "entraille-kvantum", "entraille-configuration", "entraille-discover", "entraille-moniteur"]),
            p(
                "texte_inactif_qt",
                "Texte inactif (Qt)",
                "Fenêtre inactive",
                Color,
                Reinstall,
                &["entraille-kvantum", "entraille-configuration", "entraille-discover", "entraille-moniteur", "entraille-editeur", "entraille-konsole"],
            ),
            p("texte_desactive_qt", "Texte désactivé (Qt)", "Éléments grisés", Color, Reinstall, &["entraille-kvantum", "entraille-configuration", "entraille-discover", "entraille-moniteur", "entraille-editeur"]),
            p("accent", "Accent", "Liens, focus", Color, Reinstall, &["entraille-couleurs", "entraille-kvantum", "entraille-configuration", "entraille-discover", "entraille-moniteur", "entraille-gtk"]),
            p("negatif", "Erreur", "Messages d'erreur", Color, Reinstall, &["entraille-couleurs", "entraille-gtk"]),
            p("neutre", "Avertissement", "Messages d'avertissement", Color, Reinstall, &["entraille-couleurs", "entraille-gtk"]),
            p("positif", "Succès", "Messages de réussite", Color, Reinstall, &["entraille-couleurs", "entraille-gtk"]),
            p("fond_destructif_gtk", "Fond destructif GTK", "Boutons « Supprimer »", Color, Reinstall, &["entraille-gtk"]),
        ],
    },
    Section {
        title: "Fenêtres",
        params: &[
            p(
                "rayon_fenetre",
                "Rayon des coins",
                "Décoration native et Aurorae",
                px(0.0, 20.0),
                Compile,
                &["entraille-decoration", "entraille-fenetres", "entraille-configuration", "entraille-discover", "entraille-moniteur"],
            ),
            p("hauteur_barre_titre", "Hauteur de la barre de titre", "Décoration native", px(22.0, 40.0), Compile, &["entraille-decoration"]),
            p(
                "bouton_fenetre",
                "Diamètre des boutons",
                "Fermer, réduire, agrandir",
                px(10.0, 20.0),
                Compile,
                &["entraille-decoration", "entraille-fenetres", "entraille-ilot", "entraille-konsole", "entraille-configuration", "entraille-discover", "entraille-moniteur"],
            ),
            p(
                "ecart_boutons_fenetre",
                "Écart entre boutons",
                "Barre de titre",
                px(0.0, 24.0),
                Compile,
                &["entraille-decoration", "entraille-fenetres", "entraille-ilot", "entraille-konsole", "entraille-configuration", "entraille-discover", "entraille-moniteur"],
            ),
            p("marge_boutons_fenetre", "Marge du bord", "Bord → premier bouton", px(0.0, 24.0), Compile, &["entraille-decoration", "entraille-fenetres", "entraille-konsole"]),
            fixe("Côté des boutons", "Décoration native : toujours à droite", "Droite", Ctrl::Choice(&["Gauche", "Droite"]), Reinstall),
            p(
                "bouton_inactif",
                "Boutons d'une fenêtre inactive",
                "Gris",
                Color,
                Compile,
                &[
                    "entraille-decoration",
                    "entraille-fenetres",
                    "entraille-gtk",
                    "entraille-firefox",
                    "entraille-dock",
                    "entraille-lanceur",
                    "entraille-verrouillage",
                    "entraille-deconnexion",
                    "entraille-konsole",
                    "entraille-editeur",
                    "entraille-configuration",
                    "entraille-discover",
                    "entraille-moniteur",
                ],
            ),
            p("bouton_desactive", "Boutons désactivés", "Gris foncé", Color, Compile, FENETRES),
            p("reflet_actif", "Reflet (fenêtre active)", "Haut de la barre de titre", Color, Compile, FENETRES),
            p("reflet_inactif", "Reflet (fenêtre inactive)", "Haut de la barre de titre", Color, Compile, FENETRES),
            p("contour_fenetre_actif", "Contour (fenêtre active)", "Liseré de 1 px", Color, Compile, FENETRES),
            p("contour_fenetre_inactif", "Contour (fenêtre inactive)", "Liseré de 1 px", Color, Compile, FENETRES),
            p("separation_barre", "Séparation barre / contenu", "Décoration native", Color, Compile, &["entraille-decoration"]),
            p("texte_titre_actif", "Titre (fenêtre active)", "Texte de la barre de titre", Color, Compile, FENETRES),
            p("texte_titre_inactif", "Titre (fenêtre inactive)", "Texte de la barre de titre", Color, Compile, FENETRES),
            p("alignement_titre", "Alignement du titre", "Aurorae", Ctrl::Choice(&["Left", "Center", "Right"]), Reinstall, &["entraille-fenetres"]),
            p("poignee_fenetre", "Zone de redimensionnement", "Invisible, autour de la fenêtre", px(0.0, 12.0), Compile, &["entraille-decoration"]),
        ],
    },
    Section {
        title: "Menus et popups",
        params: &[
            p(
                "rayon_petit",
                "Rayon des petits éléments",
                "Infobulles, boutons, champs",
                px(0.0, 12.0),
                Reinstall,
                &["entraille-plasma", "entraille-gtk", "entraille-kvantum", "entraille-configuration", "entraille-discover", "entraille-moniteur"],
            ),
            p("opacite_popups", "Opacité des popups", "En matière opaque", ratio(0.8, 1.0), Reinstall, &["entraille-plasma"]),
        ],
    },
    Section {
        title: "Applications Qt",
        params: &[
            p(
                "gris_bouton_qt",
                "Gris des boutons : repos",
                "Niveau de gris 0–255",
                Ctrl::Slider { min: 0.0, max: 255.0, step: 1.0, unit: "", decimals: 0 },
                Reinstall,
                &["entraille-kvantum", "entraille-configuration", "entraille-discover", "entraille-moniteur"],
            ),
            p(
                "gris_bouton_survol_qt",
                "Gris des boutons : survol",
                "Niveau de gris 0–255",
                Ctrl::Slider { min: 0.0, max: 255.0, step: 1.0, unit: "", decimals: 0 },
                Reinstall,
                &["entraille-kvantum", "entraille-configuration", "entraille-discover", "entraille-moniteur"],
            ),
            p(
                "gris_bouton_appui_qt",
                "Gris des boutons : appui",
                "Niveau de gris 0–255",
                Ctrl::Slider { min: 0.0, max: 255.0, step: 1.0, unit: "", decimals: 0 },
                Reinstall,
                &["entraille-kvantum", "entraille-configuration", "entraille-discover", "entraille-moniteur"],
            ),
            p(
                "gris_bouton_coche_qt",
                "Gris des boutons : coché",
                "Niveau de gris 0–255",
                Ctrl::Slider { min: 0.0, max: 255.0, step: 1.0, unit: "", decimals: 0 },
                Reinstall,
                &["entraille-kvantum", "entraille-configuration", "entraille-discover", "entraille-moniteur"],
            ),
            p("contour_bouton_qt", "Contour des boutons", "Opacité au repos", ratio(0.0, 0.3), Reinstall, &["entraille-kvantum", "entraille-gtk", "entraille-configuration", "entraille-discover", "entraille-moniteur"]),
            p("contour_bouton_actif_qt", "Contour des boutons (appui, coché)", "Opacité", ratio(0.0, 0.3), Reinstall, &["entraille-kvantum", "entraille-configuration", "entraille-discover", "entraille-moniteur"]),
            p("contour_champ_actif_qt", "Contour d'un champ actif", "Opacité", ratio(0.0, 1.0), Reinstall, &["entraille-kvantum", "entraille-configuration", "entraille-discover", "entraille-moniteur", "entraille-plasma"]),
            p("defilement_qt", "Barre de défilement", "Largeur", px(4.0, 16.0), Reinstall, &["entraille-kvantum", "entraille-configuration", "entraille-discover", "entraille-moniteur"]),
            p("defilement_alpha", "Barre de défilement : opacité", "Repos", ratio(0.0, 1.0), Reinstall, &["entraille-kvantum", "entraille-configuration", "entraille-discover", "entraille-moniteur", "entraille-plasma"]),
            p(
                "defilement_survol_alpha",
                "Barre de défilement : survol",
                "Opacité",
                ratio(0.0, 1.0),
                Reinstall,
                &["entraille-kvantum", "entraille-configuration", "entraille-discover", "entraille-moniteur", "entraille-plasma"],
            ),
            p("defilement_appui_alpha", "Barre de défilement : appui", "Opacité", ratio(0.0, 1.0), Reinstall, &["entraille-kvantum", "entraille-configuration", "entraille-discover", "entraille-moniteur"]),
            p("curseur_qt", "Curseurs (sliders) : épaisseur", "Rail", px(2.0, 12.0), Reinstall, &["entraille-kvantum", "entraille-configuration", "entraille-discover", "entraille-moniteur", "entraille-plasma"]),
            p("poignee_curseur_qt", "Curseurs (sliders) : poignée", "Taille", px(8.0, 24.0), Reinstall, &["entraille-kvantum", "entraille-configuration", "entraille-discover", "entraille-moniteur", "entraille-plasma"]),
            p("icones_petites_qt", "Petites icônes", "Qt", px(12.0, 32.0), Reinstall, &["entraille-kvantum", "entraille-configuration", "entraille-discover", "entraille-moniteur"]),
            p("icones_grandes_qt", "Grandes icônes", "Qt", px(24.0, 64.0), Reinstall, &["entraille-kvantum", "entraille-configuration", "entraille-discover", "entraille-moniteur"]),
            p("icones_boutons_qt", "Icônes des boutons", "Qt", px(12.0, 32.0), Reinstall, &["entraille-kvantum", "entraille-configuration", "entraille-discover", "entraille-moniteur"]),
            p("espacement_qt", "Espacement des mises en page", "Qt", px(0.0, 16.0), Reinstall, &["entraille-kvantum", "entraille-configuration", "entraille-discover", "entraille-moniteur"]),
            p("marge_qt", "Marge des mises en page", "Qt", px(0.0, 16.0), Reinstall, &["entraille-kvantum", "entraille-configuration", "entraille-discover", "entraille-moniteur"]),
            p(
                "symboles_qt",
                "Gris des symboles",
                "Flèches, coches",
                Ctrl::Slider { min: 0.0, max: 255.0, step: 1.0, unit: "", decimals: 0 },
                Reinstall,
                &["entraille-kvantum", "entraille-configuration", "entraille-discover", "entraille-moniteur", "entraille-plasma"],
            ),
            p(
                "symboles_off_qt",
                "Gris des symboles désactivés",
                "Flèches, coches",
                Ctrl::Slider { min: 0.0, max: 255.0, step: 1.0, unit: "", decimals: 0 },
                Reinstall,
                &["entraille-kvantum", "entraille-configuration", "entraille-discover", "entraille-moniteur"],
            ),
        ],
    },
    Section {
        title: "GTK, Firefox, Rider",
        params: &[
            p("bouton_titre_gtk", "Boutons de barre de titre GTK", "Diamètre", px(10.0, 24.0), Reinstall, &["entraille-gtk"]),
            p("ecart_titre_gtk", "Écart des boutons GTK", "De chaque côté", px(0.0, 8.0), Reinstall, &["entraille-gtk"]),
            p("cartes_gtk", "Fond des cartes GTK", "Blanc translucide", ratio(0.0, 0.2), Reinstall, &["entraille-gtk"]),
            p("barre_laterale_gtk", "Barre latérale GTK", "Fond", Color, Reinstall, &["entraille-gtk"]),
            p("barre_laterale_gtk_2", "Barre latérale GTK (secondaire)", "Fond, fenêtre inactive", Color, Reinstall, &["entraille-gtk"]),
            fixe("Boutons ronds dans Firefox", "Module entraille-firefox", "Activé", Toggle, Reinstall),
            fixe("Barre de titre native dans Rider", "Module entraille-rider", "Activée", Toggle, Reinstall),
        ],
    },
    Section {
        title: "Animations",
        params: &[
            p("duree_ouverture", "Ouverture d'une fenêtre", "Durée", ms(0.0, 600.0), Kwin, ANIMATIONS),
            p("duree_fermeture", "Fermeture d'une fenêtre", "Durée", ms(0.0, 600.0), Kwin, ANIMATIONS),
            p("echelle_ouverture", "Taille au début de l'ouverture", "Fenêtres, écran de déconnexion", ratio(0.5, 1.0), Kwin, &["entraille-animations", "entraille-deconnexion"]),
            p("echelle_fermeture", "Taille à la fin de la fermeture", "Échelle", ratio(0.5, 1.0), Kwin, ANIMATIONS),
            p("duree_genie", "Effet génie (réduction)", "Durée", ms(100.0, 1000.0), Kwin, ANIMATIONS),
            fixe("Effets KDE remplacés", "scale, glide, fade, squash, maximize", "Désactivés", Toggle, Kwin),
        ],
    },
    Section {
        title: "Curseur et disposition",
        params: &[
            p("theme_curseur", "Thème de curseur", "Nom d'un thème installé", Ctrl::Text, Reinstall, &["entraille-curseur", "entraille-deconnexion"]),
            fixe("Hauteur de la barre du haut", "En unités de grille KDE", "1,6", ratio(1.0, 3.0), Reinstall),
            fixe("Dock flottant", "Jamais masqué", "Activé", Toggle, Reinstall),
        ],
    },
];

const ILOT: &[&str] = &["entraille-ilot"];
/// Valeurs de l'îlot reprises par l'écran de déconnexion.
const ILOT_DECONNEXION: &[&str] = &["entraille-ilot", "entraille-deconnexion"];
// Matière commune (entraille-variables/qml/Matiere.qml, copié par ces modules).
const MATIERE: &[&str] =
    &["entraille-plasma", "entraille-ilot", "entraille-dock", "entraille-lanceur", "entraille-verrouillage", "entraille-deconnexion", "entraille-presse-papiers"];
const DOCK: &[&str] = &["entraille-dock"];
/// Palettes qui reprennent l'aspect de Spotlight.
const PALETTES: &[&str] = &["entraille-lanceur", "entraille-presse-papiers"];
const PALETTES_ALT_TAB: &[&str] = &["entraille-lanceur", "entraille-presse-papiers", "entraille-alt-tab"];
const ALT_TAB: &[&str] = &["entraille-alt-tab"];
const LANCEUR: &[&str] = &["entraille-lanceur"];
const fn alpha() -> Ctrl {
    ratio(0.0, 1.0)
}

const PILULE: &[Section] = &[
    Section {
        title: "Forme et apparence",
        params: &[
            p("largeur_ilot", "Largeur de l'îlot", "Pilule, déplié, hub", px(320.0, 600.0), Plasma, ILOT),
            p("hauteur_pilule", "Hauteur de la pilule", "Repliée ; la barre étendue garde sa hauteur", px(24.0, 44.0), Plasma, ILOT),
            p("ecart_haut", "Écart avec le haut de l'écran", "Pilule détachée", px(0.0, 12.0), Plasma, ILOT),
            p("ilot_colle", "Pilule collée au bord", "Façon encoche", Toggle, Plasma, ILOT),
            p("oreille_encoche", "Raccords de l'encoche", "Rayon", px(0.0, 24.0), Plasma, ILOT),
            p("rayon_ilot", "Rayon de l'îlot déplié", "Coins", px(0.0, 40.0), Plasma, &["entraille-ilot", "entraille-plasma"]),
            p("marge_ombre", "Marge de l'ombre", "Place réservée autour de l'îlot", px(0.0, 16.0), Plasma, ILOT),
            p("elasticite_pilule", "Élasticité des bulles", "0 : aucun rebond ; 0,5 : d'origine ; 1 : très élastique", ratio(0.0, 1.0), Plasma, ILOT),
            p("zoom_pilule", "Étirement de la bulle survolée", "Échelle", ratio(1.0, 1.1), Plasma, ILOT),
            p("marge_pilule", "Marge intérieure (pilule)", "Repliée", px(8.0, 32.0), Plasma, ILOT),
            p("marge_depliee", "Marge intérieure (déplié)", "Îlot déplié, hub", px(8.0, 32.0), Plasma, ILOT_DECONNEXION),
        ],
    },
    Section {
        title: "Couleurs et styles",
        params: &[
            p(
                "texte_ilot",
                "Texte",
                "Îlot, Spotlight, déconnexion",
                Color,
                Plasma,
                &["entraille-ilot", "entraille-lanceur", "entraille-presse-papiers", "entraille-alt-tab", "entraille-deconnexion", "entraille-configuration", "entraille-discover", "entraille-moniteur"],
            ),
            p(
                "texte_doux_ilot",
                "Texte doux",
                "Légendes, secondaires (îlot, Spotlight)",
                Color,
                Plasma,
                &["entraille-ilot", "entraille-lanceur", "entraille-presse-papiers", "entraille-alt-tab", "entraille-configuration", "entraille-discover", "entraille-moniteur"],
            ),
            p("encre_ilot", "Encre", "Icône sur fond clair", Color, Plasma, &["entraille-ilot", "entraille-alt-tab"]),
            p(
                "bleu_ilot",
                "Bleu",
                "Contrôles actifs (Wi-Fi, Bluetooth…)",
                Color,
                Plasma,
                &["entraille-ilot", "entraille-konsole", "entraille-plasma", "entraille-editeur", "entraille-configuration", "entraille-discover", "entraille-moniteur", "entraille-gtk"],
            ),
            p("orange_ilot", "Orange", "Contrôles", Color, Plasma, &["entraille-ilot", "entraille-moniteur"]),
            p("jaune_ilot", "Jaune", "Contrôles", Color, Plasma, &["entraille-ilot", "entraille-moniteur"]),
            p("violet_ilot", "Violet", "Ne pas déranger", Color, Plasma, &["entraille-ilot", "entraille-konsole", "entraille-editeur", "entraille-moniteur"]),
            p("survol_alpha", "Gris de survol", "Blanc translucide", ratio(0.0, 0.5), Plasma, &["entraille-ilot", "entraille-plasma"]),
            p(
                "tuile_alpha",
                "Gris des tuiles",
                "Blanc translucide (aussi les mots-clés de Spotlight)",
                ratio(0.0, 0.5),
                Plasma,
                &["entraille-ilot", "entraille-lanceur", "entraille-presse-papiers", "entraille-plasma", "entraille-configuration", "entraille-discover", "entraille-moniteur"],
            ),
            p(
                "tuile_survol_alpha",
                "Gris des tuiles (survol)",
                "Blanc translucide (aussi les mots-clés de Spotlight)",
                ratio(0.0, 0.5),
                Plasma,
                &["entraille-ilot", "entraille-lanceur", "entraille-presse-papiers", "entraille-alt-tab", "entraille-configuration", "entraille-discover", "entraille-moniteur"],
            ),
            p(
                "controle_alpha",
                "Gris des contrôles",
                "Blanc translucide",
                ratio(0.0, 0.5),
                Plasma,
                &["entraille-ilot", "entraille-deconnexion", "entraille-plasma", "entraille-configuration", "entraille-discover", "entraille-moniteur"],
            ),
            p(
                "controle_survol_alpha",
                "Gris des contrôles (survol)",
                "Blanc translucide",
                ratio(0.0, 0.5),
                Plasma,
                &["entraille-ilot", "entraille-deconnexion", "entraille-plasma"],
            ),
            p("remplissage_alpha", "Remplissage des grands curseurs", "Volume, luminosité", alpha(), Plasma, ILOT),
            p("police_legende", "Texte : légende", "Taille", px(8.0, 16.0), Plasma, &["entraille-ilot", "entraille-configuration", "entraille-discover", "entraille-moniteur"]),
            p("police_corps", "Texte : corps", "Taille", px(10.0, 18.0), Plasma, ILOT_DECONNEXION),
            p("police_titre", "Texte : titre", "Taille", px(12.0, 22.0), Plasma, ILOT_DECONNEXION),
            p("police_heure", "Texte : heure", "Taille, déplié", px(24.0, 56.0), Plasma, ILOT),
            p("rayon_tuile", "Rayon des tuiles", "Hub", px(0.0, 32.0), Plasma, &["entraille-ilot", "entraille-plasma"]),
            p("rayon_ligne", "Rayon des lignes", "Listes", px(0.0, 24.0), Plasma, &["entraille-ilot", "entraille-discover", "entraille-moniteur"]),
            p("rayon_bouton", "Rayon des boutons", "Petits boutons", px(0.0, 16.0), Plasma, &["entraille-ilot", "entraille-configuration", "entraille-discover", "entraille-moniteur"]),
            p("rond_petit", "Bouton rond : petit", "Diamètre", px(20.0, 40.0), Plasma, ILOT),
            p("rond_moyen", "Bouton rond : moyen", "Diamètre", px(28.0, 52.0), Plasma, ILOT),
            p("rond_grand", "Bouton rond : grand", "Diamètre", px(36.0, 64.0), Plasma, ILOT_DECONNEXION),
            p("icone_ilot", "Icônes", "Taille", px(12.0, 28.0), Plasma, ILOT),
        ],
    },
    Section {
        title: "Mouvement",
        params: &[
            p("duree_ressort", "Ressort", "Dépliage, pages", ms(100.0, 1000.0), Plasma, ILOT),
            p("duree_rapide", "Animation rapide", "Survols, petits changements", ms(50.0, 500.0), Plasma, &["entraille-ilot", "entraille-deconnexion", "entraille-configuration", "entraille-discover", "entraille-moniteur"]),
            p(
                "duree_fondu",
                "Fondu",
                "Apparitions, écrans de déconnexion et de chargement",
                ms(50.0, 800.0),
                Plasma,
                &["entraille-ilot", "entraille-deconnexion", "entraille-chargement"],
            ),
            p("delai_repli", "Délai avant repli", "Souris sortie", ms(100.0, 1500.0), Plasma, ILOT),
            p("delai_fermeture_hub", "Délai avant fermeture du hub", "Souris sortie", ms(200.0, 3000.0), Plasma, ILOT),
            p("glissement_pages", "Glissement des pages", "Distance", px(0.0, 96.0), Plasma, ILOT),
        ],
    },
    Section {
        title: "Comportement",
        params: &[
            p("barre_etendue", "Barre étendue (fenêtre agrandie)", "La pilule s'étale en barre", Toggle, Plasma, ILOT),
            p("duree_activite", "Volume / luminosité dans la pilule", "Durée d'affichage", ms(0.0, 5000.0), Plasma, ILOT),
            p("duree_batterie", "Chargeur branché / débranché", "Durée d'affichage", ms(0.0, 5000.0), Plasma, ILOT),
            p("seuil_faible_1", "Batterie faible : 1er seuil", "Pourcentage", Ctrl::Slider { min: 0.0, max: 50.0, step: 1.0, unit: " %", decimals: 0 }, Plasma, ILOT),
            p("seuil_faible_2", "Batterie faible : 2e seuil", "Pourcentage", Ctrl::Slider { min: 0.0, max: 50.0, step: 1.0, unit: " %", decimals: 0 }, Plasma, ILOT),
            p("seuil_faible_3", "Batterie faible : 3e seuil", "Pourcentage", Ctrl::Slider { min: 0.0, max: 50.0, step: 1.0, unit: " %", decimals: 0 }, Plasma, ILOT),
            p("duree_faible", "Batterie faible : affichage", "Durée", ms(0.0, 10000.0), Plasma, ILOT),
            p("duree_notif", "Notifications dans la pilule", "Durée (critique : 10 s)", ms(1000.0, 15000.0), Plasma, ILOT),
            p("hauteur_notif", "Hauteur d'une notification", "Déplié", px(48.0, 120.0), Plasma, ILOT),
            p(
                "position_notifs",
                "Position des notifications KDE",
                "Bulles cachées sous l'îlot",
                Ctrl::Choice(&["TopCenter", "TopRight", "TopLeft", "BottomCenter", "BottomRight", "BottomLeft"]),
                Plasma,
                ILOT,
            ),
            p("bouton_musique", "Bouton musique dans la pilule", "Note à gauche", Toggle, Plasma, ILOT),
            p(
                "ilot_ecrans",
                "Pilule sur plusieurs écrans",
                "principal : écran principal ; tous : chaque écran ; curseur : écran du curseur",
                Ctrl::Choice(&["principal", "tous", "curseur"]),
                Plasma,
                ILOT,
            ),
            p("ranger_plein_ecran", "Ranger la pilule en plein écran", "Vidéo, jeu : pilule masquée, ni notification ni activité", Toggle, Plasma, ILOT),
            p("format_date_pilule", "Format de la date (pilule)", "Format Qt", Ctrl::Text, Plasma, ILOT),
            p("format_date_deplie", "Format de la date (déplié)", "Format Qt", Ctrl::Text, Plasma, ILOT),
            p("lignes_max", "Lignes visibles des listes", "Wi-Fi, Bluetooth, audio", Ctrl::Slider { min: 3.0, max: 12.0, step: 1.0, unit: "", decimals: 0 }, Plasma, ILOT),
            p("icones_arriere_plan", "Icônes des applis en arrière-plan", "Îlot déplié", Toggle, Plasma, ILOT),
            p("quotas_claude", "Quotas Claude", "Îlot déplié : limites 5 h et 7 jours", Toggle, Plasma, ILOT),
            p("etagere_ilot", "Étagère de fichiers", "Fichiers déposés sur la pilule", Toggle, Plasma, ILOT),
            p("codes_notif", "Copier les codes reçus", "Bouton « Copier » sur une notification", Toggle, Plasma, ILOT),
            p("accent_fond_ecran", "Accent du fond d'écran", "Remplace le bleu des contrôles de l'îlot", Toggle, Plasma, ILOT),
            p("onde_sonore", "Onde sonore", "Remplace la note pendant une lecture", Toggle, Plasma, ILOT),
            fixe("Widgets KDE pris en charge", "Presse-papiers, clé USB…", "Liste fixe", Ctrl::Text, Plasma),
        ],
    },
    Section {
        title: "Hub de réglages",
        params: &[
            fixe("Tuiles affichées et ordre", "Grille du hub", "6 tuiles", Ctrl::Text, Plasma),
            fixe("Colonnes de la grille", "Hub", "5", Ctrl::Slider { min: 3.0, max: 7.0, step: 1.0, unit: "", decimals: 0 }, Plasma),
            p("ecart_hub", "Écart de la grille", "Hub", px(4.0, 24.0), Plasma, ILOT),
            fixe("Ronds des connexions", "Wi-Fi, Bluetooth, avion, économie", "4", Ctrl::Text, Plasma),
            p("icone_curseur", "Icônes des grands curseurs", "Part de la case", Ctrl::Slider { min: 0.3, max: 0.7, step: 0.005, unit: "", decimals: 3 }, Plasma, ILOT),
        ],
    },
];

const DOCK_SECTIONS: &[Section] = &[
    Section {
        title: "Taille",
        params: &[p(
            "taille_dock",
            "Taille du dock",
            "Icônes, écarts et fond, proportions gardées",
            Ctrl::Slider { min: 60.0, max: 150.0, step: 5.0, unit: " %", decimals: 0 },
            Plasma,
            DOCK,
        )],
    },
    Section {
        title: "Zoom",
        params: &[
            p("dock_ecrans", "Dock sur plusieurs écrans", "principal : écran principal ; tous : chaque écran", Ctrl::Choice(&["principal", "tous"]), Plasma, DOCK),
            p("zoom_dock", "Zoom au survol", "Taille max / repos", Ctrl::Slider { min: 1.0, max: 2.5, step: 0.05, unit: "", decimals: 2 }, Plasma, DOCK),
            p("vague_dock", "Étendue de la vague", "En tailles d'icône", Ctrl::Slider { min: 0.5, max: 3.0, step: 0.1, unit: "", decimals: 1 }, Plasma, DOCK),
            p("temps_suivi_dock", "Suivi de la souris", "Plus haut = plus doux", Ctrl::Slider { min: 0.0, max: 0.5, step: 0.01, unit: " s", decimals: 2 }, Plasma, DOCK),
            p(
                "temps_apparition_dock",
                "Montée / descente du zoom",
                "Entrée et sortie du dock",
                Ctrl::Slider { min: 0.0, max: 0.5, step: 0.01, unit: " s", decimals: 2 },
                Plasma,
                DOCK,
            ),
            p(
                "temps_ordre_dock",
                "Glissement lors d'un déplacement",
                "Icônes qui s'écartent",
                Ctrl::Slider { min: 0.0, max: 0.5, step: 0.01, unit: " s", decimals: 2 },
                Plasma,
                DOCK,
            ),
        ],
    },
    Section {
        title: "Fond",
        params: &[
            p("pad_dock", "Marge fond ↔ icônes", "Autour des icônes", px(0.0, 16.0), Plasma, DOCK),
            p("ecart_dock", "Écart entre icônes", "Au repos", px(0.0, 16.0), Plasma, DOCK),
            p("marge_dock", "Marge basse", "Sous le dock", px(0.0, 16.0), Plasma, DOCK),
        ],
    },
    Section {
        title: "Icônes",
        params: &[
            p("nom_dock", "Nom de l'appli au survol", "Étiquette au-dessus de l'icône", Toggle, Plasma, DOCK),
            p("etiquette_dock", "Place du nom au survol", "Réservée au-dessus des icônes", px(0.0, 40.0), Plasma, DOCK),
            fixe("Applis épinglées", "Configuration du widget", "Liste", Ctrl::Text, Kwin),
            p("genie_dock", "Le génie vise l'icône du dock", "Sinon : le bas de l'écran", Toggle, Plasma, DOCK),
        ],
    },
    Section {
        title: "Aperçus des fenêtres",
        params: &[
            p("apercus_dock", "Aperçus au survol", "Fenêtres de l'appli", Toggle, Plasma, DOCK),
            p("delai_apercu", "Délai avant l'aperçu", "Survol", ms(0.0, 1500.0), Plasma, DOCK),
            p("largeur_apercu", "Largeur d'un aperçu", "Case", px(120.0, 400.0), Plasma, DOCK),
            p("hauteur_apercu", "Hauteur de l'image", "Case", px(80.0, 260.0), Plasma, DOCK),
            p("rayon_apercu", "Rayon des aperçus", "Coins", px(0.0, 16.0), Plasma, DOCK),
            p("duree_entree_apercu", "Apparition des aperçus", "Flou → net", ms(0.0, 800.0), Plasma, DOCK),
            p("duree_sortie_apercu", "Disparition des aperçus", "Net → flou", ms(0.0, 800.0), Plasma, DOCK),
            p("decalage_apercu", "Décalage entre aperçus", "À l'apparition", ms(0.0, 200.0), Plasma, DOCK),
            p("bouton_apercu", "Bouton fermer de l'aperçu", "Diamètre", px(14.0, 32.0), Plasma, DOCK),
        ],
    },
];

const SPOTLIGHT: &[Section] = &[
    Section {
        title: "Palette",
        params: &[
            p("largeur_spotlight", "Largeur de la palette", "Centrée", px(480.0, 900.0), Plasma, PALETTES),
            p("position_spotlight", "Position verticale", "Part de l'écran depuis le haut", ratio(0.0, 0.5), Plasma, PALETTES),
            p("rayon_spotlight", "Rayon de la palette", "Coins", px(0.0, 28.0), Plasma, PALETTES_ALT_TAB),
            p("marge_spotlight", "Marge intérieure", "Palette", px(4.0, 28.0), Plasma, PALETTES_ALT_TAB),
            p("opacite_spotlight", "Opacité du fond", "Palette", ratio(0.8, 1.0), Plasma, PALETTES_ALT_TAB),
            p(
                "voile_spotlight",
                "Voile derrière la palette",
                "Noir translucide (aussi l'écran de déconnexion)",
                ratio(0.0, 0.6),
                Plasma,
                &["entraille-lanceur", "entraille-presse-papiers", "entraille-deconnexion", "entraille-verrouillage"],
            ),
            p("trait_spotlight", "Séparateurs", "Blanc translucide (le contour suit « Contour blanc »)", ratio(0.0, 0.3), Plasma, PALETTES),
            p("selection_spotlight", "Sélection", "Blanc translucide", ratio(0.0, 0.3), Plasma, PALETTES_ALT_TAB),
            p("fondu_spotlight", "Durée du fondu", "Ouverture / fermeture", ms(0.0, 500.0), Plasma, PALETTES),
        ],
    },
    Section {
        title: "Résultats",
        params: &[
            p("hauteur_resultats", "Hauteur max des résultats", "Part de l'écran", ratio(0.2, 0.9), Plasma, PALETTES),
            p("police_champ_spotlight", "Texte du champ", "Taille", px(12.0, 28.0), Plasma, PALETTES),
            p("police_resultats_spotlight", "Texte des résultats", "Taille", px(10.0, 20.0), Plasma, LANCEUR),
            fixe("Texte des détails", "Taille", "11–12 px", px(8.0, 16.0), Plasma),
            fixe("Mots-clés des sources", "app, fic, calc…", "Liste", Ctrl::Text, Plasma),
            fixe("Types de fichiers", "PDF, PNG, JPG, Documents", "4 types", Ctrl::Text, Plasma),
            fixe("Commandes rapides", "shutdown, restart, sleep", "3", Ctrl::Text, Plasma),
        ],
    },
    Section {
        title: "Sources",
        params: &[
            p("source_applis", "Applis", "Mot-clé « app »", Toggle, Plasma, LANCEUR),
            p("source_fichiers", "Fichiers", "Mot-clé « fic »", Toggle, Plasma, LANCEUR),
            p("source_dossiers", "Dossiers", "Mot-clé « dossier »", Toggle, Plasma, LANCEUR),
            p("source_reglages", "Réglages", "Mot-clé « param »", Toggle, Plasma, LANCEUR),
            p("source_calcul", "Calcul", "Mot-clé « calc »", Toggle, Plasma, LANCEUR),
            p("source_conversion", "Conversion", "Mot-clé « conv »", Toggle, Plasma, LANCEUR),
            p("source_fenetres", "Fenêtres", "Mot-clé « fen »", Toggle, Plasma, LANCEUR),
            p("source_commande", "Commande", "Mot-clé « cmd »", Toggle, Plasma, LANCEUR),
            p("source_recents", "Récents", "Mot-clé « recent »", Toggle, Plasma, LANCEUR),
            p("source_web", "Web", "Mot-clé « web »", Toggle, Plasma, LANCEUR),
        ],
    },
    Section {
        title: "Affichage et accès",
        params: &[
            p("heure_spotlight", "Heure et date", "Bas de la palette", Toggle, Plasma, LANCEUR),
            p("alim_verrouiller", "Bouton Verrouiller", "Alimentation", Toggle, Plasma, LANCEUR),
            p("alim_veille", "Bouton Veille", "Alimentation", Toggle, Plasma, LANCEUR),
            p("alim_deconnexion", "Bouton Déconnexion", "Alimentation", Toggle, Plasma, LANCEUR),
            p("alim_redemarrer", "Bouton Redémarrer", "Alimentation", Toggle, Plasma, LANCEUR),
            p("alim_eteindre", "Bouton Éteindre", "Alimentation", Toggle, Plasma, LANCEUR),
            fixe("Icône dans la barre du haut", "Cachée par l'îlot", "Cachée", Toggle, Kwin),
            fixe("Raccourci d'ouverture", "Raccourci global KDE", "Touche Windows", Ctrl::Text, Kwin),
        ],
    },
    Section { title: "Alt+Tab", params: &[p("largeur_alt_tab", "Largeur des miniatures", "Sélecteur de fenêtres", px(140.0, 360.0), Reinstall, ALT_TAB)] },
];

/// Réglages des éléments majeurs, seuls affichés au premier plan ; tous les autres sont sous
/// « Paramètres avancés ».
const MAJEURS: &[&str] = &[
    // Partagés
    "fond_fenetre",
    "texte",
    "fond_ilot",
    "rouge",
    "orange",
    "vert",
    "rayon_popup",
    // Général
    "fond_barre_titre",
    "accent",
    "rayon_fenetre",
    "matiere",
    "matiere_opacite_haut",
    "matiere_opacite_bas",
    // Pilule
    "largeur_ilot",
    "ilot_colle",
    "rayon_ilot",
    "ombre",
    "ombre_taille",
    "ombre_opacite",
    "texte_ilot",
    "duree_ressort",
    "elasticite_pilule",
    "barre_etendue",
    "bouton_musique",
    "ranger_plein_ecran",
    "ilot_ecrans",
    "quotas_claude",
    "etagere_ilot",
    // Dock
    "taille_dock",
    "dock_ecrans",
    "zoom_dock",
    "nom_dock",
    "apercus_dock",
    // Spotlight
    "largeur_spotlight",
    "rayon_spotlight",
    "heure_spotlight",
];

/// Réglage d'un élément majeur (premier plan).
pub fn is_major(key: &str) -> bool {
    MAJEURS.contains(&key)
}

/// Sections d'un onglet.
pub fn sections(tab: Tab) -> &'static [Section] {
    match tab {
        Tab::General => GENERAL,
        Tab::Pilule => PILULE,
        Tab::Dock => DOCK_SECTIONS,
        Tab::Spotlight => SPOTLIGHT,
        Tab::Ecrans | Tab::Settings => &[],
    }
}

/// Réglage d'une clé (premier trouvé, tous onglets).
pub fn find(key: &str) -> Option<&'static Param> {
    Tab::ALL.into_iter().flat_map(sections).flat_map(|s| s.params).find(|p| p.key == Some(key))
}

/// Modules à réinstaller pour les clés données (tous onglets).
pub fn modules_for(keys: &[&str]) -> Vec<&'static str> {
    let mut out: Vec<&'static str> = Vec::new();
    for tab in Tab::ALL {
        for sec in sections(tab) {
            for p in sec.params {
                if p.key.is_some_and(|k| keys.contains(&k)) {
                    for m in p.modules {
                        if !out.contains(m) {
                            out.push(m);
                        }
                    }
                }
            }
        }
    }
    out
}

#[cfg(test)]
mod tests {
    use super::*;

    /// Chaque clé du schéma existe dans theme.json, et chaque clé de theme.json a un réglage.
    #[test]
    fn cles() {
        let store = crate::store::Store::load();
        let mut vues = Vec::new();
        for tab in Tab::ALL {
            for sec in sections(tab) {
                for p in sec.params {
                    if let Some(k) = p.key {
                        assert!(store.reference(k).is_some(), "clé inconnue : {k}");
                        assert!(!p.modules.is_empty(), "sans module : {k}");
                        vues.push(k);
                    }
                }
            }
        }
        for k in store.keys() {
            assert!(vues.contains(&k), "sans réglage : {k}");
        }
        for k in MAJEURS {
            assert!(vues.contains(k), "élément majeur inconnu : {k}");
        }
    }

    /// Chaque module qui utilise une clé (« @@clé », « "clé" » ou « valeur clé ») est réinstallé par
    /// le réglage : sinon « Appliquer » oublierait un module.
    #[test]
    fn modules_complets() {
        let gui = std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join("../../gui");
        let mut textes: Vec<(String, String)> = Vec::new();
        fn lire(dir: &std::path::Path, out: &mut String) {
            for e in std::fs::read_dir(dir).unwrap().flatten() {
                let p = e.path();
                if p.is_dir() {
                    lire(&p, out);
                } else if let Ok(t) = std::fs::read_to_string(&p) {
                    out.push_str(&t);
                }
            }
        }
        for e in std::fs::read_dir(&gui).unwrap().flatten() {
            let nom = e.file_name().to_string_lossy().to_string();
            // Demandent toujours sudo (image de démarrage, consoles texte) : relancés à la main, jamais par un réglage.
            if ["entraille-variables", "entraille-demarrage", "entraille-consoles"].contains(&nom.as_str()) || !e.path().is_dir() {
                continue;
            }
            let mut t = String::new();
            lire(&e.path(), &mut t);
            textes.push((nom, t));
        }
        let mut manques = Vec::new();
        for tab in Tab::ALL {
            for sec in sections(tab) {
                for p in sec.params {
                    let Some(k) = p.key else { continue };
                    for (nom, t) in &textes {
                        let utilise = t.contains(&format!("@@{k}@@")) || t.contains(&format!("@@{k}:")) || t.contains(&format!("\"{k}\"")) || t.contains(&format!("valeur {k}"));
                        if utilise && !p.modules.contains(&nom.as_str()) {
                            manques.push(format!("{k} → {nom}"));
                        }
                    }
                }
            }
        }
        manques.sort();
        manques.dedup();
        assert!(manques.is_empty(), "modules manquants : {manques:#?}");
    }
}
