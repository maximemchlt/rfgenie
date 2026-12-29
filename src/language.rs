//! Interface language. Rustyfiles' explicit choice takes precedence over Windows.
use std::collections::HashMap;
use std::sync::OnceLock;
use std::sync::atomic::{AtomicU8, Ordering::Relaxed};

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Language {
    English,
    French,
    Korean,
}

static ACTIVE: AtomicU8 = AtomicU8::new(Language::English as u8);

pub fn select(language: Option<&str>, windows_language: impl FnOnce() -> u16) -> Language {
    match language {
        // Preserve the existing French detection and English fallback policy.
        Some(l) if l.starts_with("fr") => Language::French,
        Some(l)
            if l.split(['-', '_'])
                .next()
                .is_some_and(|p| p.eq_ignore_ascii_case("ko")) =>
        {
            Language::Korean
        }
        Some(_) => Language::English,
        None => match windows_language() & 0x3ff {
            0x0c => Language::French,
            0x12 => Language::Korean,
            _ => Language::English,
        },
    }
}

pub fn set(language: Language) {
    ACTIVE.store(language as u8, Relaxed);
}

fn active() -> Language {
    match ACTIVE.load(Relaxed) {
        x if x == Language::French as u8 => Language::French,
        x if x == Language::Korean as u8 => Language::Korean,
        _ => Language::English,
    }
}

pub fn french() -> bool {
    active() == Language::French
}

pub fn korean() -> bool {
    active() == Language::Korean
}

fn words(
    cache: &'static OnceLock<HashMap<String, String>>,
    effects: &str,
    app: &str,
) -> &'static HashMap<String, String> {
    cache.get_or_init(|| {
        let read = |s| serde_json::from_str::<HashMap<String, String>>(s).unwrap();
        let mut all = read(effects);
        all.extend(read(app));
        all
    })
}

fn translate(language: Language, english: &str) -> &str {
    static FRENCH: OnceLock<HashMap<String, String>> = OnceLock::new();
    static KOREAN: OnceLock<HashMap<String, String>> = OnceLock::new();
    let dictionary = match language {
        Language::English => return english.trim_end(),
        Language::French => words(
            &FRENCH,
            include_str!("../bmw/fr.json"),
            include_str!("fr.json"),
        ),
        Language::Korean => words(
            &KOREAN,
            include_str!("../bmw/ko.json"),
            include_str!("ko.json"),
        ),
    };
    dictionary.get(english).map_or(english, String::as_str)
}

/// All titles the settings window may have, so the single-instance lookup
/// still finds it after a language change.
pub fn title_candidates(english: &'static str) -> [&'static str; 3] {
    [Language::English, Language::French, Language::Korean]
        .map(|language| translate(language, english))
}

/// Unknown strings (including user-provided content) retain their original value.
pub fn tr(english: &str) -> &str {
    translate(active(), english)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn language_selection_respects_rustyfiles_before_windows() {
        for tag in ["ko", "ko-KR", "KO_kr"] {
            assert_eq!(select(Some(tag), || 0x040c), Language::Korean);
        }
        assert_eq!(select(Some("fr-FR"), || 0x0412), Language::French);
        for tag in ["en-US", "de-DE", "kok", ""] {
            assert_eq!(select(Some(tag), || 0x0412), Language::English);
        }
        assert_eq!(select(None, || 0x0412), Language::Korean);
        assert_eq!(select(None, || 0x040c), Language::French);
        assert_eq!(select(None, || 0x0409), Language::English);
    }

    #[test]
    fn window_lookup_recognizes_every_localized_title() {
        assert_eq!(
            title_candidates("rfgenie: window animations"),
            [
                "rfgenie: window animations",
                "rfgenie : animations des fenêtres",
                "rfgenie: 창 애니메이션",
            ]
        );
        assert_eq!(translate(Language::Korean, "Menu"), "메뉴");
    }

    #[test]
    fn translates_both_app_and_effect_words_without_changing_fallbacks() {
        assert_eq!(translate(Language::Korean, "Close"), "닫기");
        assert_eq!(translate(Language::Korean, "Fire"), "불꽃");
        assert_eq!(translate(Language::Korean, "Any "), "모두");
        assert_eq!(translate(Language::French, "Fire"), "Feu");
        assert_eq!(translate(Language::English, "Any "), "Any");
        assert_eq!(translate(Language::Korean, "user input "), "user input ");
        assert_eq!(translate(Language::French, "user input "), "user input ");
    }
}
