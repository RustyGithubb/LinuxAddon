//! Disposition des écrans (onglet Écrans), façon Windows : lecture par `kscreen-doctor -j`, placement
//! libre avec aimantation bord à bord, application par `kscreen-doctor output.<nom>.<réglage>…`.
//!
//! Coordonnées : celles de KWin, en pixels logiques (pixels de l'écran / échelle, rotation comprise).

use eframe::egui::{Rect, pos2, vec2};
use serde_json::Value;

/// Mode d'affichage (résolution et fréquence) proposé par un écran.
#[derive(Clone, Debug, PartialEq)]
pub struct Mode {
    pub id: String,
    pub largeur: u32,
    pub hauteur: u32,
    pub hz: f32,
}

/// Orientation (valeurs de kscreen-doctor : 1, 2, 4, 8).
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Rotation {
    Aucune,
    Gauche,
    Inversee,
    Droite,
}

impl Rotation {
    fn depuis(v: u64) -> Self {
        match v {
            2 => Rotation::Gauche,
            4 => Rotation::Inversee,
            8 => Rotation::Droite,
            _ => Rotation::Aucune,
        }
    }

    pub fn arg(self) -> &'static str {
        match self {
            Rotation::Aucune => "none",
            Rotation::Gauche => "left",
            Rotation::Inversee => "inverted",
            Rotation::Droite => "right",
        }
    }

    /// Portrait : largeur et hauteur échangées.
    pub fn portrait(self) -> bool {
        matches!(self, Rotation::Gauche | Rotation::Droite)
    }
}

/// Écran branché.
#[derive(Clone, Debug, PartialEq)]
pub struct Ecran {
    pub nom: String,
    pub active: bool,
    /// 1 = écran principal.
    pub priorite: u32,
    pub x: i32,
    pub y: i32,
    pub mode: String,
    pub modes: Vec<Mode>,
    pub preferes: Vec<String>,
    pub echelle: f32,
    pub rotation: Rotation,
}

impl Ecran {
    pub fn mode_courant(&self) -> Option<&Mode> {
        self.modes.iter().find(|m| m.id == self.mode)
    }

    /// Taille logique (pixels / échelle, rotation comprise).
    pub fn taille(&self) -> (f32, f32) {
        let (w, h) = self.mode_courant().map_or((1920.0, 1080.0), |m| (m.largeur as f32, m.hauteur as f32));
        let (w, h) = ((w / self.echelle).round(), (h / self.echelle).round());
        if self.rotation.portrait() { (h, w) } else { (w, h) }
    }

    /// Rectangle logique de l'écran.
    pub fn rect(&self) -> Rect {
        let (w, h) = self.taille();
        Rect::from_min_size(pos2(self.x as f32, self.y as f32), vec2(w, h))
    }

    /// Résolutions proposées, de la plus grande à la plus petite (sans doublon).
    pub fn resolutions(&self) -> Vec<(u32, u32)> {
        let mut r: Vec<(u32, u32)> = Vec::new();
        for m in &self.modes {
            if !r.contains(&(m.largeur, m.hauteur)) {
                r.push((m.largeur, m.hauteur));
            }
        }
        r.sort_by(|a, b| (b.0 * b.1).cmp(&(a.0 * a.1)).then(b.0.cmp(&a.0)));
        r
    }

    /// Modes d'une résolution, du plus rapide au plus lent.
    pub fn frequences(&self, largeur: u32, hauteur: u32) -> Vec<&Mode> {
        let mut m: Vec<&Mode> = self.modes.iter().filter(|m| m.largeur == largeur && m.hauteur == hauteur).collect();
        m.sort_by(|a, b| b.hz.total_cmp(&a.hz));
        m
    }
}

/// Écrans branchés, tels que KWin les a (kscreen-doctor -j).
pub fn lire() -> Result<Vec<Ecran>, String> {
    let sortie = std::process::Command::new("kscreen-doctor").arg("-j").output().map_err(|e| format!("kscreen-doctor introuvable ({e}) : paquet libkscreen."))?;
    if !sortie.status.success() {
        return Err(String::from_utf8_lossy(&sortie.stderr).trim().to_string());
    }
    lire_json(&String::from_utf8_lossy(&sortie.stdout))
}

/// Écrans branchés d'une sortie JSON de kscreen-doctor, dans l'ordre de priorité (principal d'abord).
pub fn lire_json(json: &str) -> Result<Vec<Ecran>, String> {
    let v: Value = serde_json::from_str(json).map_err(|e| format!("Réponse de kscreen-doctor illisible : {e}"))?;
    let mut ecrans: Vec<Ecran> = v["outputs"]
        .as_array()
        .ok_or("Réponse de kscreen-doctor sans écran.")?
        .iter()
        .filter(|o| o["connected"].as_bool() == Some(true))
        .map(|o| Ecran {
            nom: o["name"].as_str().unwrap_or_default().to_string(),
            active: o["enabled"].as_bool().unwrap_or(false),
            priorite: o["priority"].as_u64().unwrap_or(0) as u32,
            x: o["pos"]["x"].as_i64().unwrap_or(0) as i32,
            y: o["pos"]["y"].as_i64().unwrap_or(0) as i32,
            mode: o["currentModeId"].as_str().unwrap_or_default().to_string(),
            modes: o["modes"]
                .as_array()
                .map(|l| {
                    l.iter()
                        .map(|m| Mode {
                            id: m["id"].as_str().unwrap_or_default().to_string(),
                            largeur: m["size"]["width"].as_u64().unwrap_or(0) as u32,
                            hauteur: m["size"]["height"].as_u64().unwrap_or(0) as u32,
                            hz: m["refreshRate"].as_f64().unwrap_or(0.0) as f32,
                        })
                        .collect()
                })
                .unwrap_or_default(),
            preferes: o["preferredModes"].as_array().map(|l| l.iter().filter_map(|m| m.as_str().map(String::from)).collect()).unwrap_or_default(),
            echelle: o["scale"].as_f64().unwrap_or(1.0) as f32,
            rotation: Rotation::depuis(o["rotation"].as_u64().unwrap_or(1)),
        })
        .collect();
    ecrans.sort_by_key(|e| if e.priorite == 0 { u32::MAX } else { e.priorite });
    Ok(ecrans)
}

/// Arguments de kscreen-doctor qui font passer de `avant` à `apres` (seulement ce qui change).
pub fn arguments(avant: &[Ecran], apres: &[Ecran]) -> Vec<String> {
    let mut args = Vec::new();
    for e in apres {
        let Some(a) = avant.iter().find(|a| a.nom == e.nom) else { continue };
        let o = format!("output.{}", e.nom);
        if e.active != a.active {
            args.push(format!("{o}.{}", if e.active { "enable" } else { "disable" }));
        }
        if !e.active {
            continue;
        }
        if e.mode != a.mode {
            args.push(format!("{o}.mode.{}", e.mode));
        }
        if (e.echelle - a.echelle).abs() > 0.001 {
            args.push(format!("{o}.scale.{}", e.echelle));
        }
        if e.rotation != a.rotation {
            args.push(format!("{o}.rotation.{}", e.rotation.arg()));
        }
        if (e.x, e.y) != (a.x, a.y) || !a.active {
            args.push(format!("{o}.position.{},{}", e.x, e.y));
        }
        if e.priorite != a.priorite {
            args.push(format!("{o}.priority.{}", e.priorite));
        }
    }
    args
}

/// Lance kscreen-doctor (bloquant, une à deux secondes : à appeler hors du fil de l'interface).
pub fn appliquer(args: &[String]) -> Result<(), String> {
    if args.is_empty() {
        return Ok(());
    }
    let sortie = std::process::Command::new("kscreen-doctor").args(args).output().map_err(|e| format!("kscreen-doctor introuvable ({e})."))?;
    if sortie.status.success() {
        Ok(())
    } else {
        let mut msg = String::from_utf8_lossy(&sortie.stderr).trim().to_string();
        if msg.is_empty() {
            msg = String::from_utf8_lossy(&sortie.stdout).trim().to_string();
        }
        Err(msg)
    }
}

/// Pendant le glisser : bords et alignements des autres écrans attirent le rectangle à moins de `seuil`
/// (pixels logiques) ; chaque axe indépendamment.
pub fn aimanter(r: Rect, autres: &[Rect], seuil: f32) -> Rect {
    let (w, h) = (r.width(), r.height());
    let proche = |actuel: f32, cibles: Vec<f32>| -> f32 {
        cibles.into_iter().filter(|c| (c - actuel).abs() <= seuil).min_by(|a, b| (a - actuel).abs().total_cmp(&(b - actuel).abs())).unwrap_or(actuel)
    };
    let xs: Vec<f32> = autres.iter().flat_map(|o| [o.right(), o.left() - w, o.left(), o.right() - w, o.center().x - w / 2.0]).collect();
    let ys: Vec<f32> = autres.iter().flat_map(|o| [o.bottom(), o.top() - h, o.top(), o.bottom() - h, o.center().y - h / 2.0]).collect();
    Rect::from_min_size(pos2(proche(r.left(), xs), proche(r.top(), ys)), r.size())
}

/// Au lâcher (règle de Windows) : l'écran se colle au bord le plus proche d'un autre écran, sans en
/// chevaucher aucun. Positions entières.
pub fn coller(r: Rect, autres: &[Rect]) -> Rect {
    if autres.is_empty() {
        return Rect::from_min_size(pos2(r.left().round(), r.top().round()), r.size());
    }
    let (w, h) = (r.width(), r.height());
    let mut candidats = Vec::new();
    for o in autres {
        // Le long d'un bord : au moins 1 px de contact.
        let y = r.top().clamp(o.top() - h + 1.0, o.bottom() - 1.0);
        let x = r.left().clamp(o.left() - w + 1.0, o.right() - 1.0);
        candidats.push(pos2(o.right(), y));
        candidats.push(pos2(o.left() - w, y));
        candidats.push(pos2(x, o.bottom()));
        candidats.push(pos2(x, o.top() - h));
    }
    let chevauche = |p: eframe::egui::Pos2| {
        let c = Rect::from_min_size(p, r.size());
        autres.iter().any(|o| {
            let i = c.intersect(*o);
            i.width() > 0.5 && i.height() > 0.5
        })
    };
    candidats
        .into_iter()
        .map(|p| pos2(p.x.round(), p.y.round()))
        .filter(|p| !chevauche(*p))
        .min_by(|a, b| a.distance_sq(r.min).total_cmp(&b.distance_sq(r.min)))
        .map_or(r, |p| Rect::from_min_size(p, r.size()))
}

/// Coin haut gauche de l'ensemble des écrans actifs ramené à (0, 0) : KWin refuse les positions
/// négatives (désactivation d'un écran en erreur).
pub fn normaliser(ecrans: &mut [Ecran]) {
    let actifs = ecrans.iter().filter(|e| e.active);
    let (Some(x0), Some(y0)) = (actifs.clone().map(|e| e.x).min(), actifs.map(|e| e.y).min()) else { return };
    for e in ecrans.iter_mut().filter(|e| e.active) {
        e.x -= x0;
        e.y -= y0;
    }
}

/// Fait de `nom` l'écran principal (priorité 1), les autres suivent dans leur ordre actuel.
pub fn definir_principal(ecrans: &mut [Ecran], nom: &str) {
    let mut ordre: Vec<usize> = (0..ecrans.len()).collect();
    ordre.sort_by_key(|&i| (ecrans[i].nom != nom, ecrans[i].priorite));
    for (rang, i) in ordre.into_iter().enumerate() {
        ecrans[i].priorite = rang as u32 + 1;
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    const JSON: &str = r#"{"outputs":[
        {"name":"HDMI-A-1","connected":true,"enabled":true,"priority":2,"pos":{"x":2048,"y":0},"currentModeId":"1",
         "modes":[{"id":"1","size":{"width":1920,"height":1080},"refreshRate":60.0},{"id":"2","size":{"width":1280,"height":720},"refreshRate":60.0}],
         "preferredModes":["1"],"scale":1.0,"rotation":1},
        {"name":"eDP-1","connected":true,"enabled":true,"priority":1,"pos":{"x":0,"y":0},"currentModeId":"20",
         "modes":[{"id":"20","size":{"width":2560,"height":1600},"refreshRate":240.0},{"id":"21","size":{"width":2560,"height":1600},"refreshRate":60.0}],
         "preferredModes":["20"],"scale":1.25,"rotation":1},
        {"name":"DP-2","connected":false,"enabled":false,"priority":0,"pos":{"x":0,"y":0},"currentModeId":"","modes":[],"scale":1.0,"rotation":1}]}"#;

    #[test]
    fn lecture() {
        let e = lire_json(JSON).unwrap();
        assert_eq!(e.len(), 2);
        assert_eq!(e[0].nom, "eDP-1");
        assert_eq!(e[0].taille(), (2048.0, 1280.0));
        assert_eq!(e[1].rect(), Rect::from_min_size(pos2(2048.0, 0.0), vec2(1920.0, 1080.0)));
        assert_eq!(e[0].frequences(2560, 1600)[0].hz, 240.0);
    }

    #[test]
    fn collage_et_aimant() {
        let edp = Rect::from_min_size(pos2(0.0, 0.0), vec2(2048.0, 1280.0));
        // Lâché en dessous, un peu à droite et décollé : collé sous l'écran du portable.
        let r = coller(Rect::from_min_size(pos2(300.0, 1400.0), vec2(1920.0, 1080.0)), &[edp]);
        assert_eq!(r.min, pos2(300.0, 1280.0));
        // Lâché par-dessus : poussé au bord le plus proche, sans chevauchement.
        let r = coller(Rect::from_min_size(pos2(1900.0, 100.0), vec2(1920.0, 1080.0)), &[edp]);
        assert_eq!(r.min, pos2(2048.0, 100.0));
        // Aimant : à 20 px du bord droit et de l'alignement haut.
        let r = aimanter(Rect::from_min_size(pos2(2068.0, 15.0), vec2(1920.0, 1080.0)), &[edp], 40.0);
        assert_eq!(r.min, pos2(2048.0, 0.0));
    }

    #[test]
    fn commandes() {
        let avant = lire_json(JSON).unwrap();
        let mut apres = avant.clone();
        apres[1].x = 0;
        apres[1].y = 1280;
        apres[1].rotation = Rotation::Gauche;
        definir_principal(&mut apres, "HDMI-A-1");
        normaliser(&mut apres);
        assert_eq!(arguments(&avant, &apres), ["output.eDP-1.priority.2", "output.HDMI-A-1.rotation.left", "output.HDMI-A-1.position.0,1280", "output.HDMI-A-1.priority.1"]);
    }
}
