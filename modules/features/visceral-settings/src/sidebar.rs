//! Barre de navigation verticale en forme de pilule, flottante à gauche (reprise de NAS et
//! WorkTable) : logo, onglets du thème (Général, Pilule, Dock, Spotlight), et pilule Réglages ⚙️
//! ancrée en bas.

use eframe::egui::{self, Color32, CornerRadius, Margin, Order, Painter, Pos2, Rect, Sense, Shadow, Stroke, vec2};

use crate::app::Tab;
use crate::liquid::Liquid;
use crate::ressort::Ressort;
use crate::theme;

const PILL_WIDTH: f32 = 56.0;
const BUTTON: f32 = 40.0;
const SCREEN_MARGIN: f32 = 16.0;

/// Onglets de la pilule du bas.
const BOTTOM: [Tab; 1] = [Tab::Settings];
/// Hauteur de la pilule du bas (boutons + espacement + marges).
const BOTTOM_H: f32 = BOTTOM.len() as f32 * BUTTON + (BOTTOM.len() as f32 - 1.0) * 8.0 + 16.0;

/// Affiche la barre principale et renvoie l'onglet cliqué.
pub fn show(ctx: &egui::Context, window: Rect, current: Tab) -> Option<Tab> {
    // Hauteur : logo + séparateur + boutons.
    let n = Tab::ALL.len() as f32;
    let inner_h = BUTTON + 17.0 + n * BUTTON + (n - 1.0) * 8.0;
    let pill_h = inner_h + 16.0;
    // Centrée, sans jamais chevaucher la pilule du bas.
    let max_y = window.bottom() - 2.0 * SCREEN_MARGIN - BOTTOM_H - pill_h;
    let y = (window.center().y - pill_h / 2.0).min(max_y).max(window.top() + 36.0);
    let pos = Pos2::new(window.left() + SCREEN_MARGIN, y);

    let mut clicked = None;
    egui::Area::new(egui::Id::unique("vs_sidebar")).order(Order::Foreground).fixed_pos(pos).show(ctx, |ui| {
        pill_frame().show(ui, |ui| {
            ui.set_width(BUTTON);
            ui.spacing_mut().item_spacing.y = 8.0;

            // Logo (fixe).
            let (logo, _) = ui.allocate_exact_size(vec2(BUTTON, BUTTON), Sense::hover());
            paint_logo(ui.painter(), Rect::from_center_size(logo.center(), vec2(28.0, 28.0)), theme::TEXT());

            // Séparateur
            let (sep, _) = ui.allocate_exact_size(vec2(BUTTON, 1.0), Sense::hover());
            ui.painter().hline(sep.x_range().shrink(8.0), sep.center().y, Stroke::new(1.0, theme::BORDER()));

            // La pastille de sélection s'écoule d'un onglet à l'autre.
            let mut hl = Liquid::begin(ui, "sidebar_nav");
            for tab in Tab::ALL {
                if nav_button(ui, tab, tab == current, &mut hl).clicked() {
                    clicked = Some(tab);
                }
            }
            hl.end(ui, theme::TEXT(), BUTTON / 2.0);
        });
    });
    clicked
}

/// Pilule Réglages, ancrée en bas à gauche. `open` : panneau Réglages ouvert (pastille allumée).
/// Renvoie l'onglet cliqué.
pub fn bottom_buttons(ctx: &egui::Context, window: Rect, open: bool) -> Option<Tab> {
    let pos = Pos2::new(window.left() + SCREEN_MARGIN, window.bottom() - SCREEN_MARGIN - BOTTOM_H);
    let mut clicked = None;
    egui::Area::new(egui::Id::unique("vs_settings")).order(Order::Foreground).fixed_pos(pos).show(ctx, |ui| {
        pill_frame().show(ui, |ui| {
            ui.set_width(BUTTON);
            ui.spacing_mut().item_spacing.y = 8.0;
            let mut hl = Liquid::begin(ui, "sidebar_settings");
            for tab in BOTTOM {
                if nav_button(ui, tab, open, &mut hl).clicked() {
                    clicked = Some(tab);
                }
            }
            hl.end(ui, theme::TEXT(), BUTTON / 2.0);
        });
    });
    clicked
}

/// Logo de l'app, dessiné en vectoriel : gros intestin autour de l'intestin grêle. Mêmes tracés que `assets/logo.svg`
/// (point de départ, puis trois points par courbe de Bézier).
const GROS: &[(f32, f32)] = &[
    (88.0, 190.0),
    (70.0, 188.0),
    (70.0, 170.0),
    (72.0, 152.0),
    (74.0, 134.0),
    (70.0, 120.0),
    (71.0, 104.0),
    (72.0, 78.0),
    (86.0, 68.0),
    (108.0, 72.0),
    (122.0, 75.0),
    (134.0, 75.0),
    (148.0, 72.0),
    (172.0, 68.0),
    (185.0, 80.0),
    (185.0, 104.0),
    (185.0, 122.0),
    (181.0, 134.0),
    (184.0, 150.0),
    (187.0, 176.0),
    (172.0, 188.0),
    (152.0, 186.0),
    (136.0, 185.0),
    (128.0, 192.0),
    (128.0, 210.0),
];
const GRELE: &[(f32, f32)] = &[
    (106.0, 101.0),
    (118.0, 97.0),
    (132.0, 105.0),
    (146.0, 100.0),
    (162.0, 97.0),
    (163.0, 121.0),
    (147.0, 121.0),
    (134.0, 121.0),
    (124.0, 117.0),
    (112.0, 121.0),
    (95.0, 124.0),
    (96.0, 143.0),
    (112.0, 142.0),
    (124.0, 141.0),
    (134.0, 138.0),
    (147.0, 141.0),
    (162.0, 144.0),
    (160.0, 163.0),
    (146.0, 162.0),
    (134.0, 161.0),
    (122.0, 158.0),
    (106.0, 163.0),
];

pub fn paint_logo(p: &Painter, r: Rect, color: Color32) {
    // La forme occupe 158 unités de haut, à partir de (49, 61), dans le dessin de 256.
    let k = r.width() / 158.0;
    let at = |(x, y): (f32, f32)| r.min + vec2((x - 49.0) * k, (y - 61.0) * k);
    for (trace, epaisseur) in [(GROS, 17.0), (GRELE, 12.0)] {
        let stroke = Stroke::new(epaisseur * k, color);
        let mut points = vec![at(trace[0])];
        for i in (0..trace.len() - 1).step_by(3) {
            let courbe = [at(trace[i]), at(trace[i + 1]), at(trace[i + 2]), at(trace[i + 3])];
            let b = egui::epaint::CubicBezierShape::from_points_stroke(courbe, false, Color32::TRANSPARENT, stroke);
            points.extend(b.flatten(Some(0.05)).into_iter().skip(1));
        }
        for bout in [points[0], points[points.len() - 1]] {
            p.circle_filled(bout, stroke.width / 2.0, color);
        }
        p.add(egui::Shape::line(points, stroke));
    }
}

fn nav_button(ui: &mut egui::Ui, tab: Tab, active: bool, hl: &mut Liquid) -> egui::Response {
    let (rect, resp) = ui.allocate_exact_size(vec2(BUTTON, BUTTON), Sense::click());
    // Pas de bulle au survol (comme la pilule du thème Entraille).
    let resp = resp.on_hover_cursor(egui::CursorIcon::PointingHand);
    if active {
        hl.target(rect, tab.key());
    }
    let phase = click_phase(ui, tab.key(), resp.clicked());
    let zoom = magnify(ui, tab.key(), resp.hovered());
    paint_button(ui, rect, &resp, hl.coverage(rect), zoom, phase, |p, r, c, a| draw_icon(p, r, tab, c, a));
    resp
}

// --- Effets : animation au clic, loupe façon Dock macOS --------------------------

/// Durée de l'animation de clic d'une icône.
const CLICK_ANIM: f64 = 0.43;
/// Survol (loupe) : ressort vif, sans rebond.
const HOVER_ANIM: Ressort = Ressort { reponse: 0.16, amorti: 1.0 };

/// Avancement (0 → 1) de l'animation de clic de l'icône `key` ; 1 = au repos.
fn click_phase(ui: &egui::Ui, key: &str, clicked: bool) -> f32 {
    let id = egui::Id::unique(("vs_icon_click", key));
    let now = ui.input(|i| i.time);
    if clicked {
        ui.ctx().data_mut(|d| d.insert_temp(id, now));
    }
    let Some(start) = ui.ctx().data(|d| d.get_temp::<f64>(id)) else { return 1.0 };
    let a = ((now - start) / CLICK_ANIM) as f32;
    if a < 1.0 {
        ui.ctx().request_repaint();
        a.max(0.0)
    } else {
        1.0
    }
}

/// Loupe façon Dock macOS, limitée à l'icône survolée.
/// `hovered` : survol réel (pas sous le fond d'un panneau ouvert).
fn magnify(ui: &egui::Ui, key: &str, hovered: bool) -> f32 {
    const MAX: f32 = 0.42;
    let target = if hovered { MAX } else { 0.0 };
    1.0 + HOVER_ANIM.suivre(ui.ctx(), egui::Id::unique(("vs_icon_zoom", key)), target, 0.002)
}

fn pill_frame() -> egui::Frame {
    egui::Frame::new()
        .fill(theme::SIDEBAR_BG())
        .stroke(Stroke::new(1.0, theme::BORDER()))
        .corner_radius(CornerRadius::same((PILL_WIDTH / 2.0) as u8))
        .inner_margin(Margin::same(8))
        .shadow(Shadow { offset: [0, 6], blur: 24, spread: 0, color: Color32::from_black_alpha(140) })
}

fn paint_button(ui: &egui::Ui, rect: Rect, resp: &egui::Response, coverage: f32, zoom: f32, phase: f32, icon: impl FnOnce(&Painter, Rect, Color32, f32)) {
    // `coverage` : part du bouton recouverte par la pastille liquide (l'icône s'inverse).
    let base = if resp.hovered() { theme::TEXT() } else { theme::TEXT_MUTED() };
    let fg = theme::blend(base, theme::BG(), coverage.clamp(0.0, 1.0));
    let painter = ui.painter();
    if resp.hovered() && coverage < 0.5 {
        painter.rect_filled(rect, CornerRadius::same((BUTTON / 2.0) as u8), theme::SURFACE_HI());
    }
    // Petit « enfoncement » au clic, puis loupe : l'icône grossit sur place.
    let press = 1.0 - 0.09 * (std::f32::consts::PI * phase.min(1.0)).sin().max(0.0) * (1.0 - phase).max(0.0).sqrt();
    let size = 18.0 * zoom * press;
    icon(painter, Rect::from_center_size(rect.center(), vec2(size, size)), fg, phase);
}

/// Lissage « ease in-out » pour les animations d'icônes.
fn ease(t: f32) -> f32 {
    let t = t.clamp(0.0, 1.0);
    t * t * (3.0 - 2.0 * t)
}

/// Enveloppe aller-retour : 0 → 1 → 0.
fn bump(t: f32) -> f32 {
    (std::f32::consts::PI * t.clamp(0.0, 1.0)).sin()
}

/// Engrenage : au clic, il tourne d'un huitième de tour.
fn draw_gear(p: &Painter, r: Rect, c: Color32, phase: f32) {
    let center = r.center();
    let rad = r.width() / 2.0;
    let spin = ease(phase) * std::f32::consts::FRAC_PI_8;
    p.circle_stroke(center, rad * 0.62, Stroke::new(1.6, c));
    p.circle_stroke(center, rad * 0.24, Stroke::new(1.6, c));
    for i in 0..8 {
        let a = spin + i as f32 * std::f32::consts::TAU / 8.0;
        let d = vec2(a.cos(), a.sin());
        p.line_segment([center + d * rad * 0.62, center + d * rad], Stroke::new(2.6, c));
    }
}

/// Icônes vectorielles ; `phase` (0 → 1) anime l'icône juste après un clic :
/// général = les boutons des curseurs glissent, pilule = elle s'étire, dock = les icônes
/// sautillent tour à tour, spotlight = la loupe oscille, réglages = l'engrenage tourne.
pub fn draw_icon(p: &Painter, r: Rect, tab: Tab, c: Color32, phase: f32) {
    let w = (r.width() / 18.0).max(0.5);
    let s = Stroke::new(1.6 * w.sqrt(), c);
    match tab {
        Tab::Settings => draw_gear(p, r, c, phase),
        Tab::General => {
            // Trois curseurs : rail et bouton ; au clic, les boutons glissent.
            for (i, at) in [0.3f32, 0.7, 0.45].into_iter().enumerate() {
                let y = r.top() + r.height() * (0.18 + 0.32 * i as f32);
                p.line_segment([Pos2::new(r.left(), y), Pos2::new(r.right(), y)], s);
                let slide = bump((phase - i as f32 * 0.12) / 0.6) * 0.18 * if i % 2 == 0 { 1.0 } else { -1.0 };
                p.circle_filled(Pos2::new(r.left() + r.width() * (at + slide), y), 2.2 * w, c);
            }
        }
        Tab::Pilule => {
            // Pilule de l'îlot sous le bord de l'écran ; au clic, elle s'étire.
            p.line_segment([r.left_top() + vec2(0.0, 1.0 * w), r.right_top() + vec2(0.0, 1.0 * w)], Stroke::new(1.2 * w.sqrt(), c.gamma_multiply(0.7)));
            let half = r.width() * (0.32 + 0.16 * bump(phase));
            let pill = Rect::from_center_size(Pos2::new(r.center().x, r.top() + r.height() * 0.42), vec2(2.0 * half, r.height() * 0.32));
            p.rect_stroke(pill, CornerRadius::same(255), s, egui::StrokeKind::Inside);
        }
        Tab::Dock => {
            // Socle et trois icônes ; au clic, elles sautillent tour à tour.
            let base = Rect::from_min_max(Pos2::new(r.left(), r.bottom() - 6.5 * w), r.max);
            p.rect_stroke(base, CornerRadius::same((2.0 * w) as u8), s, egui::StrokeKind::Inside);
            let side = 4.2 * w;
            for i in 0..3 {
                let hop = bump((phase - i as f32 * 0.15) / 0.5) * 2.5 * w;
                let cx = r.left() + r.width() * (0.2 + 0.3 * i as f32);
                let sq = Rect::from_center_size(Pos2::new(cx, base.top() - side / 2.0 - 1.5 * w - hop), vec2(side, side));
                p.rect_stroke(sq, CornerRadius::same((1.2 * w) as u8), s, egui::StrokeKind::Inside);
            }
        }
        Tab::Ecrans => {
            // Deux écrans côte à côte, pieds en dessous ; au clic, le second glisse vers le premier.
            let pas = bump(phase) * 2.0 * w;
            let a = Rect::from_min_size(r.left_top() + vec2(0.0, 2.0 * w), vec2(r.width() * 0.52, r.height() * 0.5));
            let b = Rect::from_min_size(Pos2::new(r.left() + r.width() * 0.48 - pas, r.top() + r.height() * 0.28), vec2(r.width() * 0.52, r.height() * 0.5));
            for e in [a, b] {
                p.rect_stroke(e, CornerRadius::same((1.5 * w) as u8), s, egui::StrokeKind::Inside);
            }
            p.line_segment([Pos2::new(b.center().x, b.bottom()), Pos2::new(b.center().x, b.bottom() + 3.0 * w)], s);
            p.line_segment([Pos2::new(b.center().x - 3.0 * w, b.bottom() + 3.0 * w), Pos2::new(b.center().x + 3.0 * w, b.bottom() + 3.0 * w)], s);
        }
        Tab::Spotlight => {
            // Loupe ; au clic, elle oscille.
            let tilt = bump(phase) * 0.35 * (phase * std::f32::consts::TAU * 2.0).sin();
            let rot = egui::emath::Rot2::from_angle(tilt);
            let o = r.center();
            let lens = o + rot * vec2(-1.5 * w, -1.5 * w);
            let rad = r.width() * 0.3;
            p.circle_stroke(lens, rad, s);
            let d = rot * vec2(1.0, 1.0).normalized();
            p.line_segment([lens + d * rad, lens + d * (rad + 5.5 * w)], Stroke::new(2.4 * w.sqrt(), c));
        }
    }
}
