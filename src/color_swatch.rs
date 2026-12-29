//! Keep egui's color picker intact and name only its existing accessibility node.
use eframe::egui::{Response, Ui};

pub fn show(ui: &mut Ui, color: &mut [u8; 4], title: &str, index: usize, count: usize) -> Response {
    let name = if count > 1 {
        format!("{title} {}", index + 1)
    } else {
        title.to_owned()
    };
    ui.color_edit_button_srgba_unmultiplied(color)
        .accessible_name(name)
}

#[cfg(test)]
mod tests {
    use super::*;
    use eframe::egui::{Context, FontDefinitions, Role, accesskit::Action};

    #[test]
    fn translated_color_swatch_keeps_color_role_and_value() {
        let ctx = Context::default();
        ctx.set_fonts(FontDefinitions::empty());
        ctx.enable_accesskit();
        let mut original = [32, 128, 200, 96];
        let mut translated = original;
        let mut another = original;
        let mut single = original;
        let mut output = ctx.run_ui(Default::default(), |ui| {
            let original_response = ui
                .push_id("original", |ui| {
                    ui.color_edit_button_srgba_unmultiplied(&mut original)
                })
                .inner;
            let translated_response = ui
                .push_id("translated", |ui| show(ui, &mut translated, "색상", 0, 2))
                .inner;
            let another_response = ui
                .push_id("another", |ui| show(ui, &mut another, "색상", 1, 2))
                .inner;
            let single_response = ui
                .push_id("single", |ui| show(ui, &mut single, "색상", 0, 1))
                .inner;
            assert_eq!(original_response.changed(), single_response.changed());
            assert_eq!(original_response.changed(), translated_response.changed());
            assert_eq!(original_response.changed(), another_response.changed());
        });
        // The headless test intentionally does not render texture deltas.
        output.textures_delta.clear();
        assert_eq!(original[3], 96);
        assert_eq!(original, translated);
        assert_eq!(original, another);
        assert_eq!(original, single);

        let update = output
            .platform_output
            .accesskit_update
            .expect("AccessKit tree");
        let swatches: Vec<_> = update
            .nodes
            .iter()
            .map(|(_, node)| node)
            .filter(|node| node.role() == Role::ColorWell)
            .collect();
        assert_eq!(swatches.len(), 4);
        let baseline = swatches
            .iter()
            .find(|node| node.label() == Some("Color"))
            .expect("original swatch");
        // The existing picker rounds RGB through its premultiplied representation.
        assert_eq!(baseline.value(), Some("#207fc760"));
        assert!(baseline.supports_action(Action::Click));
        for label in ["색상 1", "색상 2", "색상"] {
            let localized = swatches
                .iter()
                .find(|node| node.label() == Some(label))
                .expect("translated swatch");
            assert_eq!(localized.value(), baseline.value());
            assert!(localized.value().is_some());
            assert_eq!(localized.role(), baseline.role());
            for action in [Action::Click, Action::Focus] {
                assert_eq!(
                    localized.supports_action(action),
                    baseline.supports_action(action)
                );
            }
        }
    }
}
