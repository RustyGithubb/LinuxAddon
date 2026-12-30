//! « Appliquer » : réinstalle, dans un fil à part, les modules touchés par les réglages modifiés
//! (leur `install.sh` relit `~/.config/entraille/theme.json`), puis redémarre Plasma si un widget
//! de Plasma est concerné. Les modules qui demandent sudo sont lancés avec `SUDO_ASKPASS` : le mot de
//! passe est demandé par la fenêtre de KDE (ksshaskpass), jamais par l'app. Un module qui changerait la
//! décoration active n'est jamais lancé : sa commande est affichée, à lancer soi-même.

use std::path::PathBuf;
use std::process::Command;
use std::sync::{Arc, Mutex};

/// Ordre de réinstallation (couleurs et thème Plasma d'abord, widgets ensuite).
const ORDER: &[&str] = &[
    "entraille-couleurs",
    "entraille-plasma",
    "entraille-kvantum",
    "entraille-gtk",
    "entraille-firefox",
    "entraille-curseur",
    "entraille-animations",
    "entraille-verre",
    "entraille-ilot",
    "entraille-dock",
    "entraille-lanceur",
    "entraille-presse-papiers",
    "entraille-alt-tab",
    "entraille-verrouillage",
    "entraille-deconnexion",
    "entraille-chargement",
    "entraille-fenetres",
    "entraille-decoration",
    "entraille-konsole",
    "entraille-editeur",
    "entraille-configuration",
    "entraille-discover",
    "entraille-moniteur",
];

/// Widgets de Plasma : pris en compte au redémarrage de plasmashell seulement.
const PLASMA: &[&str] = &["entraille-ilot", "entraille-dock", "entraille-lanceur", "entraille-presse-papiers"];

/// Jamais lancés par l'app : remplacement de la décoration active (Aurorae).
const MANUAL: &[&str] = &["entraille-fenetres"];

/// Peuvent demander sudo (greffons copiés dans /usr : décoration native, verre, Konsole) : mot de passe par la
/// fenêtre de KDE, demandé seulement si le greffon a changé.
const SUDO: &[&str] = &["entraille-decoration", "entraille-verre", "entraille-konsole"];

/// Fenêtre de mot de passe de KDE (paquet ksshaskpass).
const ASKPASS: &str = "/usr/bin/ksshaskpass";

/// Dossier d'un module du thème (dans le dépôt LinuxAddon).
fn module_dir(name: &str) -> PathBuf {
    PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("../../gui").join(name)
}

/// Ce que demande l'application des modules donnés.
pub struct Plan {
    /// Lancés par l'app, dans l'ordre.
    pub auto: Vec<&'static str>,
    /// Commandes à lancer soi-même.
    pub manual: Vec<(&'static str, String)>,
    /// Redémarrage de Plasma à la fin.
    pub restart_plasma: bool,
    /// Un module demande le mot de passe administrateur.
    pub sudo: bool,
}

impl Plan {
    pub fn new(modules: &[&str]) -> Self {
        let wanted = |m: &&&str| modules.contains(m);
        let auto: Vec<_> = ORDER.iter().filter(wanted).filter(|m| !MANUAL.contains(m)).copied().collect();
        let manual = ORDER
            .iter()
            .filter(wanted)
            .filter(|m| MANUAL.contains(m))
            .map(|m| {
                let dir = module_dir(m);
                let dir = dir.canonicalize().unwrap_or(dir);
                (*m, format!("\"{}/install.sh\"", dir.display()))
            })
            .collect();
        let restart_plasma = auto.iter().any(|m| PLASMA.contains(m));
        let sudo = auto.iter().any(|m| SUDO.contains(m));
        Plan { auto, manual, restart_plasma, sudo }
    }

    /// Redémarrage de Plasma ou commandes manuelles (tests).
    #[cfg(test)]
    pub fn needs_confirm(&self) -> bool {
        self.restart_plasma || !self.manual.is_empty()
    }
}

#[derive(Clone, PartialEq, Debug)]
pub enum Status {
    Waiting,
    Running,
    Done,
    Failed(String),
}

#[derive(Clone)]
pub struct Line {
    pub name: String,
    pub status: Status,
}

/// Résultat de la dernière application (lu par l'interface à chaque image).
#[derive(Default)]
pub struct Applier {
    lines: Arc<Mutex<Vec<Line>>>,
    /// Commandes à lancer soi-même (dernière application).
    pub manual: Vec<(&'static str, String)>,
}

impl Applier {
    pub fn lines(&self) -> Vec<Line> {
        self.lines.lock().map(|l| l.clone()).unwrap_or_default()
    }

    pub fn running(&self) -> bool {
        self.lines().iter().any(|l| matches!(l.status, Status::Waiting | Status::Running))
    }

    /// Lance le plan dans un fil à part ; `ctx` est redessiné à chaque étape.
    pub fn start(&mut self, plan: Plan, ctx: &eframe::egui::Context) {
        let mut lines: Vec<Line> = plan.auto.iter().map(|m| Line { name: m.to_string(), status: Status::Waiting }).collect();
        if plan.restart_plasma {
            lines.push(Line { name: "Plasma".into(), status: Status::Waiting });
        }
        *self.lines.lock().unwrap() = lines;
        self.manual = plan.manual;
        let shared = self.lines.clone();
        let ctx = ctx.clone();
        std::thread::spawn(move || {
            let set = |i: usize, st: Status| {
                if let Ok(mut l) = shared.lock() {
                    l[i].status = st;
                }
                ctx.request_repaint();
            };
            for (i, m) in plan.auto.iter().enumerate() {
                set(i, Status::Running);
                let mut cmd = Command::new("bash");
                cmd.arg("install.sh").current_dir(module_dir(m));
                if SUDO.contains(m) {
                    cmd.env("SUDO_ASKPASS", ASKPASS);
                }
                let out = cmd.output();
                set(i, result(out));
            }
            if plan.restart_plasma {
                let i = plan.auto.len();
                set(i, Status::Running);
                let _ = Command::new("systemctl").args(["--user", "reset-failed", "plasma-plasmashell.service"]).output();
                set(i, result(Command::new("systemctl").args(["--user", "restart", "plasma-plasmashell"]).output()));
            }
        });
    }
}

/// Fin d'une commande : réussite, ou dernière ligne d'erreur.
fn result(out: std::io::Result<std::process::Output>) -> Status {
    match out {
        Ok(o) if o.status.success() => Status::Done,
        Ok(o) => {
            let err = String::from_utf8_lossy(&o.stderr);
            let text = String::from_utf8_lossy(&o.stdout);
            let last = |t: &str| t.lines().rfind(|l| !l.trim().is_empty()).map(|l| l.trim().to_string());
            let last = last(&err).or_else(|| last(&text)).unwrap_or_else(|| "échec".into());
            Status::Failed(last)
        }
        Err(e) => Status::Failed(e.to_string()),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    /// Ordre fixe, modules manuels à part, Plasma seulement pour ses widgets.
    #[test]
    fn plan() {
        let p = Plan::new(&["entraille-dock", "entraille-decoration", "entraille-fenetres", "entraille-couleurs"]);
        assert_eq!(p.auto, ["entraille-couleurs", "entraille-dock", "entraille-decoration"]);
        assert!(p.sudo);
        assert_eq!(p.manual.len(), 1);
        assert!(p.manual[0].1.ends_with("entraille-fenetres/install.sh\""));
        assert!(p.restart_plasma && p.needs_confirm());
        let p = Plan::new(&["entraille-gtk", "entraille-animations"]);
        assert!(!p.restart_plasma && !p.needs_confirm() && !p.sudo);
        assert!(std::path::Path::new(ASKPASS).exists(), "ksshaskpass absent");
        // Un module cité par un réglage mais absent d'ORDER ne serait jamais réinstallé, sans erreur.
        let store = crate::store::Store::load();
        for m in crate::schema::modules_for(&store.keys().collect::<Vec<_>>()) {
            assert!(ORDER.contains(&m), "{m} absent d'ORDER");
        }
        for m in ORDER {
            assert!(module_dir(m).join("install.sh").exists(), "{m}");
        }
    }
}

/// Essai réel sur le système (lancé à la main : `cargo test -- --ignored`) : durée du génie
/// modifiée, appliquée, lue dans kwinrc, puis remise. Les réglages de l'utilisateur sont
/// sauvegardés et restaurés.
#[cfg(test)]
mod essai {
    use super::*;
    use crate::store::{Store, user_path};

    fn appliquer(store: &mut Store, ctx: &eframe::egui::Context) -> Vec<Line> {
        let plan = Plan::new(&crate::schema::modules_for(&store.dirty_keys()));
        assert!(!plan.needs_confirm());
        store.save().unwrap();
        let mut a = Applier::default();
        a.start(plan, ctx);
        while a.running() {
            std::thread::sleep(std::time::Duration::from_millis(100));
        }
        a.lines()
    }

    fn genie() -> String {
        let out = Command::new("kreadconfig6").args(["--file", "kwinrc", "--group", "Effect-magiclamp", "--key", "AnimationDuration"]).output().unwrap();
        String::from_utf8_lossy(&out.stdout).trim().to_string()
    }

    #[test]
    #[ignore]
    fn appliquer_reellement() {
        // Réglages de l'utilisateur restaurés même si l'essai échoue.
        struct Remise(Option<Vec<u8>>);
        impl Drop for Remise {
            fn drop(&mut self) {
                match &self.0 {
                    Some(b) => std::fs::write(user_path(), b).unwrap(),
                    None => std::fs::remove_file(user_path()).unwrap(),
                }
            }
        }
        let _remise = Remise(std::fs::read(user_path()).ok());
        let ctx = eframe::egui::Context::default();
        let mut s = Store::load();
        let reference = s.reference("duree_genie").cloned().unwrap();
        s.set("duree_genie", serde_json::Value::from(470));
        let lignes = appliquer(&mut s, &ctx);
        println!("après 470 : {:?} kwinrc={}", lignes.iter().map(|l| (l.name.clone(), l.status.clone())).collect::<Vec<_>>(), genie());
        assert!(lignes.iter().all(|l| l.status == Status::Done));
        assert_eq!(genie(), "470");
        s.set("duree_genie", reference.clone());
        let lignes = appliquer(&mut s, &ctx);
        assert!(lignes.iter().all(|l| l.status == Status::Done));
        assert_eq!(genie(), reference.to_string());
        println!("remis : kwinrc={}", genie());
    }
}
