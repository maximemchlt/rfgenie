//! The settings window: laid out as the one of Burn My Windows (prefs.js and resources/ui/adw there). The effects'
//! pages come from bmw/effects.json. Its look is rustyfiles' (look.json, see docs/addons.md there; the sizes are those of its own
//! settings). It is a process of its own: every change is saved, and the program in the background told.

use crate::config::{self, tr, ANIMATION, APP, COLORS, PLAN, POWER, PRIORITY, Profile, Store, WINDOW};
use eframe::egui::{self, Align2, Color32, CornerRadius, CursorIcon, FontFamily, FontId, Id, Key, Pos2, Rect, Response, Sense, Stroke, StrokeKind, Ui, Vec2, ViewportCommand, pos2, vec2};
use serde_json::{Value, json};
use std::time::{Duration, Instant};
use windows::Win32::Foundation::*;
use windows::Win32::Graphics::Dwm::*;
use windows::Win32::System::Threading::*;
use windows::Win32::UI::Input::KeyboardAndMouse::{GetAsyncKeyState, VK_LBUTTON};
use windows::Win32::UI::Shell::ShellExecuteW;
use windows::Win32::UI::WindowsAndMessaging::*;
use windows::core::{BOOL, HSTRING, w};

const TITLE: &str = "rfgenie: window animations";
const HOME: &str = "https://github.com/Schneegans/Burn-My-Windows";

const ANIMATIONS: [&str; 5] = ["Any", "Window opens", "Window closes", "Window is minimized", "Minimized window returns"];
const WINDOWS: [&str; 3] = ["Any", "Normal windows", "Dialogs"];
const SCHEMES: [&str; 3] = ["Any ", "Light theme", "Dark theme"];
const POWERS: [&str; 3] = ["Any ", "On battery", "Plugged in"];
const PLANS: [&str; 6] = ["Any ", "Power saver", "Balanced mode", "Performance mode", "Power saver or balanced", "Balanced or performance"];

/// A title bar as dark as the rest of the user's windows.
pub fn dark_title(h: HWND) {
    let dark = BOOL::from(config::dark());
    let _ = unsafe { DwmSetWindowAttribute(h, DWMWA_USE_IMMERSIVE_DARK_MODE, (&raw const dark).cast(), 4) };
}

fn open(what: &str) {
    unsafe { ShellExecuteW(None, w!("open"), &HSTRING::from(what), None, None, SW_SHOWNORMAL) };
}

/// The name of a profile is what it is for.
fn name(p: &Profile) -> String {
    let mut parts = vec![p.text(APP)];
    for (key, list) in [(ANIMATION, &ANIMATIONS[..]), (WINDOW, &WINDOWS), (COLORS, &SCHEMES), (POWER, &POWERS), (PLAN, &PLANS)] {
        parts.push(match p.number(key) as usize {
            0 => String::new(),
            i => tr(list.get(i).unwrap_or(&"?")).to_string(),
        });
    }
    if p.on(PRIORITY) {
        parts.push(tr("High priority").into());
    }
    parts.retain(|p| !p.is_empty());
    if parts.is_empty() { tr("Standard profile").into() } else { parts.join(" · ") }
}

/// rustyfiles' colours, those that are over the window's material with their alpha.
#[derive(Clone, PartialEq)]
struct Look {
    dark: bool,
    material: String,
    font: String,
    korean: bool,
    title: String,
    zoom: f32,
    window: Color32,
    content: Color32,
    card: Color32,
    text: Color32,
    dim: Color32,
    faint: Color32,
    border: Color32,
    line: Color32,
    accent: Color32,
    on_accent: Color32,
    hover: Color32,
    pressed: Color32,
    danger: Color32,
}

fn hex(s: &str) -> Option<Color32> {
    let s = s.strip_prefix('#').filter(|s| s.is_ascii())?;
    let part = |i: usize| s.get(i..i + 2).and_then(|b| u8::from_str_radix(b, 16).ok());
    Some(Color32::from_rgba_unmultiplied(part(0)?, part(2)?, part(4)?, if s.len() > 6 { part(6)? } else { 255 }))
}

/// rustyfiles names it when it starts an add-on; otherwise it is above the version's folder, or where rustyfiles puts add-ons.
fn look_file() -> std::path::PathBuf {
    let above = || std::env::current_exe().ok()?.ancestors().nth(3).map(|d| d.join("look.json")).filter(|f| f.exists());
    let usual = || std::path::PathBuf::from(std::env::var_os("LOCALAPPDATA").unwrap_or_default()).join("rustyfiles-addons").join("look.json");
    std::env::var_os("RUSTYFILES_LOOK").map(Into::into).or_else(above).unwrap_or_else(usual)
}

/// What rustyfiles says it looks like; without it (or for what it leaves out), its dark or light theme, as Windows is.
fn look(saved: &str) -> Look {
    let file: Value = std::fs::read(look_file()).ok().and_then(|b| serde_json::from_slice(&b).ok()).unwrap_or_default();
    config::speak(crate::language::preferred(saved, file["language"].as_str()));
    let mut look = look_of(&file, config::dark());
    look.korean = config::korean();
    look.title = tr(TITLE).into();
    look
}

/// The language rustyfiles asks its add-ons to speak, if it says one.
fn look_language() -> Option<String> {
    let file: Value = std::fs::read(look_file()).ok().and_then(|b| serde_json::from_slice(&b).ok()).unwrap_or_default();
    file["language"].as_str().map(str::to_string)
}

/// Before any text is needed: rfgenie's own setting wins, "auto" follows rustyfiles, else Windows.
pub fn speak() {
    let saved = Store::load().language;
    config::speak(crate::language::preferred(&saved, look_language().as_deref()));
}

fn look_of(file: &Value, windows_dark: bool) -> Look {
    let dark = file["theme"].as_str().map_or(windows_dark, |t| t != "light");
    let color = |name: &str, in_dark: &str, in_light: &str| file["colors"][name].as_str().and_then(hex).or_else(|| hex(if dark { in_dark } else { in_light })).unwrap_or_default();
    Look {
        dark,
        material: file["material"].as_str().unwrap_or("mica").into(),
        font: file["font"].as_str().unwrap_or("Segoe UI Variable Text").into(),
        korean: false,
        title: TITLE.into(),
        zoom: (file["text_percent"].as_f64().unwrap_or(100.0) as f32 / 100.0).clamp(0.5, 2.0),
        window: color("window", "#20202066", "#F3F3F366"),
        content: color("content", "#14141473", "#FFFFFF80"),
        card: color("card", "#2C2C2C", "#FFFFFF"),
        text: color("text", "#FFFFFFF0", "#000000E6"),
        dim: color("text_secondary", "#FFFFFFB3", "#0000009E"),
        faint: color("text_tertiary", "#FFFFFF75", "#00000072"),
        border: color("border", "#FFFFFF14", "#00000014"),
        line: color("divider", "#FFFFFF12", "#00000012"),
        accent: color("accent", "#60CDFF", "#005FB8"),
        on_accent: color("accent_text", "#000000E6", "#FFFFFF"),
        hover: color("hover", "#FFFFFF0F", "#0000000A"),
        pressed: color("pressed", "#FFFFFF1A", "#00000014"),
        danger: color("danger", "#FF99A4", "#C42B1C"),
    }
}

fn plain(size: f32) -> FontId {
    FontId::proportional(size)
}
fn bold(size: f32) -> FontId {
    FontId::new(size, FontFamily::Name("bold".into()))
}
fn icons(size: f32) -> FontId {
    FontId::new(size, FontFamily::Name("icons".into()))
}

// Segoe Fluent Icons
const HEART: &str = "\u{EB52}";
const EDIT: &str = "\u{E70F}";
const EYE: &str = "\u{E890}";
const DOWN: &str = "\u{E70D}";
const UP: &str = "\u{E70E}";
const CLEAR: &str = "\u{E7A7}";
const CLOSE: &str = "\u{E8BB}";
const MINIMIZE: &str = "\u{E921}";
const TARGET: &str = "\u{E7C9}";
const CHECK: &str = "\u{E73E}";
const SEARCH: &str = "\u{E721}";

struct Settings {
    store: Store,
    /// Not saved yet.
    dirty: bool,
    unfolded: Option<usize>,
    search: String,
    editor: bool,
    /// Asked, not yet answered.
    deleting: bool,
    about: bool,
    /// Waiting for a click on some window, since then.
    picking: Option<Instant>,
    /// A slider's number being typed: its setting and the text so far.
    typing: Option<(String, String)>,
    error: Option<String>,
    starts: bool,
    window: HWND,
    look: Look,
}

/// The word and the switch beside it, laid out from the right.
fn switch(ui: &mut Ui, look: &Look, on: bool, name: &str) -> bool {
    let (r, response) = ui.allocate_exact_size(vec2(40.0, 20.0), Sense::click());
    response.widget_info(|| egui::WidgetInfo::selected(egui::Role::Switch, true, on, tr(name)));
    let t = ui.ctx().animate_bool_with_time(response.id, on, 0.12);
    let p = ui.painter();
    if on {
        p.rect_filled(r, 10.0, look.accent);
    } else {
        p.rect(r, 10.0, if response.hovered() { look.hover } else { Color32::TRANSPARENT }, Stroke::new(1.0, look.dim), StrokeKind::Inside);
    }
    p.circle_filled(pos2(r.left() + 10.0 + 20.0 * t, r.center().y), 6.0, if on { look.on_accent } else { look.dim });
    focus_ring(ui, look, &response, 10.0);
    // (as wide for both words: the rest of the line stays where it is)
    let (word, _) = ui.allocate_exact_size(vec2(68.0, 20.0), Sense::hover());
    ui.painter().text(word.right_center() - vec2(6.0, 0.0), Align2::RIGHT_CENTER, tr(if on { "On" } else { "Off" }), plain(14.0), look.dim);
    response.clicked()
}

fn focus_ring(ui: &Ui, look: &Look, response: &Response, radius: f32) {
    if response.has_focus() {
        ui.painter().rect_stroke(response.rect.expand(2.0), radius + 2.0, Stroke::new(1.5, look.accent), StrokeKind::Middle);
    }
}

/// A square button with a sign on it, and nothing around it until the pointer is there.
fn sign(ui: &mut Ui, look: &Look, sign: &str, name: &str, down: bool) -> Response {
    let name = tr(name);
    let (r, response) = ui.allocate_exact_size(vec2(32.0, 32.0), Sense::click());
    response.widget_info(|| egui::WidgetInfo::labeled(egui::Role::Button, true, name));
    if response.hovered() || down {
        ui.painter().rect_filled(r, 6.0, look.pressed);
    }
    ui.painter().text(r.center(), Align2::CENTER_CENTER, sign, icons(15.0), if down { look.accent } else { look.text });
    focus_ring(ui, look, &response, 6.0);
    response.on_hover_text(name)
}

fn button(ui: &mut Ui, look: &Look, text: &str, primary: Option<Color32>) -> Response {
    let text = tr(text);
    let ink = if primary.is_some() { look.on_accent } else { look.text };
    let galley = ui.painter().layout_no_wrap(text.to_string(), plain(14.0), ink);
    let (r, response) = ui.allocate_exact_size(vec2(galley.size().x + 24.0, 32.0), Sense::click());
    response.widget_info(|| egui::WidgetInfo::labeled(egui::Role::Button, true, text));
    match primary {
        Some(fill) => ui.painter().rect_filled(r, 6.0, if response.hovered() { fill.gamma_multiply(0.9) } else { fill }),
        None => boxed(ui, look, &response),
    };
    ui.painter().galley(r.center() - galley.size() / 2.0, galley, ink);
    focus_ring(ui, look, &response, 6.0);
    response
}

/// What a button or a list has around it.
fn boxed(ui: &Ui, look: &Look, response: &Response) -> egui::layers::ShapeIdx {
    ui.painter().rect(response.rect, 6.0, if response.hovered() { look.pressed } else { look.hover }, Stroke::new(1.0, look.border), StrokeKind::Inside)
}

/// A line of a menu, with a check mark if it is the one that holds.
fn item(ui: &mut Ui, look: &Look, text: &str, checked: Option<bool>) -> bool {
    let text = tr(text);
    let left = if checked.is_some() { 30.0 } else { 12.0 };
    let galley = ui.painter().layout_no_wrap(text.to_string(), plain(14.0), look.text);
    let wide = galley.size().x + left + 14.0;
    ui.data_mut(|d| {
        let widest = d.get_temp_mut_or_default::<f32>(Id::unique("menu line"));
        *widest = widest.max(wide);
    });
    let (r, response) = ui.allocate_exact_size(vec2(wide.max(ui.available_width()), 32.0), Sense::click());
    response.widget_info(|| egui::WidgetInfo::labeled(egui::Role::Button, true, text));
    if response.hovered() || response.has_focus() {
        ui.painter().rect_filled(r, 6.0, look.hover);
    }
    if checked == Some(true) {
        ui.painter().text(pos2(r.left() + 16.0, r.center().y), Align2::CENTER_CENTER, CHECK, icons(12.0), look.accent);
    }
    ui.painter().galley(pos2(r.left() + left, r.center().y - galley.size().y / 2.0), galley, look.text);
    response.clicked()
}

/// As wide as its widest line, which is known once they have been laid out.
fn menu<R>(from: &Response, add: impl FnOnce(&mut Ui) -> R) -> Option<R> {
    let widest = Id::unique("menu line");
    egui::Popup::menu(from).show(|ui| {
        let known = from.id.with("menu width");
        let wide: f32 = ui.data(|d| d.get_temp(known)).unwrap_or(0.0);
        ui.data_mut(|d| d.insert_temp(widest, 0.0f32));
        ui.set_max_width(wide.max(60.0));
        ui.spacing_mut().item_spacing.y = 0.0;
        let done = egui::ScrollArea::vertical().max_height(420.0).show(ui, add).inner;
        let now: f32 = ui.data(|d| d.get_temp(widest)).unwrap_or(0.0);
        if now != wide {
            ui.data_mut(|d| d.insert_temp(known, now));
            ui.ctx().request_discard("the menu's width");
        }
        done
    }).map(|r| r.inner)
}

fn rule(ui: &mut Ui, look: &Look) {
    let (r, _) = ui.allocate_exact_size(vec2(ui.available_width(), 1.0), Sense::hover());
    ui.painter().rect_filled(r, 0.0, look.line);
}

/// Where the words of a line under an effect begin, and of a line of its own.
const INSIDE: f32 = 56.0;
const EDGE: f32 = 16.0;

/// A line of a card: the title on the left, what it sets on the right (`room` wide, laid out from the right). `left`: how far in
/// it begins.
fn row(ui: &mut Ui, look: &Look, left: f32, title: &str, subtitle: &str, room: f32, add: impl FnOnce(&mut Ui)) {
    let (title, subtitle) = (tr(title), tr(subtitle));
    let wide = ui.available_width();
    let wrap = (wide - room - left - 28.0).max(80.0);
    let title = ui.painter().layout(title.to_string(), plain(14.0), look.text, wrap);
    let sub = (!subtitle.is_empty()).then(|| ui.painter().layout(subtitle.to_string(), plain(12.0), look.dim, wrap));
    let high = title.size().y + sub.as_ref().map_or(0.0, |s| s.size().y + 2.0);
    let (r, _) = ui.allocate_exact_size(vec2(wide, (high + 18.0).max(if left < INSIDE { 64.0 } else { 48.0 })), Sense::hover());
    let mut at = pos2(r.left() + left, r.center().y - high / 2.0);
    let next = title.size().y + 2.0;
    ui.painter().galley(at, title, look.text);
    at.y += next;
    if let Some(sub) = sub {
        ui.painter().galley(at, sub, look.dim);
    }
    let inside = Rect::from_min_max(pos2(r.right() - room - 16.0, r.top()), pos2(r.right() - 16.0, r.bottom()));
    let mut right = ui.new_child(egui::UiBuilder::new().max_rect(inside).layout(egui::Layout::right_to_left(egui::Align::Center)));
    right.spacing_mut().item_spacing.x = 6.0;
    add(&mut right);
}

fn heading(ui: &mut Ui, look: &Look, title: &str, about: &str) {
    let (title, about) = (tr(title), tr(about));
    ui.add_space(20.0);
    ui.label(egui::RichText::new(title).font(bold(14.0)).color(look.text));
    if !about.is_empty() {
        ui.label(egui::RichText::new(about).font(plain(12.0)).color(look.dim));
    }
    ui.add_space(4.0);
}

fn card(ui: &mut Ui, look: &Look, add: impl FnOnce(&mut Ui)) {
    let frame = egui::Frame::new().fill(look.hover).corner_radius(8.0).stroke(Stroke::new(1.0, look.border));
    frame.show(ui, |ui| {
        ui.spacing_mut().item_spacing = Vec2::ZERO;
        ui.set_width(ui.available_width());
        add(ui)
    });
    ui.add_space(4.0);
}

impl Settings {
    fn profile(&mut self) -> &mut Profile {
        &mut self.store.profiles[self.store.active]
    }

    fn set(&mut self, key: &str, value: Value) {
        self.profile().set(key, value);
        self.dirty = true;
    }

    fn reset(&mut self, ui: &mut Ui, keys: &[&str]) {
        if sign(ui, &self.look.clone(), CLEAR, "Reset to the default", false).clicked() {
            for k in keys {
                self.profile().0.remove(*k);
            }
            self.dirty = true;
        }
    }

    /// The number, which can be typed too, and the track.
    fn slider(&mut self, ui: &mut Ui, r: &Value, key: &str) {
        let look = self.look.clone();
        let part = |n: &str| r[n].as_f64().unwrap_or(0.0) as f32;
        let (min, max, digits) = (part("min"), part("max"), part("digits") as usize);
        let whole = config::effects().iter().any(|e| e["defaults"][key].is_i64());
        let now = self.profile().number(key);
        let mut new = now;

        let (track, response) = ui.allocate_exact_size(vec2(220.0, 34.0), Sense::click_and_drag());
        let title = r["title"].as_str().unwrap_or_default();
        response.widget_info(|| egui::WidgetInfo::slider(true, now as f64, tr(title)));
        let track = track.shrink2(vec2(9.0, 0.0));
        if let Some(p) = response.interact_pointer_pos().filter(|_| response.is_pointer_button_down_on()) {
            new = min + (max - min) * ((p.x - track.left()) / track.width()).clamp(0.0, 1.0);
        }
        if response.clicked() || response.drag_started() {
            response.request_focus();
        }
        if response.has_focus() {
            ui.memory_mut(|m| m.set_focus_lock_filter(response.id, egui::EventFilter { horizontal_arrows: true, ..Default::default() }));
            let step = if digits == 0 { 1.0f32.max((max - min) / 100.0).round() } else { 0.1f32.powi(digits as i32).max((max - min) / 100.0) };
            let presses = |k| ui.input(|i| i.num_presses(k)) as f32;
            new += step * (presses(Key::ArrowRight) - presses(Key::ArrowLeft));
        }

        let shown = ((now - min) / (max - min)).clamp(0.0, 1.0);
        let (y, knob) = (track.center().y, track.left() + track.width() * shown);
        let bar = |a: f32, b: f32| Rect::from_min_max(pos2(a, y - 2.0), pos2(b, y + 2.0));
        ui.painter().rect_filled(bar(track.left(), track.right()), 2.0, look.pressed);
        ui.painter().rect_filled(bar(track.left(), knob), 2.0, look.accent);
        ui.painter().circle(pos2(knob, y), 9.0, look.card, Stroke::new(1.0, if response.has_focus() { look.accent } else { look.border }));
        ui.painter().circle_filled(pos2(knob, y), 4.0, look.accent);

        let text = format!("{now:.digits$}").replace('.', if config::french() { "," } else { "." });
        if self.typing.as_ref().is_some_and(|t| t.0 == key) {
            let typed = &mut self.typing.as_mut().unwrap().1;
            let edit = ui.add_sized(vec2(58.0, 28.0), egui::TextEdit::singleline(typed).font(plain(14.0)).align(Align2::CENTER_CENTER));
            if edit.lost_focus() {
                let value: Option<f32> = typed.trim().replace(',', ".").parse().ok();
                if let Some(v) = value.filter(|v| v.is_finite() && !ui.input(|i| i.key_pressed(Key::Escape))) {
                    new = v;
                }
                self.typing = None;
            } else if !edit.has_focus() {
                edit.request_focus();
            }
        } else {
            let (r, number) = ui.allocate_exact_size(vec2(58.0, 28.0), Sense::click());
            ui.painter().text(pos2(r.right() - 4.0, r.center().y), Align2::RIGHT_CENTER, &text, plain(14.0), look.dim);
            if number.on_hover_cursor(CursorIcon::Text).clicked() {
                self.typing = Some((key.into(), text));
            }
        }
        // (as many digits as are shown)
        let places = 10f64.powi(digits as i32);
        let round = |v: f32| (v.clamp(min, max) as f64 * places).round() / places;
        if new != now && round(new) != round(now) {
            self.set(key, if whole { json!(round(new).round() as i64) } else { json!(round(new)) });
        }
    }

    fn list(&mut self, ui: &mut Ui, key: &str, items: &[&str]) {
        let look = self.look.clone();
        let now = self.profile().number(key) as usize;
        let galley = ui.painter().layout_no_wrap(tr(items.get(now).unwrap_or(&"?")).to_string(), plain(14.0), look.text);
        let (r, response) = ui.allocate_exact_size(vec2(galley.size().x + 44.0, 32.0), Sense::click());
        response.widget_info(|| egui::WidgetInfo::labeled(egui::Role::ComboBox, true, tr(items.get(now).copied().unwrap_or_default())));
        boxed(ui, &look, &response);
        ui.painter().galley(pos2(r.left() + 14.0, r.center().y - galley.size().y / 2.0), galley, look.text);
        ui.painter().text(pos2(r.right() - 16.0, r.center().y), Align2::CENTER_CENTER, DOWN, icons(10.0), look.dim);
        focus_ring(ui, &look, &response, 6.0);
        let picked = menu(&response, |ui| items.iter().enumerate().fold(None, |p, (i, text)| if item(ui, &look, text, Some(i == now)) { Some(i) } else { p }));
        if let Some(Some(i)) = picked {
            self.set(key, json!(i));
            egui::Popup::close_all(ui.ctx());
        }
    }

    /// One line of an effect's page.
    fn setting(&mut self, ui: &mut Ui, r: &'static Value) {
        let look = self.look.clone();
        let text = |n: &str| r[n].as_str().unwrap_or_default();
        let (title, sub, key) = (text("title"), text("subtitle"), text("key"));
        match text("kind") {
            "slider" => row(ui, &look, INSIDE, title, sub, 330.0, |ui| {
                self.reset(ui, &[key]);
                self.slider(ui, r, key);
            }),
            "switch" => row(ui, &look, INSIDE, title, sub, 150.0, |ui| {
                self.reset(ui, &[key]);
                let on = self.profile().on(key);
                if switch(ui, &look, on, title) {
                    self.set(key, json!(!on));
                }
            }),
            "list" => row(ui, &look, INSIDE, title, sub, 290.0, |ui| {
                self.reset(ui, &[key]);
                let items: Vec<&str> = r["items"].as_array().into_iter().flatten().filter_map(Value::as_str).collect();
                self.list(ui, key, &items);
            }),
            "colors" => {
                let keys: Vec<&str> = r["keys"].as_array().into_iter().flatten().filter_map(Value::as_str).collect();
                row(ui, &look, INSIDE, title, sub, 44.0 + 46.0 * keys.len() as f32, |ui| {
                    self.reset(ui, &keys);
                    // (the fire's own colours are not used then)
                    ui.add_enabled_ui(!(keys[0] == "fire-color-1" && self.profile().on("fire-random-color")), |ui| {
                        ui.spacing_mut().interact_size = vec2(40.0, 28.0);
                        for (index, key) in keys.iter().enumerate().rev() {
                            let mut c = self.profile().color(key).map(|v| (v * 255.0).round() as u8);
                            if ui.push_id(key, |ui| crate::color_swatch::show(ui, &mut c, tr(title), index, keys.len())).inner.changed() {
                                self.set(key, json!(config::color_text(c.map(|v| v as f32 / 255.0))));
                            }
                        }
                    });
                })
            }
            "presets" => row(ui, &look, INSIDE, title, sub, 260.0, |ui| {
                let from = button(ui, &look, text("label"), None);
                let presets = r["presets"].as_array().map(Vec::as_slice).unwrap_or_default();
                let picked = menu(&from, |ui| presets.iter().find(|p| item(ui, &look, p["name"].as_str().unwrap_or_default(), None)));
                if let Some(Some(p)) = picked {
                    for (k, v) in p["values"].as_object().into_iter().flatten() {
                        self.set(k, v.clone());
                    }
                    egui::Popup::close_all(ui.ctx());
                }
            }),
            _ => {}
        }
    }

    /// An effect: its line, and its page under it when it is unfolded.
    fn effect(&mut self, ui: &mut Ui, effect: usize) {
        let look = self.look.clone();
        let e = &config::effects()[effect];
        let label = tr(e["label"].as_str().unwrap_or_default());
        let open = self.unfolded == Some(effect);
        let (r, response) = ui.allocate_exact_size(vec2(ui.available_width(), 64.0), Sense::click());
        response.widget_info(|| egui::WidgetInfo::selected(egui::Role::DisclosureTriangle, true, open, label));
        if response.hovered() {
            ui.painter().rect_filled(r, 8.0, look.hover);
        }
        focus_ring(ui, &look, &response, 8.0);
        let mut line = ui.new_child(egui::UiBuilder::new().max_rect(r.shrink2(vec2(12.0, 0.0))).layout(egui::Layout::left_to_right(egui::Align::Center)));
        if sign(&mut line, &look, EYE, "Preview this effect", false).clicked() {
            self.save();
            if let Ok(exe) = std::env::current_exe() {
                let _ = std::process::Command::new(exe).args(["--preview", config::nick(effect)]).spawn();
            }
        }
        line.painter().text(pos2(r.left() + INSIDE, r.center().y), Align2::LEFT_CENTER, label, plain(14.0), look.text);
        line.with_layout(egui::Layout::right_to_left(egui::Align::Center), |ui| {
            let (c, _) = ui.allocate_exact_size(vec2(24.0, 24.0), Sense::hover());
            ui.painter().text(c.center(), Align2::CENTER_CENTER, if open { UP } else { DOWN }, icons(11.0), look.text);
            ui.add_space(4.0);
            let on = self.profile().enabled(effect);
            if switch(ui, &look, on, label) {
                self.profile().enable(effect, !on);
                self.dirty = true;
            }
        });
        if response.clicked() {
            self.unfolded = (!open).then_some(effect);
        }
        if open {
            rule(ui, &look);
            ui.add_space(4.0);
            for r in e["rows"].as_array().into_iter().flatten() {
                self.setting(ui, r);
            }
            ui.add_space(4.0);
        }
    }

    fn page(&mut self, ui: &mut Ui) {
        let look = self.look.clone();
        if self.editor {
            self.editor(ui);
        }
        heading(ui, &look, "Effects", "If several effects are on, one is chosen at random.");
        ui.allocate_ui_with_layout(vec2(ui.available_width(), 32.0), egui::Layout::right_to_left(egui::Align::Center), |ui| {
            ui.spacing_mut().item_spacing.x = 8.0;
            let none = button(ui, &look, "Turn all off", None).clicked();
            let all = button(ui, &look, "Turn all on", None).clicked();
            if all || none {
                for e in 0..config::effects().len() {
                    self.profile().enable(e, all);
                }
                self.dirty = true;
            }
            let (r, _) = ui.allocate_exact_size(vec2(ui.available_width(), 32.0), Sense::hover());
            ui.painter().rect(r, 6.0, look.hover, Stroke::new(1.0, look.border), StrokeKind::Inside);
            ui.painter().text(pos2(r.left() + 17.0, r.center().y), Align2::CENTER_CENTER, SEARCH, icons(13.0), look.dim);
            let inside = Rect::from_min_max(pos2(r.left() + 32.0, r.top() + 6.0), pos2(r.right() - 8.0, r.bottom() - 5.0));
            let hint = egui::RichText::new(tr("Search...")).color(look.faint);
            if ui.put(inside, egui::TextEdit::singleline(&mut self.search).font(plain(14.0)).frame(egui::Frame::NONE).hint_text(hint)).changed() {
                let found = self.found();
                self.unfolded = (found.len() == 1).then(|| found[0]);
            }
        });
        ui.add_space(12.0);
        if crate::dock::has_flight() {
            card(ui, &look, |ui| row(ui, &look, EDGE, "Minimized windows are left to rustyfiles", "Its Dock animates them itself. For the effects here, turn off “Minimised windows fly toward the Dock” in rustyfiles' Dock settings.", 0.0, |_| {}));
        }
        let found = self.found();
        if found.is_empty() {
            ui.vertical_centered(|ui| ui.label(egui::RichText::new(tr("No effect by that name.")).font(plain(14.0)).color(look.dim)));
        } else {
            for e in found {
                card(ui, &look, |ui| self.effect(ui, e));
            }
        }

        heading(ui, &look, "When a window arrives", "For all profiles.");
        card(ui, &look, |ui| {
            let (mut reopen, mut new) = (self.store.reopen, self.store.open);
            row(ui, &look, EDGE, "Animate a returning window", "When a minimized or hidden window comes back.", 120.0, |ui| reopen ^= switch(ui, &look, reopen, "Animate a returning window"));
            rule(ui, &look);
            row(ui, &look, EDGE, "Animate a new window", "It appears a short moment later.", 120.0, |ui| new ^= switch(ui, &look, new, "Animate a new window"));
            if (reopen, new) != (self.store.reopen, self.store.open) {
                (self.store.reopen, self.store.open, self.dirty) = (reopen, new, true);
            }
        });
        heading(ui, &look, "rfgenie", "");
        card(ui, &look, |ui| {
            row(ui, &look, EDGE, "Start with Windows", "Otherwise the animations begin when this window is opened.", 120.0, |ui| {
                if switch(ui, &look, self.starts, tr("Start with Windows")) {
                    let exe = std::env::current_exe().ok().filter(|_| !self.starts);
                    match crate::setup::start_with_windows(exe.as_deref()) {
                        Ok(()) => self.starts ^= true,
                        Err(e) => self.error = Some(e.message()),
                    }
                }
            });
            rule(ui, &look);
            row(ui, &look, EDGE, "Language", "Choose the language of this window.", 170.0, |ui| {
                let shown = match self.store.language.as_str() {
                    "en" => "English",
                    "fr" => "French",
                    "zh" => "Chinese",
                    "ko" => "Korean",
                    _ => "Follow rustyfiles / Windows",
                };
                let choose = button(ui, &look, shown, None);
                let picked = menu(&choose, |ui| {
                    [("auto", "Follow rustyfiles / Windows"), ("en", "English"), ("fr", "French"), ("zh", "Chinese"), ("ko", "Korean")]
                        .into_iter()
                        .fold(None, |p, (code, text)| if item(ui, &look, text, Some(self.store.language == code)) { Some(code) } else { p })
                });
                if let Some(Some(code)) = picked {
                    config::speak(crate::language::preferred(code, look_language().as_deref()));
                    self.store.language = code.into();
                    self.dirty = true;
                }
            });
        });
        ui.add_space(24.0);
    }

    fn found(&self) -> Vec<usize> {
        let wanted = self.search.trim().to_lowercase();
        (0..config::effects().len()).filter(|&e| { let l = config::effects()[e]["label"].as_str().unwrap_or_default(); l.to_lowercase().contains(&wanted) || tr(l).to_lowercase().contains(&wanted) }).collect()
    }

    /// For which windows the profile holds.
    fn editor(&mut self, ui: &mut Ui) {
        let look = self.look.clone();
        heading(ui, &look, "When this profile is used", "The effects and settings below hold for the windows chosen here.");
        card(ui, &look, |ui| {
            let picking = self.picking.is_some();
            row(ui, &look, EDGE, "Application", if picking { "Click a window of the app (Esc to cancel)." } else { "For example: brave | spotify" }, 330.0, |ui| {
                ui.spacing_mut().item_spacing.x = 6.0;
                if sign(ui, &look, TARGET, "Pick a window", picking).clicked() {
                    self.picking = if picking { None } else { Some(Instant::now()) };
                }
                let mut text = self.profile().text(APP);
                let hint = egui::RichText::new(tr("Any")).color(look.faint);
                let edit = egui::TextEdit::singleline(&mut text).font(plain(14.0)).hint_text(hint).background_color(look.hover).align(Align2::LEFT_CENTER);
                if ui.add_sized(vec2(280.0, 32.0), edit).changed() {
                    self.set(APP, json!(text));
                }
            });
            for (title, key, items) in [("Animation", ANIMATION, &ANIMATIONS[..]), ("Window type", WINDOW, &WINDOWS), ("Color scheme", COLORS, &SCHEMES), ("Power source", POWER, &POWERS), ("Power mode", PLAN, &PLANS)] {
                rule(ui, &look);
                row(ui, &look, EDGE, title, "", 300.0, |ui| self.list(ui, key, items));
            }
        });
        heading(ui, &look, "Advanced profile options", "");
        card(ui, &look, |ui| {
            row(ui, &look, EDGE, "High priority", "Use this profile even if others match better.", 120.0, |ui| {
                let on = self.profile().on(PRIORITY);
                if switch(ui, &look, on, "High priority") {
                    self.set(PRIORITY, json!(!on));
                }
            });
        });
        ui.add_space(16.0);
        if button(ui, &look, "Delete this profile...", None).clicked() {
            self.deleting = true;
        }
        ui.add_space(12.0);
        rule(ui, &look);
    }

    fn header(&mut self, ui: &mut Ui, r: Rect) {
        let look = self.look.clone();
        let drag = ui.interact(r, Id::unique("header"), Sense::click_and_drag());
        if drag.drag_started_by(egui::PointerButton::Primary) {
            ui.ctx().send_viewport_cmd(ViewportCommand::StartDrag);
        }
        if drag.double_clicked() {
            let big = ui.input(|i| i.viewport().maximized.unwrap_or(false));
            ui.ctx().send_viewport_cmd(ViewportCommand::Maximized(!big));
        }

        let mut left = ui.new_child(egui::UiBuilder::new().max_rect(r.shrink2(vec2(7.0, 0.0))).layout(egui::Layout::left_to_right(egui::Align::Center)));
        let heart = sign(&mut left, &look, HEART, "Menu", false);
        menu(&heart, |ui| {
            let mut link = |text: &str, to: &str| {
                if item(ui, &look, text, None) {
                    open(to);
                }
            };
            link("Burn-My-Windows' page", HOME);
            link("Its changelog", &format!("{HOME}/blob/main/docs/changelog.md"));
            link("Matching wallpapers", "https://github.com/Schneegans/ai-wallpapers");
            link("Its sponsors", "https://schneegans.github.io/sponsors");
            link("Donate to its author (Ko-fi)", "https://ko-fi.com/schneegans");
            link("Donate to its author (GitHub)", "https://github.com/sponsors/Schneegans");
            if let Some(folder) = config::file().parent() {
                link("Open the profile folder", &folder.display().to_string());
            }
            if item(ui, &look, "About", None) {
                self.about = true;
            }
        });

        let mut right = ui.new_child(egui::UiBuilder::new().max_rect(r.shrink2(vec2(4.0, 0.0))).layout(egui::Layout::right_to_left(egui::Align::Center)));
        right.spacing_mut().item_spacing.x = 2.0;
        for (s, name, command) in [(CLOSE, "Close", ViewportCommand::Close), (MINIMIZE, "Minimize", ViewportCommand::Minimized(true))] {
            let (c, response) = right.allocate_exact_size(vec2(34.0, 34.0), Sense::click());
            response.widget_info(|| egui::WidgetInfo::labeled(egui::Role::Button, true, tr(name)));
            if response.hovered() {
                right.painter().rect_filled(c, 6.0, look.pressed);
            }
            right.painter().text(c.center(), Align2::CENTER_CENTER, s, icons(10.0), look.text);
            if response.clicked() {
                ui.ctx().send_viewport_cmd(command);
            }
        }

        // the profile and its pencil, as one thing in the middle
        let mut shown = name(self.profile());
        if shown.chars().count() > 42 {
            shown = shown.chars().take(41).chain(['…']).collect();
        }
        let galley = ui.painter().layout_no_wrap(shown.clone(), plain(14.0), look.text);
        let wide = galley.size().x + 40.0;
        let whole = Rect::from_center_size(r.center(), vec2(wide + 32.0, 32.0));
        let choose = ui.interact(Rect::from_min_size(whole.min, vec2(wide, 32.0)), Id::unique("profile"), Sense::click());
        choose.widget_info(|| egui::WidgetInfo::labeled(egui::Role::ComboBox, true, &shown));
        let ends = |left: u8, right: u8| CornerRadius { nw: left, sw: left, ne: right, se: right };
        let edge = Stroke::new(1.0, look.border);
        ui.painter().rect(choose.rect, ends(6, 0), if choose.hovered() { look.pressed } else { look.hover }, edge, StrokeKind::Inside);
        ui.painter().galley(pos2(choose.rect.left() + 12.0, r.center().y - galley.size().y / 2.0), galley, look.text);
        ui.painter().text(pos2(choose.rect.right() - 15.0, r.center().y), Align2::CENTER_CENTER, DOWN, icons(10.0), look.dim);
        let pencil = ui.interact(Rect::from_min_max(pos2(whole.right() - 33.0, whole.top()), whole.max), Id::unique("pencil"), Sense::click()).on_hover_text(tr("Edit this profile"));
        pencil.widget_info(|| egui::WidgetInfo::selected(egui::Role::Button, true, self.editor, tr("Edit this profile")));
        ui.painter().rect(pencil.rect, ends(0, 6), if self.editor || pencil.hovered() { look.pressed } else { look.hover }, edge, StrokeKind::Inside);
        ui.painter().text(pencil.rect.center(), Align2::CENTER_CENTER, EDIT, icons(14.0), if self.editor { look.accent } else { look.text });
        if pencil.clicked() {
            self.editor ^= true;
        }
        menu(&choose, |ui| {
            for i in 0..self.store.profiles.len() {
                if item(ui, &look, &name(&self.store.profiles[i]), Some(i == self.store.active)) {
                    (self.store.active, self.dirty) = (i, true);
                }
            }
            rule(ui, &look);
            if item(ui, &look, "Add a new profile...", Some(false)) {
                // (like the original's, with the genie in the place of the fire)
                let mut p = Store::default().profiles.remove(0);
                p.0.remove(WINDOW);
                self.store.profiles.push(p);
                (self.store.active, self.editor, self.dirty) = (self.store.profiles.len() - 1, true, true);
            }
        });
    }

    /// A box over the window, which waits for it.
    fn dialog(&mut self, ctx: &egui::Context, title: &str, text: &str, add: impl FnOnce(&mut Self, &mut Ui)) {
        let (title, text) = (tr(title), tr(text));
        let look = self.look.clone();
        let frame = egui::Frame::new().fill(look.card).stroke(Stroke::new(1.0, look.border)).corner_radius(12.0).inner_margin(24.0);
        let shown = egui::Modal::new(Id::unique(title)).frame(frame).show(ctx, |ui| {
            ui.set_width(340.0);
            ui.vertical_centered(|ui| {
                ui.label(egui::RichText::new(title).font(bold(20.0)).color(look.text));
                ui.add_space(8.0);
                ui.label(egui::RichText::new(text).font(plain(14.0)).color(look.text));
            });
            ui.add_space(18.0);
            ui.vertical_centered(|ui| add(self, ui));
        });
        if shown.should_close() {
            (self.deleting, self.about, self.error) = (false, false, None);
        }
    }

    fn save(&mut self) {
        if !std::mem::take(&mut self.dirty) {
            return;
        }
        match self.store.save() {
            Ok(()) => unsafe {
                if let Ok(h) = OpenEventW(EVENT_MODIFY_STATE, false, crate::CHANGED) {
                    let _ = SetEvent(h);
                    let _ = CloseHandle(h);
                }
            },
            Err(e) => self.error = Some(e.to_string()),
        }
    }

    /// The window that is clicked next names the app.
    fn pick(&mut self, ctx: &egui::Context) {
        let Some(since) = self.picking else { return };
        ctx.request_repaint_after(Duration::from_millis(20));
        if ctx.input(|i| i.key_pressed(Key::Escape)) {
            self.picking = None;
        }
        // (the click that began it is over by then)
        if since.elapsed() < Duration::from_millis(300) || unsafe { GetAsyncKeyState(VK_LBUTTON.0 as i32) } >= 0 {
            return;
        }
        let mut at = POINT::default();
        let _ = unsafe { GetCursorPos(&mut at) };
        let hit = unsafe { GetAncestor(WindowFromPoint(at), GA_ROOT) };
        if hit == self.window {
            return;
        }
        self.picking = None;
        let picked = crate::dock::app_of(hit).name();
        let mut apps: Vec<String> = self.profile().text(APP).split('|').map(|a| a.trim().to_string()).filter(|a| !a.is_empty()).collect();
        if !picked.is_empty() && !apps.contains(&picked) {
            apps.push(picked);
            apps.sort();
            self.set(APP, json!(apps.join(" | ")));
        }
    }
}

/// The window has no frame of its own: its edges are pulled here.
fn edges(ui: &Ui, whole: Rect) -> bool {
    use egui::ResizeDirection::*;
    if ui.input(|i| i.viewport().maximized.unwrap_or(false)) {
        return false;
    }
    let Some(p): Option<Pos2> = ui.input(|i| i.pointer.hover_pos()) else { return false };
    let near = |a: f32, b: f32| (a - b).abs() < 5.0;
    let side = match (near(p.x, whole.left()), near(p.x, whole.right()), near(p.y, whole.top()), near(p.y, whole.bottom())) {
        (true, _, true, _) => NorthWest,
        (_, true, true, _) => NorthEast,
        (true, _, _, true) => SouthWest,
        (_, true, _, true) => SouthEast,
        (true, ..) => West,
        (_, true, ..) => East,
        (_, _, true, _) => North,
        (_, _, _, true) => South,
        _ => return false,
    };
    ui.ctx().set_cursor_icon(match side {
        NorthWest | SouthEast => CursorIcon::ResizeNwSe,
        NorthEast | SouthWest => CursorIcon::ResizeNeSw,
        West | East => CursorIcon::ResizeHorizontal,
        _ => CursorIcon::ResizeVertical,
    });
    if ui.input(|i| i.pointer.primary_pressed()) {
        ui.ctx().send_viewport_cmd(ViewportCommand::BeginResize(side));
    }
    true
}

/// The stable app identity is unchanged; look up all possible translated native titles.
fn settings_window() -> HWND {
    crate::language::title_candidates(TITLE)
        .into_iter()
        .find_map(|title| unsafe { FindWindowW(None, &HSTRING::from(title)) }.ok())
        .unwrap_or_default()
}

impl Settings {
    /// As rustyfiles looks now.
    fn follow(&mut self, ctx: &egui::Context) -> Look {
        let look = look(&self.store.language);
        let first = self.window.is_invalid();
        if first {
            self.window = settings_window();
        }
        if first || look != self.look {
            if first || look.font != self.look.font || look.korean != self.look.korean {
                ctx.set_fonts(fonts(&look.font, look.korean));
            }
            if first || look.title != self.look.title {
                ctx.send_viewport_cmd(ViewportCommand::Title(look.title.clone()));
            }
            ctx.set_zoom_factor(look.zoom);
            style(ctx, &look);
            material(self.window, &look);
            self.look = look.clone();
        }
        // (with this style Windows draws its buttons over the window's own; winit puts it back now and then)
        unsafe {
            let style = GetWindowLongPtrW(self.window, GWL_STYLE);
            if style & WS_SYSMENU.0 as isize != 0 {
                SetWindowLongPtrW(self.window, GWL_STYLE, style & !(WS_SYSMENU.0 as isize));
                let _ = SetWindowPos(self.window, None, 0, 0, 0, 0, SWP_FRAMECHANGED | SWP_NOMOVE | SWP_NOSIZE | SWP_NOZORDER | SWP_NOACTIVATE);
            }
        }
        #[cfg(debug_assertions)]
        if std::env::var_os("RFGENIE_CLICKS").is_some() {
            ctx.request_repaint_after(Duration::from_millis(30));
        }
        look
    }
}

/// What Windows draws behind the window. HyperGlass, rustyfiles' own, is shown as Acrylic, as rustyfiles does where it cannot be drawn:
/// it is composed over everything that is drawn with OpenGL, as this window is.
fn material(h: HWND, look: &Look) {
    let kind = match look.material.as_str() {
        "solid" => DWMSBT_NONE,
        "mica_alt" => DWMSBT_TABBEDWINDOW,
        "acrylic" | "glass" => DWMSBT_TRANSIENTWINDOW,
        _ => DWMSBT_MAINWINDOW,
    };
    let (dark, round) = (BOOL::from(look.dark), DWMWCP_ROUND);
    let whole = windows::Win32::UI::Controls::MARGINS { cxLeftWidth: -1, cxRightWidth: -1, cyTopHeight: -1, cyBottomHeight: -1 };
    unsafe {
        let _ = DwmSetWindowAttribute(h, DWMWA_USE_IMMERSIVE_DARK_MODE, (&raw const dark).cast(), 4);
        let _ = DwmSetWindowAttribute(h, DWMWA_WINDOW_CORNER_PREFERENCE, (&raw const round).cast(), 4);
        let _ = DwmExtendFrameIntoClientArea(h, &whole);
        let _ = DwmSetWindowAttribute(h, DWMWA_SYSTEMBACKDROP_TYPE, (&raw const kind).cast(), 4);
    }
}

impl eframe::App for Settings {
    fn clear_color(&self, _: &egui::Visuals) -> [f32; 4] {
        // (without a material there is nothing behind the colours that let it through)
        match (self.look.material.as_str(), self.look.dark) {
            ("solid", true) => [0.125, 0.125, 0.125, 1.0],
            ("solid", false) => [0.953, 0.953, 0.953, 1.0],
            _ => [0.0; 4],
        }
    }

    fn ui(&mut self, ui: &mut Ui, _: &mut eframe::Frame) {
        let look = self.follow(ui.ctx());
        self.pick(&ui.ctx().clone());

        let whole = ui.ctx().content_rect();
        ui.painter().rect_filled(whole, 0.0, look.window);
        let (head, rest) = whole.split_top_bottom_at_y(whole.top() + 44.0);
        ui.painter().rect_filled(rest, 0.0, look.content);
        self.header(ui, head);
        let mut below = ui.new_child(egui::UiBuilder::new().max_rect(rest));
        egui::ScrollArea::vertical().auto_shrink(false).show(&mut below, |ui| {
            let wide = ui.available_width().min(624.0) - 24.0;
            let left = (ui.available_width() - wide) / 2.0;
            ui.horizontal_top(|ui| {
                ui.add_space(left);
                ui.vertical(|ui| {
                    ui.set_width(wide);
                    self.page(ui);
                });
            });
        });
        // (after the rest, so that its cursor wins)
        edges(ui, whole);

        let ctx = ui.ctx().clone();
        if self.deleting {
            self.dialog(&ctx, "Delete this profile?", "The current profile and all its settings will be lost for good.", |me, ui| {
                let look = me.look.clone();
                ui.horizontal(|ui| {
                    ui.add_space(70.0);
                    if button(ui, &look, "Cancel", None).clicked() {
                        me.deleting = false;
                    }
                    if button(ui, &look, "Delete", Some(look.danger)).clicked() {
                        me.store.profiles.remove(me.store.active);
                        if me.store.profiles.is_empty() {
                            me.store.profiles = Store::default().profiles;
                        }
                        me.store.active = 0;
                        (me.deleting, me.editor, me.dirty) = (false, false, true);
                    }
                });
            });
        }
        if self.about {
            let from = tr("The effects and this window come from Burn-My-Windows, a GNOME extension by Simon Schneegans and its contributors, adapted here for Windows and rustyfiles. The genie is not one of them.");
            let text = format!("{} {}\n\n{from}\n\n{}", tr("Version"), env!("CARGO_PKG_VERSION"), tr("Free software under the GPL-3.0 or later, without any warranty."));
            self.dialog(&ctx, "rfgenie", &text, |me, ui| {
                if button(ui, &me.look, "Close", Some(me.look.accent)).clicked() {
                    me.about = false;
                }
            });
        }
        if let Some(e) = self.error.clone() {
            self.dialog(&ctx, "The settings could not be saved", &e, |me, ui| {
                if button(ui, &me.look, "Close", Some(me.look.accent)).clicked() {
                    me.error = None;
                }
            });
        }
        // (not at every step of a slider)
        if !ui.input(|i| i.pointer.any_down()) {
            self.save();
        }
    }

    /// For the tests: with RFGENIE_CLICKS=<folder>, the pointer and the keys are not the user's, but what the file `do` there says
    /// ("click x y", "drag x y x2 y2", "wheel x y by", "type text", "key name", then `did` is written).
    #[cfg(debug_assertions)]
    fn raw_input_hook(&mut self, ctx: &egui::Context, raw: &mut egui::RawInput) {
        use egui::{Event, Modifiers, PointerButton::Primary};
        let Some(folder) = std::env::var_os("RFGENIE_CLICKS").map(std::path::PathBuf::from) else { return };
        raw.events.retain(|e| matches!(e, Event::WindowFocused(_)));
        raw.focused = true;
        let steps = ctx.data_mut(|d| std::mem::take(d.get_temp_mut_or_default::<Vec<Vec<Event>>>(Id::unique("steps"))));
        let mut steps = std::collections::VecDeque::from(steps);
        if steps.is_empty() {
            let Ok(line) = std::fs::read_to_string(folder.join("do")) else { return };
            let _ = std::fs::remove_file(folder.join("do"));
            let (what, rest) = line.trim_end().split_once(' ').unwrap_or((&line, ""));
            let n: Vec<f32> = rest.split(' ').filter_map(|v| v.parse().ok()).collect();
            let at = |i: usize| pos2(n[i], n[i + 1]);
            let press = |pos, pressed| Event::PointerButton { pos, button: Primary, pressed, modifiers: Modifiers::NONE };
            steps.extend(match what {
                "click" => vec![vec![Event::PointerMoved(at(0))], vec![], vec![press(at(0), true)], vec![press(at(0), false)]],
                "drag" => vec![vec![Event::PointerMoved(at(0))], vec![], vec![press(at(0), true)], vec![Event::PointerMoved(at(2))], vec![], vec![press(at(2), false)]],
                "wheel" => vec![vec![Event::PointerMoved(at(0))], vec![], vec![Event::MouseWheel { unit: egui::MouseWheelUnit::Point, source: egui::MouseWheelSource::Wheel, delta: vec2(0.0, n[2]), phase: egui::TouchPhase::Move, modifiers: Modifiers::NONE }]],
                "type" => vec![vec![Event::Text(rest.into())]],
                _ => [true, false].map(|pressed| vec![Event::Key { key: Key::from_name(rest).unwrap(), physical_key: None, pressed, repeat: false, modifiers: Modifiers::NONE }]).to_vec(),
            });
            steps.extend([vec![], vec![]]);
        }
        raw.events.extend(steps.pop_front().unwrap_or_default());
        if steps.is_empty() {
            let _ = std::fs::write(folder.join("did"), "");
        }
        ctx.data_mut(|d| d.insert_temp(Id::unique("steps"), Vec::from(steps)));
    }

    fn on_exit(&mut self, _: Option<&eframe::glow::Context>) {
        self.save();
    }
}

fn style(ctx: &egui::Context, look: &Look) {
    ctx.set_theme(if look.dark { egui::Theme::Dark } else { egui::Theme::Light });
    ctx.all_styles_mut(|s| {
        s.visuals.override_text_color = Some(look.text);
        s.visuals.window_fill = look.card;
        s.visuals.window_stroke = Stroke::new(1.0, look.border);
        s.visuals.menu_corner_radius = 8.0.into();
        s.visuals.selection.bg_fill = look.accent.gamma_multiply(0.4);
        s.visuals.selection.stroke = Stroke::new(1.0, look.accent);
        for w in [&mut s.visuals.widgets.inactive, &mut s.visuals.widgets.hovered, &mut s.visuals.widgets.active] {
            w.corner_radius = 6.0.into();
        }
        s.spacing.menu_margin = 4.0.into();
        s.interaction.selectable_labels = false;
    });
}

/// rustyfiles' font if it is one of Windows' (its own are inside its program), and Windows' for the rest: none has to be brought along.
fn fonts(wanted: &str, korean: bool) -> egui::FontDefinitions {
    let mut f = egui::FontDefinitions::empty();
    let folder = std::path::PathBuf::from(std::env::var_os("WINDIR").unwrap_or("C:\\Windows".into())).join("Fonts");
    let mut add = |name: &str, file: std::path::PathBuf, weight: Option<f32>| {
        let data = std::fs::read(file).ok()?;
        let mut data = egui::FontData::from_owned(data);
        if let Some(w) = weight {
            data.tweak.coords.push("wght", w);
        }
        f.font_data.insert(name.into(), std::sync::Arc::new(data));
        Some(name.to_string())
    };
    // (one file for every weight)
    let variable = wanted.starts_with("Segoe UI Variable");
    let named = |kind: &str| config::font_file(&format!("{wanted}{kind} (TrueType)")).map(|file| folder.join(file)).filter(|_| !variable);
    let all = folder.join("SegUIVar.ttf");
    let own = if variable { add("own", all.clone(), Some(400.0)) } else { named("").and_then(|p| add("own", p, None)) };
    let own_bold = if variable { add("own bold", all, Some(600.0)) } else { named(" Semibold").or_else(|| named(" Bold")).and_then(|p| add("own bold", p, None)) };
    let [plain, bold, signs, older, symbols, emoji] = ["segoeui.ttf", "seguisb.ttf", "SegoeIcons.ttf", "segmdl2.ttf", "seguisym.ttf", "seguiemj.ttf"].map(|n| add(n, folder.join(n), None));
    // egui does not use DirectWrite fallback; load Windows' Hangul fonts only when needed.
    let hangul = korean.then(|| add("malgun.ttf", folder.join("malgun.ttf"), None)).flatten();
    let hangul_bold = korean.then(|| add("malgunbd.ttf", folder.join("malgunbd.ttf"), None)).flatten();
    // Preserve the upstream Chinese fallback alongside the conditional Hangul fonts.
    let [zh, zh_bold] = ["Deng.ttf", "Dengb.ttf"].map(|n| add(n, folder.join(n), None));
    let family = |first: Vec<Option<String>>| first.into_iter().chain([plain.clone(), zh.clone(), symbols.clone(), emoji.clone()]).flatten().collect::<Vec<_>>();
    let (words, strong, icons) = (family(vec![own.clone(), hangul.clone()]), family(vec![own_bold, own, bold, hangul_bold, hangul, zh_bold]), family(vec![signs, older]));
    f.families.insert(FontFamily::Monospace, words.clone());
    f.families.insert(FontFamily::Proportional, words);
    f.families.insert(FontFamily::Name("bold".into()), strong);
    f.families.insert(FontFamily::Name("icons".into()), icons);
    f
}

pub fn run() {
    // one window is enough: the first is brought forward
    let _one = unsafe { CreateMutexW(None, false, w!("Local\\rfgenie-settings")) };
    if unsafe { GetLastError() } == ERROR_ALREADY_EXISTS {
        let h = settings_window();
        if !h.is_invalid() {
            unsafe {
                if IsIconic(h).as_bool() {
                    let _ = ShowWindow(h, SW_RESTORE);
                }
                let _ = SetForegroundWindow(h);
            }
        }
        return;
    }
    let viewport = egui::ViewportBuilder::default().with_title(tr(TITLE)).with_inner_size([650.0, 750.0]).with_min_inner_size([560.0, 360.0]).with_decorations(false).with_transparent(true).with_icon(icon());
    let options = eframe::NativeOptions { viewport, centered: true, ..Default::default() };
    let done = eframe::run_native(TITLE, options, Box::new(|c| {
        let store = Store::load();
        let look = look(&store.language);
        c.egui_ctx.set_fonts(fonts(&look.font, look.korean));
        // (rustyfiles may change its look while the window is open)
        let ctx = c.egui_ctx.clone();
        std::thread::spawn(move || {
            let changed = || std::fs::metadata(look_file()).and_then(|m| m.modified()).ok();
            let mut last = changed();
            loop {
                std::thread::sleep(Duration::from_secs(1));
                let now = changed();
                if now != last {
                    last = now;
                    ctx.request_repaint();
                }
            }
        });
        Ok(Box::new(Settings { store, dirty: false, unfolded: None, search: String::new(), editor: false, deleting: false, about: false, picking: None, typing: None, error: None, starts: crate::setup::started_with_windows().is_some(), window: HWND::default(), look }))
    }));
    if let Err(e) = done {
        unsafe { MessageBoxW(None, &HSTRING::from(format!("{}\n{e}", tr("The settings window could not be opened:"))), w!("rfgenie"), MB_ICONWARNING) };
    }
}

/// A flame, drawn: a drop whose top is bent.
fn icon() -> egui::IconData {
    const N: usize = 64;
    let mut rgba = Vec::with_capacity(N * N * 4);
    for i in 0..N * N {
        let (x, y) = ((i % N) as f32 / N as f32 * 2.0 - 1.0, (i / N) as f32 / N as f32 * 2.0 - 1.0);
        let drop = |scale: f32, low: f32| {
            let v = (y - low) / scale;
            let bend = 0.25 * (1.0 - v) * (v * 2.0).sin();
            let half = 0.62 * (1.0 - v * v).max(0.0).sqrt() * ((v + 1.0) / 2.0).max(0.0).powf(0.8);
            ((half - (x / scale - bend).abs()) * 20.0).clamp(0.0, 1.0)
        };
        let (outer, inner) = (drop(0.96, 0.0), drop(0.5, 0.42));
        let mix = |a: f32, b: f32| (a + (b - a) * inner) as u8;
        rgba.extend([mix(240.0, 255.0), mix(90.0, 215.0), mix(30.0, 80.0), (outer * 255.0) as u8]);
    }
    egui::IconData { rgba, width: N as u32, height: N as u32 }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn looks_like_rustyfiles() {
        let file = json!({ "theme": "light", "font": "Arial", "text_percent": 112, "material": "acrylic", "colors": { "accent": "#DB9EE5", "text": "#FFFFFF80", "card": "#é" } });
        let look = look_of(&file, true);
        assert!(!look.dark && look.font == "Arial" && look.material == "acrylic" && look.zoom == 1.12);
        assert_eq!(look.accent, Color32::from_rgb(0xDB, 0x9E, 0xE5));
        assert_eq!(look.text, Color32::from_rgba_unmultiplied(255, 255, 255, 128));
        // what is missing or makes no sense is as in its own theme
        assert_eq!(look.card, Color32::WHITE);
        assert!(look_of(&Value::Null, true).dark && !look_of(&Value::Null, false).dark);
    }

    /// Every text that the window shows is available in all three translated languages.
    #[test]
    fn speaks_translated_languages() {
        for (app, effects) in [(include_str!("fr.json"), include_str!("../bmw/fr.json")), (include_str!("ko.json"), include_str!("../bmw/ko.json")), (include_str!("zh.json"), include_str!("../bmw/zh.json"))] {
            let words: serde_json::Map<String, Value> = serde_json::from_str(app).unwrap();
            let effects: serde_json::Map<String, Value> = serde_json::from_str(effects).unwrap();
            let source = include_str!("ui.rs").split("#[cfg(test)]").next().unwrap();
            for text in ANIMATIONS.iter().chain(&WINDOWS).chain(&SCHEMES).chain(&POWERS).chain(&PLANS) {
                assert!(words.contains_key(*text), "{text}");
            }
            for start in ["tr(\"", "EDGE, \"", "button(ui, &look, \"", "item(ui, &look, \"", "heading(ui, &look, \"", "link(\"", "HEART, \"", "EYE, \"", "TARGET, \"", "CLEAR, \""] {
                for part in source.split(start).skip(1) {
                    let text = part.split('"').next().unwrap();
                    assert!(text == "rfgenie" || words.contains_key(text), "{text}");
                }
            }
            for effect in config::effects() {
                let check = |text: &str| assert!(text.is_empty() || effects.get(text).and_then(Value::as_str).is_some_and(|v| !v.is_empty()), "{text}");
                check(effect["label"].as_str().unwrap());
                for row in effect["rows"].as_array().unwrap() {
                    for key in ["title", "subtitle", "label"] {
                        check(row[key].as_str().unwrap_or_default());
                    }
                    for item in row["items"].as_array().into_iter().flatten() {
                        check(item.as_str().unwrap());
                    }
                    for preset in row["presets"].as_array().into_iter().flatten() {
                        check(preset["name"].as_str().unwrap());
                    }
                }
            }
        }
    }

    #[test]
    fn dictionaries_have_the_same_keys() {
        let fr: serde_json::Map<String, Value> = serde_json::from_str(include_str!("fr.json")).unwrap();
        let zh: serde_json::Map<String, Value> = serde_json::from_str(include_str!("zh.json")).unwrap();
        let ko: serde_json::Map<String, Value> = serde_json::from_str(include_str!("ko.json")).unwrap();
        let fr_effects: serde_json::Map<String, Value> = serde_json::from_str(include_str!("../bmw/fr.json")).unwrap();
        let zh_effects: serde_json::Map<String, Value> = serde_json::from_str(include_str!("../bmw/zh.json")).unwrap();
        let ko_effects: serde_json::Map<String, Value> = serde_json::from_str(include_str!("../bmw/ko.json")).unwrap();
        assert_eq!(fr.len(), zh.len());
        assert_eq!(fr.len(), ko.len());
        assert_eq!(fr_effects.len(), zh_effects.len());
        assert_eq!(fr_effects.len(), ko_effects.len());
        for key in fr.keys() { assert!(zh.contains_key(key) && ko.contains_key(key), "{key}"); }
        for key in fr_effects.keys() { assert!(zh_effects.contains_key(key) && ko_effects.contains_key(key), "{key}"); }
    }
}
