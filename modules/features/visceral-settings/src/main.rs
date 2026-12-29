//! Visceral Settings : réglages du thème Entraille (KDE Plasma, Rocky Linux).
//! Structure et DA reprises de la console NAS et de WorkTable.

#![cfg_attr(not(debug_assertions), windows_subsystem = "windows")]

#[macro_use]
mod i18n;
mod app;
mod apply;
mod ecrans;
mod liquid;
// Fichier partagé tel quel entre les apps egui : gardé identique à ses copies, style compris.
#[rustfmt::skip]
#[allow(clippy::derivable_impls, clippy::collapsible_if, clippy::type_complexity)]
mod matiere;
mod overlay;
mod prefs;
mod ressort;
mod schema;
mod sidebar;
mod store;
mod tabs;
mod theme;
mod titlebar;
mod widgets;

fn main() -> eframe::Result<()> {
    let options = eframe::NativeOptions {
        viewport: eframe::egui::ViewportBuilder::default()
            .with_title("Visceral Settings")
            .with_inner_size([1180.0, 760.0])
            .with_min_inner_size([820.0, 540.0])
            // Tampon d'image avec transparence : coins arrondis du style macOS Custom.
            .with_transparent(true)
            // Pas de barre de titre du système : l'app dessine la sienne (déplacement, boutons, bords).
            // Option « Fusionner avec le système » : cadre du système rétabli au chargement des
            // préférences (`titlebar::apply_system_frame`).
            .with_decorations(false)
            .with_icon(eframe::icon_data::from_png_bytes(include_bytes!("../assets/logo.png")).unwrap_or_default())
            // Identifiant de la fenêtre, relié au lanceur visceral-settings.desktop (install.sh).
            .with_app_id("VisceralSettings"),
        renderer: eframe::Renderer::Glow,
        // X11 (XWayland sous Wayland), comme WorkTable et NAS : sous Wayland, la barre de titre de
        // l'app (déplacement) et la saisie sont peu fiables. Sans X11 (`DISPLAY` absent) ou avec
        // `VISCERAL_WAYLAND=1`, winit choisit seul.
        event_loop_builder: (std::env::var_os("VISCERAL_WAYLAND").is_none() && std::env::var_os("DISPLAY").is_some()).then(|| {
            Box::new(|b: &mut winit::event_loop::EventLoopBuilder<eframe::UserEvent>| {
                use winit::platform::x11::EventLoopBuilderExtX11;
                b.with_x11();
            }) as eframe::EventLoopBuilderHook
        }),
        ..Default::default()
    };
    eframe::run_native(
        "Visceral Settings",
        options,
        Box::new(|cc| {
            theme::apply(&cc.egui_ctx);
            Ok(Box::new(app::VisceralApp::new(&cc.egui_ctx)))
        }),
    )
}
