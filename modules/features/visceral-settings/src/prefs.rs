//! Réglages de l'app (pas ceux du thème Entraille, qui sont dans `~/.config/entraille/theme.json`),
//! enregistrés en JSON.
//!
//! En développement (`cargo run`) : `data/prefs.json` dans le dossier du module.
//! Version installée : `~/.config/visceral-settings/prefs.json`.

use std::path::PathBuf;

use serde::{Deserialize, Serialize};

use crate::i18n::Language;
use crate::theme::{FontPrefs, ThemeId};

/// Style de la barre de titre dessinée par l'app (sans « Fusionner avec le système »).
#[derive(Clone, Copy, PartialEq, Debug, Serialize, Deserialize, Default)]
pub enum WindowStyle {
    /// Boutons rectangulaires à droite, coins carrés.
    #[default]
    Windows,
    /// Façon Entraille (thème Linux) : pastilles de couleur, coins arrondis.
    MacCustom,
}

#[derive(Clone, Debug, PartialEq, Serialize, Deserialize)]
#[serde(default)]
pub struct Prefs {
    pub theme: ThemeId,
    pub language: Language,
    /// Animation liquide (sélection d'onglets, filtres…).
    pub animation: Animation,
    /// Police et taille de chaque groupe de textes.
    pub fonts: FontPrefs,
    /// « Fusionner avec le système » : cadre de fenêtre du système (coins arrondis, boutons
    /// réduire / agrandir / fermer) au lieu de la barre de titre de l'app.
    pub system_frame: bool,
    /// Style de la barre de titre de l'app quand `system_frame` est désactivé.
    pub window_style: WindowStyle,
    /// Matière de la fenêtre (règle 13 : opaque, transparent, verre, aquarelle, teinte, synchro).
    pub matiere: crate::matiere::MatierePrefs,
}

impl Default for Prefs {
    fn default() -> Self {
        Prefs {
            theme: ThemeId::default(),
            language: Language::default(),
            animation: Animation::default(),
            fonts: FontPrefs::default(),
            system_frame: false,
            window_style: WindowStyle::default(),
            matiere: Default::default(),
        }
    }
}

fn path() -> Option<PathBuf> {
    if cfg!(debug_assertions) {
        return Some(PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("data/prefs.json"));
    }
    directories::ProjectDirs::from("", "", "visceral-settings").map(|d| d.config_dir().join("prefs.json"))
}

// --- Animation (reprise de WorkTable) ----------------------------------------------------

#[derive(Clone, Copy, PartialEq, Debug, Serialize, Deserialize, Default)]
pub enum Curve {
    Linear,
    EaseIn,
    EaseOut,
    EaseInOut,
    /// Léger dépassement puis retour (effet « goutte »).
    Elastic,
    /// Ressort commun d'Entraille : garde son élan si la cible change en route.
    #[default]
    Ressort,
}

impl Curve {
    pub const ALL: [Curve; 6] = [Curve::Ressort, Curve::Linear, Curve::EaseIn, Curve::EaseOut, Curve::EaseInOut, Curve::Elastic];

    pub fn label(self) -> &'static str {
        match self {
            Curve::Linear => t!("Linéaire", "Linear"),
            Curve::EaseIn => "Ease in",
            Curve::EaseOut => "Ease out",
            Curve::EaseInOut => "Ease in-out",
            Curve::Elastic => t!("Élastique", "Elastic"),
            Curve::Ressort => t!("Ressort", "Spring"),
        }
    }

    /// Progression `t` ∈ [0, 1] → valeur animée.
    pub fn apply(self, t: f32) -> f32 {
        let t = t.clamp(0.0, 1.0);
        match self {
            Curve::Linear => t,
            Curve::EaseIn => t * t * t,
            Curve::EaseOut => 1.0 - (1.0 - t).powi(3),
            Curve::EaseInOut => {
                if t < 0.5 {
                    4.0 * t * t * t
                } else {
                    1.0 - (-2.0 * t + 2.0).powi(3) / 2.0
                }
            }
            // Gonflement et résorption : ressort sans rebond (les déplacements passent par `liquid.rs`).
            Curve::Ressort => {
                if t >= 1.0 {
                    return 1.0;
                }
                let x = 7.0 * t;
                1.0 - (1.0 + x) * (-x).exp()
            }
            Curve::Elastic => {
                // « back out » : dépasse légèrement la cible puis revient.
                let c1 = 1.70158;
                let c3 = c1 + 1.0;
                1.0 + c3 * (t - 1.0).powi(3) + c1 * (t - 1.0).powi(2)
            }
        }
    }
}

#[derive(Clone, Copy, PartialEq, Debug, Serialize, Deserialize)]
pub struct Animation {
    /// Durée d'un déplacement, en millisecondes.
    pub duration_ms: f32,
    /// Opacité du surlignage liquide (0 à 1).
    pub opacity: f32,
    pub curve: Curve,
}

impl Default for Animation {
    fn default() -> Self {
        Animation { duration_ms: 450.0, opacity: 1.0, curve: Curve::Ressort }
    }
}

impl Prefs {
    /// Réglages enregistrés, ou ceux par défaut (premier lancement, fichier illisible).
    pub fn load() -> Self {
        path().and_then(|p| std::fs::read_to_string(p).ok()).and_then(|s| serde_json::from_str(&s).ok()).unwrap_or_default()
    }

    pub fn save(&self) {
        let Some(p) = path() else { return };
        if let Some(dir) = p.parent() {
            let _ = std::fs::create_dir_all(dir);
        }
        if let Ok(s) = serde_json::to_string_pretty(self) {
            let _ = std::fs::write(p, s);
        }
    }
}
