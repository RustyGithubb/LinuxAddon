//! Onglet Écrans, inspiré des Paramètres d'affichage de Windows : écrans dessinés à l'échelle, déplacés à
//! la souris (aimantés aux bords et alignements des autres, collés bord à bord au lâcher), réglages de
//! l'écran choisi, « Identifier » (numéro affiché sur chaque écran), « Appliquer » puis « Conserver cette
//! disposition ? » avec retour automatique à l'ancienne au bout de 15 s.

use std::sync::mpsc;
use std::time::{Duration, Instant};

use eframe::egui::{self, Color32, CornerRadius, Pos2, Rect, RichText, Sense, Stroke, Vec2, vec2};

use crate::ecrans::{self, Ecran, Rotation};
use crate::liquid::Liquid;
use crate::{theme, widgets};

/// Délai avant le retour automatique à l'ancienne disposition.
const CONFIRMATION: Duration = Duration::from_secs(15);
/// Durée d'affichage des numéros (« Identifier »).
const IDENTIFICATION: Duration = Duration::from_secs(3);
/// Hauteur de la barre du bas (comme la barre « Appliquer » des autres onglets).
const BAR_H: f32 = 40.0;
/// Distance d'aimantation, en points de l'aperçu.
const AIMANT: f32 = 12.0;
/// Échelles proposées.
const ECHELLES: [f32; 8] = [1.0, 1.25, 1.5, 1.75, 2.0, 2.25, 2.5, 3.0];

/// Passage des coordonnées logiques (KWin) à l'aperçu : `origine + p × echelle`.
#[derive(Clone, Copy)]
struct Vue {
    echelle: f32,
    origine: Pos2,
}

impl Vue {
    fn vers_ecran(&self, r: Rect) -> Rect {
        Rect::from_min_max(self.origine + r.min.to_vec2() * self.echelle, self.origine + r.max.to_vec2() * self.echelle)
    }
}

struct Glisse {
    index: usize,
    /// Point saisi, depuis le coin haut gauche de l'écran (pixels logiques).
    decalage: Vec2,
    /// Aperçu figé pendant le glisser (sinon il se recentre sous la souris).
    vue: Vue,
}

#[derive(Default, PartialEq)]
enum Phase {
    #[default]
    Repos,
    /// kscreen-doctor applique la nouvelle disposition.
    Application,
    /// Appliquée : « Conserver » ou retour automatique.
    Confirmation(Instant),
    /// Retour à l'ancienne disposition.
    Retour,
}

/// État de l'onglet.
#[derive(Default)]
pub struct Ecrans {
    /// Disposition de KWin (dernière lecture).
    origine: Vec<Ecran>,
    /// Disposition modifiée dans l'onglet.
    edition: Vec<Ecran>,
    lu: bool,
    erreur: Option<String>,
    choisi: usize,
    glisse: Option<Glisse>,
    phase: Phase,
    travail: Option<mpsc::Receiver<Result<(), String>>>,
    identifier: Option<Instant>,
}

impl Ecrans {
    fn recharger(&mut self) {
        self.lu = true;
        self.glisse = None;
        match ecrans::lire() {
            Ok(e) => {
                self.origine = e.clone();
                self.edition = e;
                self.erreur = None;
            }
            Err(e) => self.erreur = Some(e),
        }
        self.choisi = self.choisi.min(self.edition.len().saturating_sub(1));
    }

    /// kscreen-doctor dans un fil (une à deux secondes) ; résultat relevé à chaque image.
    fn lancer(&mut self, args: Vec<String>) {
        let (tx, rx) = mpsc::channel();
        std::thread::spawn(move || {
            let _ = tx.send(ecrans::appliquer(&args));
        });
        self.travail = Some(rx);
    }

    fn resultat(&mut self) -> Option<Result<(), String>> {
        let r = self.travail.as_ref()?.try_recv().ok()?;
        self.travail = None;
        Some(r)
    }

    /// Rectangles des autres écrans actifs.
    fn autres(&self, i: usize) -> Vec<Rect> {
        self.edition.iter().enumerate().filter(|(j, e)| *j != i && e.active).map(|(_, e)| e.rect()).collect()
    }

    /// Écran `i` recollé aux autres (après un changement de taille), positions ramenées à (0, 0).
    fn recoller(&mut self, i: usize) {
        if self.edition[i].active {
            let r = ecrans::coller(self.edition[i].rect(), &self.autres(i));
            self.edition[i].x = r.left() as i32;
            self.edition[i].y = r.top() as i32;
        }
        ecrans::normaliser(&mut self.edition);
    }
}

pub fn show(ui: &mut egui::Ui, s: &mut Ecrans, accent: Color32) {
    if !s.lu {
        s.recharger();
    }
    suivre(ui.ctx(), s);
    identifier(ui.ctx(), s);

    let n = s.edition.iter().filter(|e| e.active).count();
    let badge = match n {
        0 | 1 => t!("1 écran actif", "1 active screen").to_string(),
        n => tf!("{n} écrans actifs", "{n} active screens"),
    };
    widgets::page_header_with(ui, t!("Affichage", "Display"), t!("Écrans", "Screens"), |ui| {
        widgets::header_badge(ui, &badge, false);
        ui.with_layout(egui::Layout::right_to_left(egui::Align::Center), |ui| {
            let libre = s.phase == Phase::Repos;
            if ui.add_enabled(libre, egui::Button::new(t!("Actualiser", "Refresh")).corner_radius(CornerRadius::same(10))).clicked() {
                s.recharger();
            }
            if ui.add(egui::Button::new(t!("Identifier", "Identify")).corner_radius(CornerRadius::same(10))).clicked() {
                s.identifier = Some(Instant::now());
            }
        });
    });

    let modifie = s.edition != s.origine;
    let barre = modifie || s.phase != Phase::Repos;
    let cols_h = ui.available_height() - if barre { BAR_H + 12.0 } else { 0.0 };
    ui.scope(|ui| {
        ui.set_max_height(cols_h);
        widgets::pane_columns(ui, &[widgets::SIDE_W], |col, ui| {
            if col == 0 {
                liste(ui, s);
            } else if s.edition.is_empty() {
                let err = s.erreur.clone().unwrap_or_default();
                widgets::empty_state(ui, t!("Écrans illisibles", "Screens unreadable"), &err);
            } else {
                widgets::pane_title(ui, t!("Disposition", "Arrangement"), |_| {});
                if let Some(e) = &s.erreur {
                    ui.label(RichText::new(e).small().color(theme::DANGER()));
                    ui.add_space(6.0);
                }
                let h = (ui.available_height() * 0.5).clamp(160.0, 380.0);
                apercu(ui, s, accent, h);
                ui.add_space(14.0);
                egui::ScrollArea::vertical().auto_shrink([false, false]).id_salt("ecrans_reglages").show(ui, |ui| {
                    reglages(ui, s, accent);
                });
            }
        });
    });
    if barre {
        ui.add_space(12.0);
        bas(ui, s);
    }
}

/// Colonne de gauche : écrans (numéro, nom, état) et aide.
fn liste(ui: &mut egui::Ui, s: &mut Ecrans) {
    widgets::side_label(ui, t!("Écrans", "Screens"));
    let mut hl = Liquid::begin(ui, "ecrans_liste");
    let mut clic = None;
    for (i, e) in s.edition.iter().enumerate() {
        let etat = if !e.active {
            t!(" · désactivé", " · off")
        } else if e.priorite == 1 {
            t!(" · principal", " · main")
        } else {
            ""
        };
        if widgets::nav_row(ui, &format!("{}   {}{}", i + 1, e.nom, etat), None, i == s.choisi, widgets::Tone::Normal, &mut hl, None).clicked() {
            clic = Some(i);
        }
    }
    widgets::nav_end(ui, hl);
    if let Some(i) = clic {
        s.choisi = i;
    }
    ui.add_space(12.0);
    ui.label(
        RichText::new(t!(
            "Glisse un écran pour le placer : il s'aimante aux bords des autres et s'y colle au lâcher. « Appliquer » demande ensuite de conserver la disposition ; sans réponse, l'ancienne revient au bout de 15 s.",
            "Drag a screen to place it: it snaps to the edges of the others. After « Apply », keep the arrangement or the old one comes back after 15 s."
        ))
        .small()
        .color(theme::TEXT_FAINT()),
    );
}

/// Aperçu à l'échelle : un rectangle numéroté par écran actif, déplaçable.
fn apercu(ui: &mut egui::Ui, s: &mut Ecrans, accent: Color32, h: f32) {
    let (zone, _) = ui.allocate_exact_size(vec2(ui.available_width(), h), Sense::hover());
    let p = ui.painter_at(zone);
    p.rect(zone, CornerRadius::same(10), theme::BG(), Stroke::new(1.0, theme::BORDER()), egui::StrokeKind::Inside);

    let actifs: Vec<usize> = (0..s.edition.len()).filter(|&i| s.edition[i].active).collect();
    let Some(cadre) = actifs.iter().map(|&i| s.edition[i].rect()).reduce(|a, b| a.union(b)) else {
        p.text(zone.center(), egui::Align2::CENTER_CENTER, t!("Aucun écran actif", "No active screen"), egui::FontId::proportional(13.0), theme::TEXT_MUTED());
        return;
    };
    let vue = match &s.glisse {
        Some(g) => g.vue,
        None => {
            let marge = 28.0;
            let echelle = ((zone.width() - 2.0 * marge) / cadre.width()).min((zone.height() - 2.0 * marge) / cadre.height());
            Vue { echelle, origine: zone.center() - cadre.center().to_vec2() * echelle }
        }
    };

    for &i in &actifs {
        let tuile = vue.vers_ecran(s.edition[i].rect()).shrink(2.0);
        let id = ui.scope_id().with(("ecran", &s.edition[i].nom));
        let r = ui.interact(tuile, id, Sense::click_and_drag()).on_hover_cursor(egui::CursorIcon::Grab);
        if r.clicked() || r.drag_started() {
            s.choisi = i;
        }
        if r.drag_started() {
            if let Some(pt) = r.interact_pointer_pos() {
                let logique = ((pt - vue.origine) / vue.echelle).to_pos2();
                s.glisse = Some(Glisse { index: i, decalage: logique - s.edition[i].rect().min, vue });
            }
        }
        if r.dragged() {
            if let (Some(g), Some(pt)) = (&s.glisse, r.interact_pointer_pos()) {
                if g.index == i {
                    let logique = ((pt - g.vue.origine) / g.vue.echelle).to_pos2();
                    let voulu = Rect::from_min_size(logique - g.decalage, s.edition[i].rect().size());
                    let place = ecrans::aimanter(voulu, &s.autres(i), AIMANT / g.vue.echelle);
                    s.edition[i].x = place.left().round() as i32;
                    s.edition[i].y = place.top().round() as i32;
                }
            }
        }
        if r.drag_stopped() {
            s.glisse = None;
            s.recoller(i);
        }
    }

    // Dessin après les déplacements de l'image (tuiles à jour), l'écran choisi par-dessus.
    let mut ordre = actifs.clone();
    ordre.sort_by_key(|&i| i == s.choisi);
    for i in ordre {
        let e = &s.edition[i];
        let tuile = vue.vers_ecran(e.rect()).shrink(2.0);
        let choisi = i == s.choisi;
        p.rect(
            tuile,
            CornerRadius::same(6),
            if choisi { theme::SURFACE_HI() } else { theme::SURFACE() },
            if choisi { Stroke::new(2.0, accent) } else { Stroke::new(1.0, theme::BORDER()) },
            egui::StrokeKind::Inside,
        );
        let taille = (tuile.height() * 0.38).clamp(14.0, 44.0);
        p.text(tuile.center() - vec2(0.0, taille * 0.18), egui::Align2::CENTER_CENTER, (i + 1).to_string(), egui::FontId::proportional(taille), theme::TEXT());
        if tuile.height() > 70.0 {
            let (w, h) = e.mode_courant().map_or((0, 0), |m| (m.largeur, m.hauteur));
            p.text(
                Pos2::new(tuile.center().x, tuile.bottom() - 14.0),
                egui::Align2::CENTER_CENTER,
                format!("{} · {w} × {h}", e.nom),
                egui::FontId::proportional(11.0),
                theme::TEXT_MUTED(),
            );
        }
    }
}

/// Ligne de réglage : titre et aide à gauche, commande à droite.
fn ligne(ui: &mut egui::Ui, titre: &str, aide: &str, commande: impl FnOnce(&mut egui::Ui)) {
    ui.horizontal(|ui| {
        ui.vertical(|ui| {
            ui.set_max_width((ui.available_width() - 260.0).max(160.0));
            ui.label(RichText::new(titre).color(theme::TEXT()));
            if !aide.is_empty() {
                ui.label(RichText::new(aide).small().color(theme::TEXT_FAINT()));
            }
        });
        ui.with_layout(egui::Layout::right_to_left(egui::Align::Center), commande);
    });
    ui.add_space(6.0);
    ui.painter().hline(ui.max_rect().x_range(), ui.cursor().top(), Stroke::new(1.0, theme::BORDER()));
    ui.add_space(8.0);
}

/// Réglages de l'écran choisi.
fn reglages(ui: &mut egui::Ui, s: &mut Ecrans, accent: Color32) {
    let i = s.choisi;
    let Some(e) = s.edition.get(i).cloned() else { return };
    ui.label(RichText::new(tf!("Écran {} · {}", "Screen {} · {}", i + 1, e.nom)).strong().color(theme::TEXT()));
    ui.add_space(8.0);

    // Utiliser l'écran : jamais le dernier actif.
    let seul = e.active && s.edition.iter().filter(|x| x.active).count() == 1;
    let mut actif = e.active;
    crate::matiere::interrupteur(ui, &mut actif, t!("Utiliser cet écran", "Use this screen"), t!("Désactivé : l'écran reste noir", "Off: the screen stays black"), accent, !seul);
    if actif != e.active {
        if actif {
            // Rallumé : placé à droite des autres, aligné en haut.
            let droite = s.edition.iter().filter(|x| x.active).map(|x| x.rect().right()).fold(0.0, f32::max);
            s.edition[i].x = droite as i32;
            s.edition[i].y = 0;
        }
        s.edition[i].active = actif;
        if !actif && e.priorite == 1 {
            if let Some(autre) = s.edition.iter().find(|x| x.active).map(|x| x.nom.clone()) {
                ecrans::definir_principal(&mut s.edition, &autre);
            }
        }
        s.recoller(i);
    }
    ui.add_space(6.0);
    let mut principal = e.priorite == 1;
    crate::matiere::interrupteur(
        ui,
        &mut principal,
        t!("Écran principal", "Main screen"),
        t!("Pilule, dock et nouvelles fenêtres s'y ouvrent en premier", "Pill, dock and new windows go there first"),
        accent,
        e.active && e.priorite != 1,
    );
    if principal && e.priorite != 1 {
        ecrans::definir_principal(&mut s.edition, &e.nom);
    }
    ui.add_space(12.0);
    if !e.active {
        return;
    }

    let (lc, hc) = e.mode_courant().map_or((0, 0), |m| (m.largeur, m.hauteur));
    let recommandee = |w: u32, h: u32| e.preferes.iter().any(|id| e.modes.iter().any(|m| &m.id == id && m.largeur == w && m.hauteur == h));
    let nom_res = |w: u32, h: u32| {
        if recommandee(w, h) { tf!("{w} × {h} (recommandée)", "{w} × {h} (recommended)") } else { format!("{w} × {h}") }
    };
    let mut changement = false;
    ligne(ui, t!("Résolution", "Resolution"), "", |ui| {
        egui::ComboBox::from_id_salt(("ecran_res", &e.nom)).selected_text(nom_res(lc, hc)).width(230.0).show_ui(ui, |ui| {
            for (w, h) in e.resolutions() {
                if ui.selectable_label((w, h) == (lc, hc), nom_res(w, h)).clicked() && (w, h) != (lc, hc) {
                    if let Some(m) = e.frequences(w, h).first() {
                        s.edition[i].mode = m.id.clone();
                        changement = true;
                    }
                }
            }
        });
    });
    let hz = e.mode_courant().map_or(0.0, |m| m.hz);
    ligne(ui, t!("Fréquence", "Refresh rate"), "", |ui| {
        egui::ComboBox::from_id_salt(("ecran_hz", &e.nom)).selected_text(format!("{:.0} Hz", hz)).width(230.0).show_ui(ui, |ui| {
            for m in e.frequences(lc, hc) {
                if ui.selectable_label(m.id == e.mode, format!("{:.2} Hz", m.hz)).clicked() {
                    s.edition[i].mode = m.id.clone();
                }
            }
        });
    });
    ligne(ui, t!("Échelle", "Scale"), t!("Taille du texte et des éléments", "Size of text and elements"), |ui| {
        let mut liste: Vec<f32> = ECHELLES.to_vec();
        if !liste.iter().any(|x| (x - e.echelle).abs() < 0.001) {
            liste.push(e.echelle);
            liste.sort_by(f32::total_cmp);
        }
        egui::ComboBox::from_id_salt(("ecran_echelle", &e.nom)).selected_text(format!("{:.0} %", e.echelle * 100.0)).width(230.0).show_ui(ui, |ui| {
            for x in liste {
                if ui.selectable_label((x - e.echelle).abs() < 0.001, format!("{:.0} %", x * 100.0)).clicked() {
                    s.edition[i].echelle = x;
                    changement = true;
                }
            }
        });
    });
    ligne(ui, t!("Orientation", "Orientation"), "", |ui| {
        let mut r = e.rotation;
        let options = [
            (Rotation::Aucune, t!("Paysage", "Landscape")),
            (Rotation::Gauche, t!("Portrait ↺", "Portrait ↺")),
            (Rotation::Inversee, t!("Inversé", "Flipped")),
            (Rotation::Droite, t!("Portrait ↻", "Portrait ↻")),
        ];
        if widgets::segmented(ui, &format!("ecran_rotation_{}", e.nom), &options, &mut r) {
            s.edition[i].rotation = r;
            changement = true;
        }
    });
    if changement {
        s.recoller(i);
    }
}

/// Barre du bas : « Annuler / Appliquer », puis « Conserver cette disposition ? ».
fn bas(ui: &mut egui::Ui, s: &mut Ecrans) {
    let w = ui.available_width();
    ui.allocate_ui_with_layout(vec2(w, BAR_H), egui::Layout::left_to_right(egui::Align::Center), |ui| {
        let bouton = |texte: &str| egui::Button::new(texte).corner_radius(CornerRadius::same(10));
        let plein = |texte: String| egui::Button::new(RichText::new(texte).strong().color(theme::BG())).fill(theme::TEXT()).corner_radius(CornerRadius::same(10));
        match s.phase {
            Phase::Repos => {
                if ui.add(bouton(t!("Annuler", "Cancel")).min_size(vec2(140.0, BAR_H))).clicked() {
                    s.edition = s.origine.clone();
                }
                let reste = ui.available_width();
                if ui.add(plein(t!("Appliquer", "Apply").into()).min_size(vec2(reste, BAR_H))).clicked() {
                    let args = ecrans::arguments(&s.origine, &s.edition);
                    s.erreur = None;
                    s.phase = Phase::Application;
                    s.lancer(args);
                }
            }
            Phase::Application | Phase::Retour => {
                let texte =
                    if s.phase == Phase::Retour { t!("Retour à l'ancienne disposition…", "Restoring the previous arrangement…") } else { t!("Application…", "Applying…") };
                ui.add_enabled(false, bouton(texte).min_size(vec2(w, BAR_H)));
            }
            Phase::Confirmation(depuis) => {
                let reste = CONFIRMATION.saturating_sub(depuis.elapsed()).as_secs() + 1;
                ui.label(
                    RichText::new(tf!("Conserver cette disposition ? Retour à l'ancienne dans {reste} s", "Keep this arrangement? Reverting in {reste} s")).color(theme::TEXT()),
                );
                ui.with_layout(egui::Layout::right_to_left(egui::Align::Center), |ui| {
                    if ui.add(plein(t!("Conserver", "Keep").into()).min_size(vec2(160.0, BAR_H))).clicked() {
                        s.phase = Phase::Repos;
                        s.recharger();
                    }
                    if ui.add(bouton(t!("Rétablir", "Revert")).min_size(vec2(140.0, BAR_H))).clicked() {
                        retour(s);
                    }
                });
            }
        }
    });
}

/// Retour à la disposition lue au départ.
fn retour(s: &mut Ecrans) {
    let args = ecrans::arguments(&s.edition, &s.origine);
    s.phase = Phase::Retour;
    s.lancer(args);
}

/// Avancement de kscreen-doctor et du compte à rebours.
fn suivre(ctx: &egui::Context, s: &mut Ecrans) {
    match s.phase {
        Phase::Application => {
            if let Some(r) = s.resultat() {
                match r {
                    Ok(()) => s.phase = Phase::Confirmation(Instant::now()),
                    Err(e) => {
                        s.erreur = Some(tf!("Disposition refusée : {e}", "Arrangement refused: {e}"));
                        s.phase = Phase::Repos;
                    }
                }
            }
            ctx.request_repaint_after(Duration::from_millis(100));
        }
        Phase::Retour => {
            if let Some(r) = s.resultat() {
                if let Err(e) = r {
                    s.erreur = Some(tf!("Retour impossible : {e}", "Revert failed: {e}"));
                }
                s.phase = Phase::Repos;
                s.recharger();
            }
            ctx.request_repaint_after(Duration::from_millis(100));
        }
        Phase::Confirmation(depuis) => {
            if depuis.elapsed() >= CONFIRMATION {
                retour(s);
            }
            ctx.request_repaint_after(Duration::from_millis(250));
        }
        Phase::Repos => {}
    }
}

/// « Identifier » : grand numéro au centre de chaque écran actif, 3 s (petites fenêtres sans cadre, sans
/// clic, au premier plan).
fn identifier(ctx: &egui::Context, s: &mut Ecrans) {
    let Some(debut) = s.identifier else { return };
    if debut.elapsed() >= IDENTIFICATION {
        s.identifier = None;
        return;
    }
    ctx.request_repaint_after(Duration::from_millis(200));
    const COTE: f32 = 180.0;
    for (i, e) in s.origine.iter().enumerate().filter(|(_, e)| e.active) {
        let centre = e.rect().center();
        let fenetre = egui::ViewportBuilder::default()
            .with_title(tf!("Écran {}", "Screen {}", i + 1))
            .with_decorations(false)
            .with_transparent(true)
            .with_always_on_top()
            .with_taskbar(false)
            .with_mouse_passthrough(true)
            .with_resizable(false)
            .with_position([centre.x - COTE / 2.0, centre.y - COTE / 2.0])
            .with_inner_size([COTE, COTE]);
        let numero = (i + 1).to_string();
        ctx.show_viewport_immediate(egui::ViewportId::from_hash_of(("visceral_identifier", &e.nom)), fenetre, |ctx, _| {
            egui::CentralPanel::no_frame().show(ctx, |ui| {
                let r = ui.max_rect();
                ui.painter().rect(r.shrink(2.0), CornerRadius::same(24), theme::SURFACE(), Stroke::new(1.0, theme::BORDER()), egui::StrokeKind::Inside);
                ui.painter().text(r.center(), egui::Align2::CENTER_CENTER, &numero, egui::FontId::proportional(96.0), theme::TEXT());
            });
        });
    }
}
