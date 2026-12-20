//! Valeurs du thème Entraille : `theme.json` du module entraille-variables (référence, dans le
//! dépôt) et `~/.config/entraille/theme.json` (réglages de l'utilisateur, prioritaires).
//!
//! Même règle que `theme.py` : clés uniques toutes sections confondues ; une clé de l'utilisateur
//! inconnue de la référence est ignorée. À l'écriture, seules les valeurs différentes de la
//! référence sont gardées : une valeur de référence qui évolue dans le dépôt reste prise en compte.

use std::collections::BTreeMap;
use std::path::PathBuf;

use serde_json::{Map, Value};

/// Référence : dans le dépôt LinuxAddon, à côté de ce module (dépendance déclarée dans le README).
fn reference_path() -> PathBuf {
    PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("../../gui/entraille-variables/theme.json")
}

/// Réglages de l'utilisateur (même chemin que `theme.py`).
pub fn user_path() -> PathBuf {
    let config = std::env::var_os("XDG_CONFIG_HOME")
        .map(PathBuf::from)
        .or_else(|| directories::BaseDirs::new().map(|d| d.config_dir().to_path_buf()))
        .unwrap_or_else(|| PathBuf::from("~/.config"));
    config.join("entraille/theme.json")
}

#[derive(Default)]
pub struct Store {
    /// Valeurs de référence, par clé.
    reference: BTreeMap<String, Value>,
    /// Section de chaque clé (« couleurs », « formes »…), pour réécrire la même structure.
    section: BTreeMap<String, String>,
    /// Valeurs enregistrées (référence + utilisateur).
    saved: BTreeMap<String, Value>,
    /// Valeurs en cours d'édition.
    current: BTreeMap<String, Value>,
    /// Lecture impossible : message affiché à la place des réglages.
    pub error: Option<String>,
}

impl Store {
    pub fn load() -> Self {
        let mut s = Store::default();
        let path = reference_path();
        let reference = match std::fs::read_to_string(&path).map_err(|e| e.to_string()).and_then(|t| serde_json::from_str::<Value>(&t).map_err(|e| e.to_string())) {
            Ok(v) => v,
            Err(e) => {
                s.error = Some(format!("{} : {e}", path.display()));
                return s;
            }
        };
        for (section, keys) in sections(&reference) {
            for (k, v) in keys {
                s.section.insert(k.clone(), section.clone());
                s.reference.insert(k.clone(), v.clone());
            }
        }
        s.saved = s.reference.clone();
        // Réglages de l'utilisateur : clés connues seulement ; fichier absent = valeurs de référence.
        if let Ok(t) = std::fs::read_to_string(user_path()) {
            match serde_json::from_str::<Value>(&t) {
                Ok(user) => {
                    for (_, keys) in sections(&user) {
                        for (k, v) in keys {
                            if s.reference.contains_key(k) {
                                s.saved.insert(k.clone(), v.clone());
                            }
                        }
                    }
                }
                Err(e) => s.error = Some(format!("{} : {e}", user_path().display())),
            }
        }
        s.current = s.saved.clone();
        s
    }

    /// Valeur en cours (celle affichée).
    pub fn get(&self, key: &str) -> Option<&Value> {
        self.current.get(key)
    }

    /// Modifie une valeur en cours d'édition (pas encore enregistrée).
    pub fn set(&mut self, key: &str, v: Value) {
        if self.reference.contains_key(key) {
            self.current.insert(key.to_string(), v);
        }
    }

    /// Toutes les clés connues.
    #[cfg(test)]
    pub fn keys(&self) -> impl Iterator<Item = &str> {
        self.reference.keys().map(String::as_str)
    }

    /// Valeur enregistrée (avant les modifications en cours).
    pub fn saved(&self, key: &str) -> Option<&Value> {
        self.saved.get(key)
    }

    /// Valeur de référence (bouton « par défaut »).
    pub fn reference(&self, key: &str) -> Option<&Value> {
        self.reference.get(key)
    }

    /// Abandonne les modifications pas encore enregistrées.
    pub fn revert(&mut self) {
        self.current = self.saved.clone();
    }

    /// Différente de la valeur de référence (réglée par l'utilisateur).
    pub fn is_custom(&self, key: &str) -> bool {
        self.current.get(key) != self.reference.get(key)
    }

    /// Modifiée depuis le dernier enregistrement.
    pub fn is_dirty(&self, key: &str) -> bool {
        self.current.get(key) != self.saved.get(key)
    }

    /// Clés modifiées depuis le dernier enregistrement.
    pub fn dirty_keys(&self) -> Vec<&str> {
        self.current.keys().filter(|k| self.is_dirty(k)).map(String::as_str).collect()
    }

    /// Nombre de valeurs réglées par l'utilisateur.
    pub fn custom_count(&self) -> usize {
        self.current.keys().filter(|k| self.is_custom(k)).count()
    }

    /// Écrit `~/.config/entraille/theme.json` : seules les valeurs différentes de la référence,
    /// rangées par section. Écriture atomique (fichier temporaire puis renommage).
    pub fn save(&mut self) -> Result<(), String> {
        let mut out = Map::new();
        out.insert(
            "_note".into(),
            Value::String("Réglages du thème Entraille (Visceral Settings) : seules les valeurs différentes de la référence (entraille-variables/theme.json).".into()),
        );
        for (k, v) in &self.current {
            if self.reference.get(k) != Some(v) {
                let section = self.section.get(k).cloned().unwrap_or_default();
                let entry = out.entry(section).or_insert_with(|| Value::Object(Map::new()));
                if let Value::Object(m) = entry {
                    m.insert(k.clone(), v.clone());
                }
            }
        }
        let path = user_path();
        if let Some(dir) = path.parent() {
            std::fs::create_dir_all(dir).map_err(|e| e.to_string())?;
        }
        let text = serde_json::to_string_pretty(&Value::Object(out)).map_err(|e| e.to_string())?;
        let tmp = path.with_extension("json.tmp");
        std::fs::write(&tmp, text + "\n").map_err(|e| e.to_string())?;
        std::fs::rename(&tmp, &path).map_err(|e| e.to_string())?;
        self.saved = self.current.clone();
        Ok(())
    }
}

/// Sections d'un theme.json (les clés commençant par « _ » sont des notes).
fn sections(v: &Value) -> impl Iterator<Item = (&String, &Map<String, Value>)> {
    v.as_object().into_iter().flat_map(|o| o.iter()).filter(|(k, _)| !k.starts_with('_')).filter_map(|(k, v)| v.as_object().map(|m| (k, m)))
}

#[cfg(test)]
mod tests {
    use super::*;

    /// Enregistrer puis relire : la valeur revient, et seule elle est écrite.
    #[test]
    fn aller_retour() {
        let dir = std::env::temp_dir().join(format!("visceral-store-{}", std::process::id()));
        // SAFETY : test isolé, aucun autre fil ne lit l'environnement.
        unsafe { std::env::set_var("XDG_CONFIG_HOME", &dir) };
        let mut s = Store::load();
        assert!(s.error.is_none(), "{:?}", s.error);
        assert_eq!(s.custom_count(), 0);
        s.set("rayon_popup", Value::from(12));
        assert!(s.is_dirty("rayon_popup"));
        s.save().unwrap();
        let written: Value = serde_json::from_str(&std::fs::read_to_string(user_path()).unwrap()).unwrap();
        assert_eq!(written["formes"]["rayon_popup"], Value::from(12));
        assert_eq!(written.as_object().unwrap().len(), 2, "note + une section");
        let s = Store::load();
        assert_eq!(s.get("rayon_popup"), Some(&Value::from(12)));
        assert_eq!(s.custom_count(), 1);
        let _ = std::fs::remove_dir_all(dir);
    }
}
