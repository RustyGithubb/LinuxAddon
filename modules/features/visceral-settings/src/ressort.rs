//! Ressort commun du thème Entraille (même modèle que `entraille-variables/qml/Ressort.qml`) : il garde sa
//! vitesse quand la cible change en cours de route.
//!
//! Formule reprise de la bibliothèque « motion » de Smooth (github.com/fursonek/smooth), MIT / Apache 2.0.

use eframe::egui;

/// `reponse` : durée d'une oscillation en secondes ; `amorti` : 1 = aucun rebond.
#[derive(Clone, Copy)]
pub struct Ressort {
    pub reponse: f32,
    pub amorti: f32,
}

impl Ressort {
    /// Écart à la cible et vitesse après `dt` secondes (solution exacte, indépendante de la cadence).
    pub fn avancer(self, ecart: f32, vitesse: f32, dt: f32) -> (f32, f32) {
        let w = std::f32::consts::TAU / self.reponse.max(0.001);
        let z = self.amorti.clamp(0.05, 1.0);
        let e = (-z * w * dt).exp();
        if z > 0.999 {
            let c = vitesse + w * ecart;
            return ((ecart + c * dt) * e, (c - w * (ecart + c * dt)) * e);
        }
        let wd = w * (1.0 - z * z).sqrt();
        let b = (vitesse + z * w * ecart) / wd;
        let (s, c) = (wd * dt).sin_cos();
        let x = e * (ecart * c + b * s);
        (x, -z * w * x + e * wd * (b * c - ecart * s))
    }

    /// Valeur animée vers `cible`, mémorisée sous `id` ; redemande une image tant qu'elle bouge.
    /// À appeler une fois par image.
    pub fn suivre(self, ctx: &egui::Context, id: egui::Id, cible: f32, seuil: f32) -> f32 {
        let (valeur, vitesse) = ctx.data(|d| d.get_temp::<(f32, f32)>(id)).unwrap_or((cible, 0.0));
        if valeur == cible && vitesse == 0.0 {
            ctx.data_mut(|d| d.insert_temp(id, (cible, 0.0f32)));
            return cible;
        }
        let dt = ctx.input(|i| i.stable_dt).min(0.05);
        let (x, v) = self.avancer(valeur - cible, vitesse, dt);
        let suite = if x.abs() < seuil && v.abs() < seuil * 20.0 { (cible, 0.0) } else { (cible + x, v) };
        ctx.data_mut(|d| d.insert_temp(id, suite));
        ctx.request_repaint();
        suite.0
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn meme_trajectoire_a_toute_cadence() {
        for amorti in [0.72, 1.0] {
            let r = Ressort { reponse: 0.34, amorti };
            let direct = r.avancer(-100.0, 300.0, 0.2);
            let mut pas = (-100.0, 300.0);
            for _ in 0..48 {
                pas = r.avancer(pas.0, pas.1, 0.2 / 48.0);
            }
            assert!((direct.0 - pas.0).abs() < 0.01, "{direct:?} {pas:?}");
        }
    }

    #[test]
    fn sans_rebond_ne_depasse_pas() {
        let r = Ressort { reponse: 0.34, amorti: 1.0 };
        assert!((0..200).all(|i| r.avancer(-100.0, 0.0, i as f32 * 0.005).0 <= 0.0));
    }
}
