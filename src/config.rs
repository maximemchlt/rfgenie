//! What the user chose: the profiles, as in Burn My Windows (one says which effects are on, with their settings, and for which windows
//! it holds), in %APPDATA%\rfgenie\settings.json. Written by the settings window, read by the program in the background.

use serde_json::{Map, Value, json};
use std::collections::HashMap;
use std::path::PathBuf;
use std::sync::OnceLock;
use std::sync::atomic::{AtomicU8, Ordering::Relaxed};

/// An effect as `tools/import.py` found it: `nick`, `label`, `rows` (its page), `slots` and `inputs` (what its shader wants), `defaults`.
pub fn effects() -> &'static [Value] {
    static ALL: OnceLock<Vec<Value>> = OnceLock::new();
    ALL.get_or_init(|| serde_json::from_str(include_str!("../bmw/effects.json")).expect("effects.json"))
}

pub const GENIE: usize = 0;

pub fn nick(effect: usize) -> &'static str {
    effects()[effect]["nick"].as_str().unwrap_or_default()
}

pub fn index(nick: &str) -> Option<usize> {
    effects().iter().position(|e| e["nick"] == nick)
}

/// Only what differs from the defaults.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct Profile(pub Map<String, Value>);

pub const APP: &str = "profile-app";
pub const ANIMATION: &str = "profile-animation-type";
pub const WINDOW: &str = "profile-window-type";
pub const COLORS: &str = "profile-color-scheme";
pub const POWER: &str = "profile-power-mode";
pub const PLAN: &str = "profile-power-profile";
pub const PRIORITY: &str = "profile-high-priority";

fn default(key: &str) -> Value {
    match key {
        APP => json!(""),
        PRIORITY => json!(false),
        _ => effects().iter().find_map(|e| e["defaults"].get(key)).cloned().unwrap_or(json!(0)),
    }
}

impl Profile {
    /// (a value of another kind, written by hand, is as good as none)
    pub fn get(&self, key: &str) -> Value {
        let or = default(key);
        self.0.get(key).filter(|v| std::mem::discriminant(*v) == std::mem::discriminant(&or)).cloned().unwrap_or(or)
    }
    pub fn number(&self, key: &str) -> f32 {
        self.get(key).as_f64().unwrap_or(0.0) as f32
    }
    pub fn on(&self, key: &str) -> bool {
        self.get(key).as_bool().unwrap_or(false)
    }
    pub fn text(&self, key: &str) -> String {
        self.get(key).as_str().unwrap_or_default().to_string()
    }
    /// Red, green, blue and opacity, 0 to 1.
    pub fn color(&self, key: &str) -> [f32; 4] {
        parse_color(&self.text(key)).or_else(|| parse_color(default(key).as_str()?)).unwrap_or([1.0; 4])
    }
    pub fn set(&mut self, key: &str, value: Value) {
        if value == default(key) {
            self.0.remove(key);
        } else {
            self.0.insert(key.into(), value);
        }
    }
    pub fn enabled(&self, effect: usize) -> bool {
        self.on(&format!("{}-enable-effect", nick(effect)))
    }
    pub fn enable(&mut self, effect: usize, on: bool) {
        self.set(&format!("{}-enable-effect", nick(effect)), json!(on));
    }
    pub fn ms(&self, effect: usize) -> u64 {
        self.number(&format!("{}-animation-time", nick(effect))).clamp(50.0, 10_000.0) as u64
    }

    fn priority(&self) -> u32 {
        let set = |k: &str| (self.number(k) > 0.0) as u32;
        let app = if self.text(APP).is_empty() { 0 } else { 10 };
        app + set(ANIMATION) + set(WINDOW) + set(COLORS) + set(POWER) + set(PLAN) + if self.on(PRIORITY) { 100 } else { 0 }
    }

    /// `now` is asked only when the profile cares: the colours (1 light, 2 dark), the power (1 battery, 2 plugged in), the plan (1 to 3).
    fn holds(&self, moment: Moment, app: &str, dialog: bool, now: &dyn Fn() -> [u32; 3]) -> bool {
        let want = |k: &str| self.number(k) as u32;
        let is = |k: &str, v: u32| want(k) == 0 || want(k) == v;
        let apps = self.text(APP).to_lowercase();
        is(ANIMATION, moment as u32)
            && is(WINDOW, if dialog { 2 } else { 1 })
            && (apps.trim().is_empty() || apps.split('|').any(|a| a.trim() == app))
            && ([COLORS, POWER, PLAN].iter().all(|k| want(k) == 0) || {
                let [colors, power, plan] = now();
                is(COLORS, colors) && is(POWER, power) && (is(PLAN, plan) || want(PLAN) == 4 && plan < 3 || want(PLAN) == 5 && plan > 1)
            })
    }
}

/// `#rgb` colours are not used by the original: only `rgb(…)` and `rgba(…)`.
pub fn parse_color(s: &str) -> Option<[f32; 4]> {
    let inside = s.trim().strip_prefix("rgb")?.trim_start_matches('a').trim().strip_prefix('(')?.strip_suffix(')')?;
    let n: Vec<f32> = inside.split(',').map(|p| p.trim().parse().ok()).collect::<Option<_>>()?;
    let part = |i: usize| n.get(i).map(|v| (v / 255.0).clamp(0.0, 1.0));
    Some([part(0)?, part(1)?, part(2)?, n.get(3).copied().unwrap_or(1.0).clamp(0.0, 1.0)])
}

pub fn color_text([r, g, b, a]: [f32; 4]) -> String {
    let whole = |v: f32| (v * 255.0).round() as u8;
    format!("rgba({}, {}, {}, {})", whole(r), whole(g), whole(b), (a * 1000.0).round() / 1000.0)
}

/// What happens to a window, numbered as in the list "Type d'animation" (0 is any). The last two are not in the original, which has
/// no effects for minimized windows.
#[derive(Clone, Copy, Debug, PartialEq)]
pub enum Moment {
    Open = 1,
    Close = 2,
    Minimize = 3,
    Restore = 4,
}

#[derive(Clone, Debug, PartialEq)]
pub struct Store {
    pub profiles: Vec<Profile>,
    /// The one the settings window shows.
    pub active: usize,
    pub reopen: bool,
    pub open: bool,
    /// "auto" (rustyfiles, else Windows), "en", "fr" or "zh".
    pub language: String,
}

impl Default for Store {
    fn default() -> Self {
        // what the addon is for: windows go to the dock like on a Mac. Only real windows, which have an icon there
        let mut p = Profile::default();
        p.enable(GENIE, true);
        p.enable(index("fire").unwrap_or(GENIE + 1), false);
        p.set(WINDOW, json!(1));
        Store { profiles: vec![p], active: 0, reopen: true, open: true, language: "auto".into() }
    }
}

pub fn file() -> PathBuf {
    PathBuf::from(std::env::var_os("APPDATA").unwrap_or_default()).join("rfgenie").join("settings.json")
}

impl Store {
    pub fn load() -> Store {
        Store::parse(&std::fs::read_to_string(file()).unwrap_or_default())
    }

    /// Whatever cannot be read is as it was made: a file edited by hand must not stop the program.
    fn parse(text: &str) -> Store {
        let v: Value = serde_json::from_str(text).unwrap_or_default();
        let mut s = Store { reopen: v["reopen"].as_bool().unwrap_or(true), open: v["open"].as_bool().unwrap_or(true), language: v["language"].as_str().unwrap_or("auto").into(), ..Store::default() };
        let profiles: Vec<Profile> = v["profiles"].as_array().into_iter().flatten().filter_map(|p| p.as_object().cloned().map(Profile)).collect();
        if !profiles.is_empty() {
            s.active = v["active"].as_u64().map_or(0, |a| a as usize).min(profiles.len() - 1);
            s.profiles = profiles;
        } else if v["minimize"].is_object() || v["close"].is_object() {
            s.profiles = Store::from_v2(&v);
        }
        s
    }

    /// The file of version 0.2: one effect and its length for minimizing, one for closing.
    fn from_v2(v: &Value) -> Vec<Profile> {
        let one = |name: &str| {
            let mut p = Store::default().profiles.remove(0);
            let old = v[name]["effect"].as_str().unwrap_or("genie");
            p.enable(GENIE, false);
            if let Some(e) = index(if old == "glass" { "broken-glass" } else { old }) {
                p.enable(e, true);
                if let Some(ms) = v[name]["ms"].as_u64() {
                    p.set(&format!("{}-animation-time", nick(e)), json!(ms));
                }
            }
            p
        };
        let (minimize, mut close) = (one("minimize"), one("close"));
        if minimize == close {
            return vec![minimize];
        }
        close.set(ANIMATION, json!(Moment::Close as u32));
        vec![minimize, close]
    }

    pub fn save(&self) -> std::io::Result<()> {
        let file = file();
        std::fs::create_dir_all(file.parent().unwrap_or(&file))?;
        let profiles: Vec<&Map<String, Value>> = self.profiles.iter().map(|p| &p.0).collect();
        let text = format!("{:#}\n", json!({ "active": self.active, "reopen": self.reopen, "open": self.open, "language": self.language, "profiles": profiles }));
        // (in one step: the other program may be reading it)
        let new = file.with_extension("new");
        std::fs::write(&new, text)?;
        std::fs::rename(new, file)
    }

    /// New windows are kept unseen only if some effect waits for them.
    pub fn veil(&self) {
        let any = self.profiles.iter().any(|p| (0..effects().len()).any(|e| p.enabled(e)));
        crate::veil::ON.store(self.open && any, Relaxed);
        crate::veil::DIALOGS.store(self.dialogs(), Relaxed);
    }

    /// Whether any profile has something for dialogs: they are not followed for nothing.
    pub fn dialogs(&self) -> bool {
        self.profiles.iter().any(|p| p.number(WINDOW) != 1.0 && (0..effects().len()).any(|e| p.enabled(e)))
    }

    /// The effect for this moment and the profile with its settings. `like`: the effect the window left with, kept if it is on here too.
    pub fn choose(&self, moment: Moment, app: &str, dialog: bool, like: Option<usize>, chance: f32) -> Option<(usize, usize)> {
        let mut order: Vec<usize> = (0..self.profiles.len()).collect();
        order.sort_by_key(|&i| std::cmp::Reverse(self.profiles[i].priority()));
        let at = order.into_iter().find(|&i| self.profiles[i].holds(moment, app, dialog, &surroundings))?;
        let on: Vec<usize> = (0..effects().len()).filter(|&e| self.profiles[at].enabled(e)).collect();
        let effect = like.filter(|e| on.contains(e)).or_else(|| on.get((chance * on.len() as f32) as usize).copied())?;
        Some((effect, at))
    }
}

/// A number in the user's part of the registry.
pub fn registry(path: &str, name: &str) -> Option<u32> {
    use windows::Win32::System::Registry::*;
    use windows::core::HSTRING;
    let (mut value, mut size) = (0u32, 4u32);
    unsafe { RegGetValueW(HKEY_CURRENT_USER, &HSTRING::from(path), &HSTRING::from(name), RRF_RT_REG_DWORD, None, Some((&raw mut value).cast()), Some(&mut size)) }.ok().ok()?;
    Some(value)
}

/// 0 = English, 1 = French, 2 = Chinese; set at startup or when the user picks a language.
static LANGUAGE: AtomicU8 = AtomicU8::new(0);

/// The language to speak: rfgenie's setting, else rustyfiles', else Windows'.
/// `None` (or "auto") falls back to Windows' UI language: French (0x0c), Chinese (0x04), English otherwise.
pub fn speak(language: Option<&str>) {
    let code = match language {
        Some(l) if l.starts_with("fr") => "fr",
        Some(l) if l.starts_with("zh") => "zh",
        Some(l) if l.starts_with("en") => "en",
        _ => {
            let ui = unsafe { windows::Win32::Globalization::GetUserDefaultUILanguage() } & 0x3ff;
            if ui == 0x0c { "fr" } else if ui == 0x04 { "zh" } else { "en" }
        }
    };
    LANGUAGE.store(match code { "fr" => 1, "zh" => 2, _ => 0 }, Relaxed);
}

pub fn french() -> bool {
    LANGUAGE.load(Relaxed) == 1
}

pub fn chinese() -> bool {
    LANGUAGE.load(Relaxed) == 2
}

/// An English text in the language spoken. (What has no translation stays, and so does what is no text of the program's.)
pub fn tr(english: &str) -> &str {
    static FR: OnceLock<HashMap<String, String>> = OnceLock::new();
    static ZH: OnceLock<HashMap<String, String>> = OnceLock::new();
    let read = |s| serde_json::from_str::<HashMap<String, String>>(s).unwrap();
    let words = if french() {
        Some(FR.get_or_init(|| {
            let mut all = read(include_str!("../bmw/fr.json"));
            all.extend(read(include_str!("fr.json")));
            all
        }))
    } else if chinese() {
        Some(ZH.get_or_init(|| {
            let mut all = read(include_str!("../bmw/zh.json"));
            all.extend(read(include_str!("zh.json")));
            all
        }))
    } else {
        None
    };
    words.and_then(|w| w.get(english)).map_or(english.trim_end(), String::as_str)
}

/// The file of a font of Windows', by its name there ("Arial (TrueType)").
pub fn font_file(name: &str) -> Option<String> {
    use windows::Win32::System::Registry::*;
    use windows::core::{HSTRING, w};
    let mut text = [0u16; 260];
    let mut size = size_of_val(&text) as u32;
    unsafe { RegGetValueW(HKEY_LOCAL_MACHINE, w!(r"SOFTWARE\Microsoft\Windows NT\CurrentVersion\Fonts"), &HSTRING::from(name), RRF_RT_REG_SZ, None, Some(text.as_mut_ptr().cast()), Some(&mut size)) }.ok().ok()?;
    Some(String::from_utf16_lossy(text.split(|c| *c == 0).next()?))
}

pub fn dark() -> bool {
    registry(r"Software\Microsoft\Windows\CurrentVersion\Themes\Personalize", "AppsUseLightTheme") == Some(0)
}

fn surroundings() -> [u32; 3] {
    use windows::Win32::System::Power::{GetSystemPowerStatus, SYSTEM_POWER_STATUS};
    use windows::core::GUID;
    #[link(name = "powrprof", kind = "raw-dylib")]
    unsafe extern "system" {
        /// The slider "Mode d'alimentation" of Windows' settings.
        fn PowerGetEffectiveOverlayScheme(scheme: *mut GUID) -> u32;
    }
    const SAVING: GUID = GUID::from_u128(0x961cc777_2547_4f9d_8174_7d86181b8a7a);
    const FAST: GUID = GUID::from_u128(0xded574b5_45a0_4f42_8737_46345c09c238);
    let mut s = SYSTEM_POWER_STATUS::default();
    let _ = unsafe { GetSystemPowerStatus(&mut s) };
    let mut scheme = GUID::zeroed();
    unsafe { PowerGetEffectiveOverlayScheme(&mut scheme) };
    let plan = if s.SystemStatusFlag == 1 || scheme == SAVING { 1 } else if scheme == FAST { 3 } else { 2 };
    [if dark() { 2 } else { 1 }, if s.ACLineStatus == 0 { 1 } else { 2 }, plan]
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_old_file_is_taken_over() {
        let s = Store::parse(r#"{"close":{"effect":"genie","ms":200},"minimize":{"effect":"genie","ms":200},"open":false,"reopen":true}"#);
        assert_eq!((s.profiles.len(), s.open, s.reopen), (1, false, true));
        assert!(s.profiles[0].enabled(GENIE) && s.profiles[0].ms(GENIE) == 200 && !s.profiles[0].enabled(index("fire").unwrap()));
        let s = Store::parse(r#"{"close":{"effect":"glass","ms":900},"minimize":{"effect":"none","ms":200}}"#);
        assert_eq!(s.choose(Moment::Minimize, "a", false, None, 0.0), None);
        assert_eq!(s.choose(Moment::Close, "a", false, None, 0.0), Some((index("broken-glass").unwrap(), 1)));
    }

    #[test]
    fn a_bad_file_does_no_harm() {
        for text in ["", "[1]", r#"{"profiles":[],"active":9}"#, r#"{"profiles":3,"minimize":1}"#] {
            assert_eq!(Store::parse(text), Store::default(), "{text}");
        }
        let s = Store::parse(r#"{"active":7,"profiles":[{"fire-scale":"big","fire-color-1":"red","profile-app":4}]}"#);
        assert_eq!((s.active, s.profiles[0].number("fire-scale"), s.profiles[0].text(APP)), (0, 1.0, String::new()));
        assert_eq!(s.profiles[0].color("fire-color-1")[3], 0.0);
    }

    #[test]
    fn the_best_profile_wins() {
        let mut s = Store::default();
        let (fire, tv) = (index("fire").unwrap(), index("tv").unwrap());
        let mut p = Profile::default();
        p.set(APP, json!("Brave | code"));
        p.enable(tv, true);
        s.profiles.push(p);
        assert_eq!(s.choose(Moment::Open, "brave", false, None, 0.0), Some((fire, 1)));
        assert_eq!(s.choose(Moment::Open, "brave", true, None, 0.99), Some((tv, 1)));
        assert_eq!(s.choose(Moment::Restore, "brave", false, Some(tv), 0.0), Some((tv, 1)), "comes back as it went");
        assert_eq!(s.choose(Moment::Open, "bravely", false, None, 0.0), Some((GENIE, 0)));
        assert_eq!(s.choose(Moment::Open, "bravely", true, None, 0.0), None);
        s.profiles[0].set(PRIORITY, json!(true));
        assert_eq!(s.choose(Moment::Open, "brave", false, None, 0.0), Some((GENIE, 0)));
    }

    #[test]
    fn colours_come_back() {
        let c = parse_color("rgba(255, 76, 38, 0.9)").unwrap();
        assert_eq!(color_text(c), "rgba(255, 76, 38, 0.9)");
        assert_eq!((parse_color("rgb(1,2)"), parse_color("#fff"), parse_color("rgb(0,0,255)")), (None, None, Some([0.0, 0.0, 1.0, 1.0])));
        // every default of the original can be read
        for (k, v) in effects().iter().flat_map(|e| e["defaults"].as_object().unwrap()) {
            assert!(!v.is_string() || parse_color(v.as_str().unwrap()).is_some(), "{k} {v}");
        }
    }
}
