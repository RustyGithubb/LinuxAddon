//! Onglets du thème Entraille. Tous organisés comme ceux de WorkTable et NAS : en-tête (sur-titre,
//! titre, info), puis des panneaux pleine hauteur côte à côte (colonne de gauche de 260 px, puis
//! le reste).

pub mod confirm;
pub mod ecrans;
pub mod settings;

use std::collections::{HashMap, HashSet};

use eframe::egui::{self, RichText};
use serde_json::Value;

use crate::app::Tab;
use crate::apply::{Applier, Plan, Status};
use crate::liquid::Liquid;
use crate::schema::{self, Ctrl, Param};
use crate::store::Store;
use crate::{theme, widgets};

/// En-tête d'onglet : sur-titre, titre, et information à côté (en rouge si `alert`).
pub fn header(ui: &mut egui::Ui, overline: &str, title: &str, badge: &str, alert: bool) {
    header_with(ui, overline, title, badge, alert, |_| {});
}

/// `header` avec des actions calées à droite.
fn header_with(ui: &mut egui::Ui, overline: &str, title: &str, badge: &str, alert: bool, right: impl FnOnce(&mut egui::Ui)) {
    widgets::page_header_with(ui, overline, title, |ui| {
        if !badge.is_empty() {
            widgets::header_badge(ui, badge, alert);
        }
        ui.with_layout(egui::Layout::right_to_left(egui::Align::Center), right);
    });
}

/// Section affichée dans chaque onglet, et application en attente de confirmation.
#[derive(Default)]
pub struct State {
    section: HashMap<&'static str, usize>,
    /// Dernière validation : panneau sur fond flouté.
    confirm: confirm::ConfirmPanel,
    /// Capture de développement : ouvrir la dernière validation au lancement.
    #[cfg(debug_assertions)]
    pub capture_confirm: bool,
    /// « Paramètres avancés » dépliés : (onglet, section).
    advanced: HashSet<(&'static str, usize)>,
}

impl State {
    /// Ouvre une section (capture de développement).
    #[cfg(debug_assertions)]
    pub fn set_section(&mut self, tab: Tab, i: usize) {
        self.section.insert(tab.key(), i);
    }
}

/// Onglet du thème : sections à gauche (et résultat de la dernière application), réglages de la
/// section à droite. « Appliquer » en haut à droite dès qu'un réglage est modifié.
pub fn show(ui: &mut egui::Ui, tab: Tab, state: &mut State, store: &mut Store, applier: &mut Applier) {
    let badge = match &store.error {
        Some(_) => t!("theme.json illisible", "theme.json unreadable").to_string(),
        None => match store.custom_count() {
            0 => t!("Valeurs de référence", "Reference values").to_string(),
            1 => t!("1 valeur personnalisée", "1 custom value").to_string(),
            n => tf!("{n} valeurs personnalisées", "{n} custom values"),
        },
    };
    let alert = store.error.is_some();
    header(ui, t!("Thème Entraille", "Entraille theme"), tab.label(), &badge, alert);
    let sections = schema::sections(tab);
    let current = state.section.entry(tab.key()).or_default();
    *current = (*current).min(sections.len().saturating_sub(1));
    let advanced = &mut state.advanced;
    // Barre « Appliquer » en bas, sur toute la largeur, dès qu'un réglage est modifié.
    let bar = applier.running() || !store.dirty_keys().is_empty();
    let cols_h = ui.available_height() - if bar { BAR_H + 12.0 } else { 0.0 };
    ui.scope(|ui| {
        ui.set_max_height(cols_h);
        widgets::pane_columns(ui, &[widgets::SIDE_W], |col, ui| {
            if col == 0 {
                widgets::side_label(ui, t!("Sections", "Sections"));
                let mut hl = Liquid::begin(ui, ("sections", tab.key()));
                for (i, sec) in sections.iter().enumerate() {
                    if widgets::nav_row(ui, sec.title, Some(sec.params.len()), i == *current, widgets::Tone::Normal, &mut hl, None).clicked() {
                        *current = i;
                    }
                }
                widgets::nav_end(ui, hl);
                results(ui, applier);
            } else if let Some(err) = &store.error {
                widgets::empty_state(ui, t!("Impossible de lire les réglages du thème", "Cannot read the theme settings"), err);
            } else if let Some(sec) = sections.get(*current) {
                widgets::pane_title(ui, sec.title, |_| {});
                egui::ScrollArea::vertical().auto_shrink([false, false]).id_salt(("reglages", tab.key(), *current)).show(ui, |ui| {
                    // Premier plan : éléments majeurs ; le reste sous « Paramètres avancés » (fermé par défaut).
                    let (main, more): (Vec<&Param>, Vec<&Param>) = sec.params.iter().partition(|p| is_primary(p, store));
                    for (i, param) in main.iter().enumerate() {
                        if i > 0 {
                            separator(ui);
                        }
                        row(ui, param, store);
                    }
                    if !more.is_empty() {
                        if !main.is_empty() {
                            ui.add_space(14.0);
                        }
                        let key = (tab.key(), *current);
                        let open = advanced.contains(&key);
                        let modified = more.iter().filter(|p| p.key.is_some_and(|k| store.is_custom(k) || store.is_dirty(k))).count();
                        if advanced_header(ui, open, more.len(), modified).clicked() {
                            if open {
                                advanced.remove(&key);
                            } else {
                                advanced.insert(key);
                            }
                        }
                        if open {
                            for (i, param) in more.iter().enumerate() {
                                if i > 0 || !main.is_empty() {
                                    separator(ui);
                                }
                                row(ui, param, store);
                            }
                        }
                    }
                });
            } else {
                widgets::empty_state(ui, t!("Réglages à venir", "Settings coming"), t!("Cet onglet est décrit à une étape suivante", "This tab is described in a later step"));
            }
        });
    });
    if bar {
        ui.add_space(12.0);
        apply_bar(ui, state, store, applier);
    }
    #[cfg(debug_assertions)]
    if state.capture_confirm && ui.input(|i| i.time) > 1.0 && !store.dirty_keys().is_empty() {
        state.capture_confirm = false;
        let plan = Plan::new(&schema::modules_for(&store.dirty_keys()));
        state.confirm.open(ui.ctx(), plan);
    }
    state.confirm.show(ui.ctx(), store, applier);
}

/// Hauteur de la barre « Appliquer ».
const BAR_H: f32 = 40.0;

/// Barre du bas : « Annuler » puis « Appliquer (n) » sur le reste de la largeur ; pendant
/// l'application, l'avancement. « Appliquer » ouvre la dernière validation (panneau flouté).
fn apply_bar(ui: &mut egui::Ui, state: &mut State, store: &mut Store, applier: &mut Applier) {
    let w = ui.available_width();
    ui.allocate_ui_with_layout(egui::vec2(w, BAR_H), egui::Layout::left_to_right(egui::Align::Center), |ui| {
        if applier.running() {
            let b = egui::Button::new(RichText::new(t!("Application en cours…", "Applying…")).color(theme::TEXT_MUTED())).corner_radius(egui::CornerRadius::same(10));
            ui.add_enabled(false, b.min_size(egui::vec2(w, BAR_H)));
            return;
        }
        let dirty = store.dirty_keys().len();
        if ui.add(egui::Button::new(t!("Annuler", "Cancel")).corner_radius(egui::CornerRadius::same(10)).min_size(egui::vec2(140.0, BAR_H))).clicked() {
            store.revert();
        }
        let rest = ui.available_width();
        let apply = egui::Button::new(RichText::new(tf!("Appliquer ({dirty})", "Apply ({dirty})")).strong().color(theme::BG()))
            .fill(theme::TEXT())
            .corner_radius(egui::CornerRadius::same(10))
            .min_size(egui::vec2(rest, BAR_H));
        if ui.add(apply).clicked() && !state.confirm.is_open() {
            let plan = Plan::new(&schema::modules_for(&store.dirty_keys()));
            state.confirm.open(ui.ctx(), plan);
        }
    });
}

/// Résultat de la dernière application, sous les sections : une ligne par module.
fn results(ui: &mut egui::Ui, applier: &Applier) {
    let lines = applier.lines();
    if lines.is_empty() && applier.manual.is_empty() {
        return;
    }
    ui.add_space(16.0);
    widgets::side_label(ui, t!("Application", "Apply"));
    for l in &lines {
        ui.horizontal(|ui| {
            let (r, _) = ui.allocate_exact_size(egui::vec2(8.0, 8.0), egui::Sense::hover());
            let p = ui.painter();
            match &l.status {
                Status::Waiting => p.circle_stroke(r.center(), 3.5, egui::Stroke::new(1.0, theme::TEXT_FAINT())),
                Status::Running => p.circle_filled(r.center(), 3.5, theme::TEXT_MUTED()),
                Status::Done => p.circle_filled(r.center(), 3.5, theme::TEXT()),
                Status::Failed(_) => p.circle_filled(r.center(), 3.5, theme::DANGER()),
            };
            let color = if matches!(l.status, Status::Waiting) { theme::TEXT_FAINT() } else { theme::TEXT_MUTED() };
            ui.add(egui::Label::new(RichText::new(l.name.trim_start_matches("entraille-")).color(color)).truncate());
        });
        if let Status::Failed(e) = &l.status {
            ui.add(egui::Label::new(RichText::new(e).small().color(theme::DANGER())).wrap());
        }
    }
    for (name, cmd) in &applier.manual {
        ui.add_space(6.0);
        ui.label(RichText::new(tf!("{} : à lancer soi-même", "{}: run it yourself", name.trim_start_matches("entraille-"))).small().color(theme::TEXT_MUTED()));
        ui.horizontal(|ui| {
            if ui.small_button(t!("Copier", "Copy")).clicked() {
                ui.ctx().copy_text(cmd.clone());
            }
            ui.add(egui::Label::new(RichText::new(cmd).small().monospace().color(theme::TEXT_FAINT())).truncate());
        });
    }
}

/// Réglage de premier plan : élément majeur (liste `MAJEURS` du schéma), migré.
fn is_primary(param: &Param, store: &Store) -> bool {
    param.key.is_some_and(|k| store.get(k).is_some() && schema::is_major(k))
}

/// En-tête dépliable « Paramètres avancés » : chevron, nombre de réglages, réglages modifiés.
fn advanced_header(ui: &mut egui::Ui, open: bool, count: usize, modified: usize) -> egui::Response {
    let (rect, resp) = ui.allocate_exact_size(egui::vec2(ui.available_width(), 32.0), egui::Sense::click());
    let resp = resp.on_hover_cursor(egui::CursorIcon::PointingHand);
    let p = ui.painter();
    if resp.hovered() {
        p.rect_filled(rect, egui::CornerRadius::same(8), theme::overlay(7));
    }
    // Chevron dessiné : ▸ fermé, ▾ ouvert.
    let c = egui::pos2(rect.left() + 14.0, rect.center().y);
    let pts = if open {
        vec![c + egui::vec2(-4.0, -2.0), c + egui::vec2(0.0, 2.5), c + egui::vec2(4.0, -2.0)]
    } else {
        vec![c + egui::vec2(-2.0, -4.0), c + egui::vec2(2.5, 0.0), c + egui::vec2(-2.0, 4.0)]
    };
    p.add(egui::Shape::line(pts, egui::Stroke::new(1.5, theme::TEXT_MUTED())));
    let mut text = tf!("Paramètres avancés · {count}", "Advanced settings · {count}");
    match modified {
        0 => {}
        1 => text.push_str(t!(" · 1 modifié", " · 1 changed")),
        n => text.push_str(&tf!(" · {n} modifiés", " · {n} changed")),
    }
    p.text(egui::pos2(rect.left() + 28.0, rect.center().y), egui::Align2::LEFT_CENTER, text, egui::FontId::proportional(14.0), theme::TEXT_MUTED());
    resp
}

/// Filet entre deux réglages.
fn separator(ui: &mut egui::Ui) {
    ui.add_space(6.0);
    ui.painter().hline(ui.max_rect().x_range(), ui.cursor().top(), egui::Stroke::new(1.0, theme::BORDER()));
    ui.add_space(6.0);
}

/// Ligne d'un réglage : libellé et aide (avec le mode d'application) à gauche, contrôle à droite
/// (et « ↺ » qui rend la valeur de référence). Pas encore migré dans theme.json : grisé, valeur fixe.
fn row(ui: &mut egui::Ui, param: &Param, store: &mut Store) {
    let migrated = param.key.is_some_and(|k| store.get(k).is_some());
    // Contrôle calé à droite d'abord ; le texte prend la place qui reste (tronqué, jamais élargi).
    let size = egui::vec2(ui.available_width(), 40.0);
    let rect = ui
        .allocate_ui_with_layout(size, egui::Layout::right_to_left(egui::Align::Center), |ui| {
            match param.key {
                Some(key) if migrated => {
                    // Place du « ↺ » toujours réservée (contrôles alignés).
                    let custom = store.is_custom(key);
                    let reset = ui.add_visible(custom, egui::Button::new(RichText::new("↺").color(theme::TEXT_MUTED())).frame(false).min_size(egui::vec2(20.0, 20.0)));
                    if custom
                        && reset.on_hover_text(t!("Valeur de référence", "Reference value")).clicked()
                        && let Some(v) = store.reference(key).cloned()
                    {
                        store.set(key, v);
                    }
                    if let Some(v) = control(ui, key, param.ctrl, store.get(key).cloned().unwrap_or_default()) {
                        store.set(key, v);
                    }
                }
                _ => {
                    ui.label(RichText::new(param.fixed).color(theme::TEXT_FAINT()));
                }
            }
            ui.add_space(16.0);
            ui.with_layout(egui::Layout::left_to_right(egui::Align::Center), |ui| {
                // Point : valeur modifiée, pas encore appliquée. Place toujours réservée.
                let (dot, _) = ui.allocate_exact_size(egui::vec2(6.0, 6.0), egui::Sense::hover());
                if param.key.is_some_and(|k| store.is_dirty(k)) {
                    ui.painter().circle_filled(dot.center(), 3.0, theme::TEXT());
                }
                ui.vertical(|ui| {
                    let color = if migrated { theme::TEXT() } else { theme::TEXT_FAINT() };
                    ui.add(egui::Label::new(RichText::new(param.label).color(color)).truncate());
                    let mut hint = format!("{} · {}", param.hint, param.apply.label());
                    if !migrated {
                        hint.push_str(t!(" · pas encore migré", " · not migrated yet"));
                    }
                    ui.add(egui::Label::new(RichText::new(hint).small().color(theme::TEXT_FAINT())).truncate());
                });
            });
        })
        .response
        .rect;
    // Modifié, pas encore appliqué : cadre orange léger autour de la ligne.
    if param.key.is_some_and(|k| store.is_dirty(k)) {
        let r = rect.expand2(egui::vec2(8.0, 3.0));
        let o = theme::MODIFIED();
        ui.painter().rect_filled(r, egui::CornerRadius::same(8), o.gamma_multiply(0.06));
        ui.painter().rect_stroke(r, egui::CornerRadius::same(8), egui::Stroke::new(1.0, o.gamma_multiply(0.7)), egui::StrokeKind::Inside);
    }
}

/// Largeur des contrôles (curseur, liste, texte).
const CTRL_W: f32 = 180.0;

/// Contrôle d'un réglage (dans une mise en page de droite à gauche). Renvoie la nouvelle valeur.
fn control(ui: &mut egui::Ui, key: &str, ctrl: Ctrl, v: Value) -> Option<Value> {
    match ctrl {
        Ctrl::Color => {
            let hex = v.as_str().unwrap_or("#808080").to_string();
            let mut out = None;
            ui.label(RichText::new(&hex).monospace().color(theme::TEXT_MUTED()));
            let c = parse_color(&hex);
            let mut rgb = [c.r(), c.g(), c.b()];
            if egui::color_picker::color_edit_button_srgb(ui, &mut rgb).changed() {
                out = Some(Value::String(format!("#{:02x}{:02x}{:02x}", rgb[0], rgb[1], rgb[2])));
            }
            out
        }
        Ctrl::Slider { min, max, step, unit, decimals } => {
            let mut x = v.as_f64().unwrap_or(min);
            ui.spacing_mut().slider_width = CTRL_W;
            let resp = ui.add(egui::Slider::new(&mut x, min..=max).step_by(step).suffix(unit).fixed_decimals(decimals));
            resp.changed().then(|| if decimals == 0 { Value::from(x.round() as i64) } else { Value::from((x * 100.0).round() / 100.0) })
        }
        Ctrl::Toggle => {
            let mut b = v.as_bool().unwrap_or(false);
            widgets::segmented(ui, key, &[(false, t!("Non", "No")), (true, t!("Oui", "Yes"))], &mut b).then_some(Value::Bool(b))
        }
        Ctrl::Choice(options) => {
            let mut s = v.as_str().unwrap_or_default().to_string();
            let before = s.clone();
            egui::ComboBox::from_id_salt(("choix", key)).selected_text(&s).width(CTRL_W).show_ui(ui, |ui| {
                for o in options {
                    ui.selectable_value(&mut s, o.to_string(), *o);
                }
            });
            (s != before).then_some(Value::String(s))
        }
        Ctrl::Text => {
            let mut s = v.as_str().unwrap_or_default().to_string();
            ui.add(egui::TextEdit::singleline(&mut s).desired_width(CTRL_W)).changed().then_some(Value::String(s))
        }
    }
}

/// « #rrggbb » → couleur (gris neutre si illisible).
pub fn parse_color(hex: &str) -> egui::Color32 {
    let h = hex.trim_start_matches('#');
    let c = |i: usize| h.get(i..i + 2).and_then(|x| u8::from_str_radix(x, 16).ok()).unwrap_or(128);
    egui::Color32::from_rgb(c(0), c(2), c(4))
}
