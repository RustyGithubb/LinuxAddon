//! Boucle principale : onglet ouvert, pilule de navigation, barre de titre, réglages de l'app.

use eframe::egui::{self, Margin};

use crate::prefs::{Prefs, WindowStyle};
use crate::{sidebar, tabs, theme, titlebar};

/// Onglets : une famille de réglages du thème Entraille chacun (PARAMETRES.md).
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Tab {
    General,
    Pilule,
    Dock,
    Spotlight,
    /// Disposition des écrans (kscreen-doctor), pas un réglage du thème.
    Ecrans,
    /// Pilule ⚙️ : ouvre le panneau Réglages de l'app, jamais l'onglet affiché.
    Settings,
}

impl Tab {
    /// Onglets de la barre principale (Réglages a sa pilule en bas à gauche).
    pub const ALL: [Tab; 5] = [Tab::General, Tab::Pilule, Tab::Dock, Tab::Spotlight, Tab::Ecrans];

    pub fn label(self) -> &'static str {
        match self {
            Tab::General => t!("Général", "General"),
            Tab::Pilule => t!("Pilule", "Pill"),
            Tab::Dock => "Dock",
            Tab::Spotlight => "Spotlight",
            Tab::Ecrans => t!("Écrans", "Screens"),
            Tab::Settings => t!("Réglages", "Settings"),
        }
    }

    /// Identifiant stable (indépendant de la langue) pour les animations.
    pub fn key(self) -> &'static str {
        match self {
            Tab::General => "general",
            Tab::Pilule => "pilule",
            Tab::Dock => "dock",
            Tab::Spotlight => "spotlight",
            Tab::Ecrans => "ecrans",
            Tab::Settings => "settings",
        }
    }
}

pub struct VisceralApp {
    current: Tab,
    /// Panneau Réglages (clic sur la pilule ⚙️).
    settings: tabs::settings::SettingsPanel,
    /// Valeurs du thème Entraille (theme.json).
    store: crate::store::Store,
    /// Dernière application (réinstallation des modules).
    applier: crate::apply::Applier,
    /// Section ouverte dans chaque onglet.
    tabs: tabs::State,
    prefs: Prefs,
    /// Réglages modifiés, pas encore enregistrés : enregistrés quand l'édition est finie (pas à
    /// chaque image), comme dans WorkTable et NAS.
    prefs_dirty: Option<std::time::Instant>,
    /// Matière de la fenêtre pendant que l'app tourne (synchro, flou du système, fond d'écran).
    matiere: crate::matiere::Matiere,
    /// Onglet Écrans (disposition lue et modifiée).
    ecrans: tabs::ecrans::Ecrans,
}

impl VisceralApp {
    pub fn new(ctx: &egui::Context) -> Self {
        let prefs = Prefs::load();
        crate::i18n::set(prefs.language);
        theme::set_theme(ctx, prefs.theme);
        theme::set_fonts(ctx, &prefs.fonts);
        #[allow(unused_mut)]
        let mut app = VisceralApp {
            current: Tab::General,
            settings: Default::default(),
            store: crate::store::Store::load(),
            tabs: Default::default(),
            applier: Default::default(),
            prefs,
            prefs_dirty: None,
            matiere: Default::default(),
            ecrans: Default::default(),
        };
        // Développement, avec VISCERAL_CAPTURE : onglet (VISCERAL_CAPTURE_TAB=<clé>), section ouverte
        // (VISCERAL_CAPTURE_SECTION=<n>) et
        // valeur modifiée sans être appliquée (VISCERAL_CAPTURE_SET=<clé>=<json>).
        #[cfg(debug_assertions)]
        {
            app.tabs.capture_confirm = std::env::var_os("VISCERAL_CAPTURE_CONFIRM").is_some();
            if let Ok(t) = std::env::var("VISCERAL_CAPTURE_TAB") {
                app.current = Tab::ALL.into_iter().find(|x| x.key() == t).unwrap_or(Tab::General);
            }
            if let Some(n) = std::env::var("VISCERAL_CAPTURE_SECTION").ok().and_then(|n| n.parse().ok()) {
                app.tabs.set_section(app.current, n);
            }
            if let Some((k, v)) = std::env::var("VISCERAL_CAPTURE_SET").ok().as_deref().and_then(|e| e.split_once('=')) {
                let v = serde_json::from_str(v).unwrap_or_else(|_| serde_json::Value::String(v.into()));
                app.store.set(k, v);
            }
        }
        app
    }
}

impl eframe::App for VisceralApp {
    /// Fond transparent : les coins arrondis du style macOS Custom laissent voir le bureau.
    fn clear_color(&self, _visuals: &egui::Visuals) -> [f32; 4] {
        [0.0; 4]
    }

    /// Fermeture : dernier enregistrement des réglages.
    fn on_exit(&mut self, _gl: Option<&eframe::glow::Context>) {
        if self.prefs_dirty.take().is_some() {
            self.prefs.save();
        }
    }

    fn ui(&mut self, ui: &mut egui::Ui, frame: &mut eframe::Frame) {
        let window = ui.max_rect();
        crate::liquid::set_settings(ui.ctx(), self.prefs.animation);
        titlebar::apply_system_frame(ui.ctx(), self.prefs.system_frame);
        titlebar::set_mac_style(self.prefs.window_style == WindowStyle::MacCustom);
        let before = self.prefs.clone();

        let margin = Margin { left: theme::CONTENT_LEFT_INSET, right: 32, top: 36, bottom: 32 };
        // Fond : matière de la fenêtre (règle 13), peinte sous le contenu ; le cadre ne garde que le liseré.
        self.matiere.update(ui.ctx(), frame, &self.prefs.matiere);
        self.matiere.peindre(ui.ctx(), ui.painter(), window, titlebar::window_corner(ui.ctx()), &self.prefs.matiere);
        let bg = egui::Frame::new().corner_radius(titlebar::window_corner(ui.ctx())).stroke(titlebar::window_stroke(ui.ctx()));
        let current = self.current;
        egui::CentralPanel::no_frame().frame(bg.inner_margin(margin)).show(ui, |ui| match current {
            // Les Réglages sont un panneau superposé (pilule ⚙️), jamais l'onglet affiché.
            Tab::Settings => {}
            Tab::Ecrans => tabs::ecrans::show(ui, &mut self.ecrans, theme::rgb(self.prefs.theme.palette().accent)),
            tab => tabs::show(ui, tab, &mut self.tabs, &mut self.store, &mut self.applier),
        });

        // Pilules de navigation, au premier plan. ⚙️ ouvre ou ferme le panneau Réglages.
        match sidebar::show(ui.ctx(), window, self.current).or(sidebar::bottom_buttons(ui.ctx(), window, self.settings.is_open())) {
            Some(Tab::Settings) => self.settings.toggle(ui.ctx()),
            Some(t) => self.current = t,
            None => {}
        }
        self.settings.show(ui.ctx(), &mut self.prefs, &self.matiere);
        titlebar::show(ui.ctx(), window);
        #[cfg(debug_assertions)]
        capture(ui.ctx());

        // Réglages modifiés : appliqués tout de suite, puis enregistrés.
        if self.prefs != before {
            if self.prefs.theme != before.theme {
                theme::set_theme(ui.ctx(), self.prefs.theme);
            }
            if self.prefs.fonts != before.fonts {
                theme::set_fonts(ui.ctx(), &self.prefs.fonts);
            }
            crate::i18n::set(self.prefs.language);
            self.prefs_dirty = Some(std::time::Instant::now());
        }
        if let Some(t) = self.prefs_dirty {
            if t.elapsed() >= std::time::Duration::from_millis(500) {
                self.prefs_dirty = None;
                self.prefs.save();
            } else {
                ui.ctx().request_repaint_after(std::time::Duration::from_millis(500));
            }
        }
    }
}

/// Développement : `VISCERAL_CAPTURE=<fichier.png>` enregistre une capture de la fenêtre de l'app
/// (et d'elle seule) 3 s après le lancement, puis ferme l'app. Sert aux vérifications visuelles
/// sans capturer l'écran.
#[cfg(debug_assertions)]
fn capture(ctx: &egui::Context) {
    let Some(path) = std::env::var_os("VISCERAL_CAPTURE") else { return };
    let asked = egui::Id::unique("vs_capture");
    if ctx.data(|d| d.get_temp::<bool>(asked).unwrap_or(false)) {
        return;
    }
    if ctx.input(|i| i.time) < 3.0 {
        ctx.request_repaint_after(std::time::Duration::from_millis(100));
        return;
    }
    ctx.data_mut(|d| d.insert_temp(asked, true));
    let c = ctx.clone();
    ctx.request_screenshot(move |img| {
        let [w, h] = img.size;
        let bytes: Vec<u8> = img.pixels.iter().flat_map(|p| p.to_array()).collect();
        if let Some(buf) = image::RgbaImage::from_raw(w as u32, h as u32, bytes) {
            let _ = buf.save(&path);
        }
        c.send_viewport_cmd(egui::ViewportCommand::Close);
    });
}
