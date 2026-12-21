//! Dernière validation avant « Appliquer » : panneau superposé sur fond flouté (même construction
//! que le panneau Réglages) qui liste les réglages modifiés, les modules réinstallés, le
//! redémarrage de Plasma et les commandes à lancer soi-même. Fermé par Échap, « Retour » ou un clic
//! à côté ; « Appliquer » lance la réinstallation.

use eframe::egui::{self, RichText};
use serde_json::Value;

use crate::apply::{Applier, Plan};
use crate::overlay::{Backdrop, overlay_frame};
use crate::schema;
use crate::store::Store;
use crate::theme;

const BACKDROP: &str = "confirm_backdrop";
const BOX: &str = "confirm_box";

#[derive(Default)]
pub struct ConfirmPanel {
    plan: Option<Plan>,
    bg: Backdrop,
    /// Faire passer le fond devant les pilules (ouverture).
    raise: bool,
}

impl ConfirmPanel {
    pub fn open(&mut self, ctx: &egui::Context, plan: Plan) {
        self.plan = Some(plan);
        self.raise = true;
        self.bg.start(ctx);
    }

    /// Ouvert et pas en train de disparaître.
    pub fn is_open(&self) -> bool {
        self.plan.is_some() && !self.bg.is_closing()
    }

    pub fn show(&mut self, ctx: &egui::Context, store: &mut Store, applier: &mut Applier) {
        let Some(plan) = &self.plan else { return };
        let (k, mut close) = self.bg.show_in(ctx, BACKDROP, egui::Order::Foreground);
        let closing = self.bg.is_closing();
        if !closing && ctx.input_mut(|i| i.consume_key(egui::Modifiers::NONE, egui::Key::Escape)) {
            close = true;
        }
        let mut go = false;
        let screen = ctx.content_rect();
        // Boîte plus étroite que les Réglages : 30 % de marge de chaque côté, même haut (16 %).
        let w = (screen.width() * 0.4).max(460.0);
        let top = screen.top() + screen.height() * 0.16 - (1.0 - k) * 12.0;
        egui::Area::new(egui::Id::unique(BOX)).order(egui::Order::Foreground).fixed_pos(egui::pos2(screen.center().x - w / 2.0, top)).interactable(!closing).show(ctx, |ui| {
            ui.multiply_opacity(k);
            overlay_frame().show(ui, |ui| {
                ui.set_width(w - 28.0);
                ui.label(RichText::new(t!("Thème Entraille", "Entraille theme")).small().color(theme::TEXT_FAINT()));
                ui.label(RichText::new(t!("Appliquer les réglages", "Apply the settings")).font(theme::title_font(18.0)).color(theme::TEXT()));
                ui.add_space(10.0);
                // Réglages modifiés : libellé, ancienne → nouvelle valeur.
                let keys = store.dirty_keys();
                let h = (screen.height() * 0.3).max(80.0);
                egui::ScrollArea::vertical().max_height(h).auto_shrink([false, true]).show(ui, |ui| {
                    for key in &keys {
                        let label = schema::find(key).map(|p| p.label).unwrap_or(key);
                        ui.horizontal(|ui| {
                            ui.add(egui::Label::new(RichText::new(label).color(theme::TEXT())).truncate());
                            ui.with_layout(egui::Layout::right_to_left(egui::Align::Center), |ui| {
                                ui.label(RichText::new(text(store.get(key))).monospace().color(theme::TEXT()));
                                ui.label(RichText::new("→").color(theme::TEXT_FAINT()));
                                ui.label(RichText::new(text(store.saved(key))).monospace().color(theme::TEXT_FAINT()));
                            });
                        });
                    }
                });
                ui.add_space(10.0);
                let mut notes = vec![tf!("Modules réinstallés : {}", "Reinstalled modules: {}", names(&plan.auto))];
                if plan.restart_plasma {
                    notes.push(
                        t!(
                            "Plasma redémarre à la fin (la barre du haut et le dock disparaissent quelques secondes).",
                            "Plasma restarts at the end (top bar and dock vanish for a few seconds)."
                        )
                        .to_string(),
                    );
                }
                if plan.sudo {
                    notes.push(
                        t!(
                            "Mot de passe administrateur demandé par une fenêtre de KDE (décoration), sauf s'il est déjà en mémoire.",
                            "Administrator password asked by a KDE window (decoration), unless already cached."
                        )
                        .to_string(),
                    );
                }
                if !plan.manual.is_empty() {
                    let m: Vec<&str> = plan.manual.iter().map(|(m, _)| *m).collect();
                    notes.push(tf!("À lancer soi-même ensuite (commande affichée) : {}", "To run yourself afterwards (command shown): {}", names(&m)));
                }
                for n in notes {
                    ui.add(egui::Label::new(RichText::new(n).small().color(theme::TEXT_MUTED())).wrap());
                }
                ui.add_space(14.0);
                ui.horizontal(|ui| {
                    let back_w = 120.0;
                    if ui.add_sized([back_w, 36.0], egui::Button::new(t!("Retour", "Back")).corner_radius(egui::CornerRadius::same(10))).clicked() {
                        close = true;
                    }
                    let rest = ui.available_width();
                    let apply =
                        egui::Button::new(RichText::new(t!("Appliquer", "Apply")).strong().color(theme::BG())).fill(theme::TEXT()).corner_radius(egui::CornerRadius::same(10));
                    if ui.add_sized([rest, 36.0], apply).clicked() {
                        go = true;
                    }
                });
            });
        });
        let backdrop = egui::LayerId::new(egui::Order::Foreground, egui::Id::unique(BACKDROP));
        if std::mem::take(&mut self.raise) {
            ctx.move_to_top(backdrop);
        }
        ctx.set_sublayer(backdrop, egui::LayerId::new(egui::Order::Foreground, egui::Id::unique(BOX)));
        if go && !closing {
            if let Some(plan) = self.plan.take() {
                match store.save() {
                    Ok(()) => applier.start(plan, ctx),
                    Err(e) => store.error = Some(e),
                }
            }
            // Le plan est parti : le fond s'efface tout de suite (même fondu inversé).
            self.plan = Some(Plan::new(&[]));
            close = true;
        }
        if close {
            self.bg.close(ctx);
        }
        if self.bg.is_closed() {
            self.plan = None;
            self.bg.clear();
        }
    }
}

/// Noms des modules sans le préfixe « entraille- ».
fn names(modules: &[&str]) -> String {
    if modules.is_empty() {
        return t!("aucun", "none").to_string();
    }
    modules.iter().map(|m| m.trim_start_matches("entraille-")).collect::<Vec<_>>().join(", ")
}

/// Valeur lisible : texte sans guillemets, oui / non.
fn text(v: Option<&Value>) -> String {
    match v {
        Some(Value::String(s)) => s.clone(),
        Some(Value::Bool(b)) => (if *b { t!("Oui", "Yes") } else { t!("Non", "No") }).to_string(),
        Some(v) => v.to_string(),
        None => "—".into(),
    }
}
