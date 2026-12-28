//! What is drawn for an effect: the genie's triangles, or the boxes on which a shader of Burn My Windows draws, with its inputs.
//! The numbers that the original works out in JavaScript (src/effects/*.js there) are worked out here.

use crate::config::{self, Profile};
use crate::genie::{self, Rect, Target};
use serde_json::Value;

/// Place (screen px), place in the picture, opacity, brightness.
#[repr(C)]
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct Vertex {
    pub x: f32,
    pub y: f32,
    pub u: f32,
    pub v: f32,
    pub alpha: f32,
    pub shade: f32,
}

const ROWS: usize = 120;
/// Nothing has more corners than this.
pub const MOST: usize = ROWS * 6;

fn quad(out: &mut Vec<Vertex>, [a, b, c, d]: [Vertex; 4]) {
    out.extend([a, b, c, c, b, d]);
}

/// At `t`, 0 (the window as it is) to 1 (gone). Played backwards to come back.
pub fn genie(t: f32, from: Rect, to: Target) -> Vec<Vertex> {
    let mut out = Vec::with_capacity(MOST);
    let alpha = ((1.0 - t) / 0.12).clamp(0.0, 1.0);
    let line = |i: usize| {
        let v = i as f32 / ROWS as f32;
        let (y, l, r) = genie::row(v, t, from, to);
        let left = Vertex { x: l, y, u: 0.0, v, alpha, shade: 1.0 };
        [left, Vertex { x: r, u: 1.0, ..left }]
    };
    for i in 0..ROWS {
        let ([a, b], [c, d]) = (line(i), line(i + 1));
        quad(&mut out, [a, b, c, d]);
    }
    out
}

/// `part` of a picture (0 to 1) on `area` of the screen.
pub fn sheet(area: Rect, part: Rect, shade: f32) -> Vec<Vertex> {
    let mut out = Vec::with_capacity(6);
    let at = |x, y, u, v| Vertex { x, y, u, v, alpha: 1.0, shade };
    let (a, p) = (area, part);
    quad(&mut out, [at(a.l, a.t, p.l, p.t), at(a.r, a.t, p.r, p.t), at(a.l, a.b, p.l, p.b), at(a.r, a.b, p.r, p.b)]);
    out
}

pub const WHOLE: Rect = Rect { l: 0.0, t: 0.0, r: 1.0, b: 1.0 };

#[derive(Clone, Copy, Debug, PartialEq)]
pub enum Pic {
    Window,
    /// What is on the screen without the window.
    Screen,
    /// The desktop alone.
    Wall,
}

pub const SLOTS: usize = 32;

/// One box of a shader effect.
#[derive(Clone, Debug)]
pub struct Pass {
    /// The effect's shader; `None` is the picture as it is.
    pub shader: Option<usize>,
    pub pic: Pic,
    pub area: Rect,
    pub part: Rect,
    pub shade: f32,
    /// `U` in tools/convert; the progress is set at each frame.
    pub inputs: [[f32; 4]; SLOTS],
}

/// Where and how a window goes or comes.
#[derive(Clone, Copy, Debug)]
pub struct Scene {
    pub window: Rect,
    pub monitor: Rect,
    pub maximized: bool,
    /// Physical px in a logical one, which the original counts in.
    pub scale: f32,
    pub opening: bool,
    pub seconds: f32,
    pub pointer: (f32, f32),
}

/// These bend what is behind the window too.
pub fn layered(effect: usize) -> bool {
    matches!(config::nick(effect), "aperture-panels" | "morph" | "wormhole")
}

pub fn wants_wall(effect: usize, p: &Profile) -> bool {
    config::nick(effect) == "aperture-panels" && p.number("aperture-panels-backdrop") == 0.0
}

/// 0 to 1.
pub fn chance() -> f32 {
    use std::hash::{BuildHasher, Hasher};
    let x = std::collections::hash_map::RandomState::new().build_hasher().finish();
    (x >> 40) as f32 / (1u64 << 24) as f32
}

/// The empty margin that GNOME's windows have for their shadow, logical px: glows and flames reach into it.
const MARGIN: f32 = 32.0;

pub fn passes(effect: usize, p: &Profile, s: &Scene) -> Vec<Pass> {
    let nick = config::nick(effect);
    let k = s.scale;
    let (w, h) = (s.window.r - s.window.l, s.window.b - s.window.t);
    let (screen_w, screen_h) = (s.monitor.r - s.monitor.l, s.monitor.b - s.monitor.t);
    let seed = [chance(), chance()];
    // the window with its margin
    let margin = if s.maximized || layered(effect) { 0.0 } else { MARGIN };
    let (full_w, full_h) = (w + 2.0 * margin * k, h + 2.0 * margin * k);
    let doom = 2.0 * (screen_h / full_h).max(1.0);
    let grow = match nick {
        "apparition" | "broken-glass" => (2.0, 2.0),
        "doom" => (1.0, doom),
        "matrix" => (1.0, 1.0 + p.number("matrix-overshoot")),
        "shredder" => (1.0, 2.5),
        "snap" => (1.2, 1.2),
        "trex" => (1.0 + 0.5 * p.number("trex-scratch-warp"), 1.0 + 0.5 * p.number("trex-scratch-warp")),
        _ => (1.0, 1.0),
    };
    let middle = ((s.window.l + s.window.r) / 2.0, (s.window.t + s.window.b) / 2.0);
    let around = |a: f32, b: f32| Rect { l: middle.0 - a, t: middle.1 - b, r: middle.0 + a, b: middle.1 + b };
    let pointer = ((s.pointer.0 - middle.0) / full_w + 0.5, (s.pointer.1 - middle.1) / full_h + 0.5);
    let near = [pointer.0.clamp(0.0, 1.0), pointer.1.clamp(0.0, 1.0), 0.0, 0.0];

    // the layers: the part of the screen they cover, and the window in it
    let hole = |size: f32| {
        // (the middle of the window may be past the edge)
        let half = |side: f32, at: f32, most: f32| (side / 2.0 * size + 80.0 * k).min(at).min(most - at).max(8.0);
        (half(w, middle.0 - s.monitor.l, screen_w), half(h, middle.1 - s.monitor.t, screen_h))
    };
    let axes = hole(p.number("wormhole-funnel-size"));
    let mut layer = around(w / 2.0 + 64.0 * k, h / 2.0 + 64.0 * k);
    let more = match nick {
        "morph" => around(w / 2.0 + 160.0 * k, h / 2.0 + 160.0 * k),
        "wormhole" => around(axes.0, axes.1),
        _ => layer,
    };
    layer = Rect {
        l: layer.l.min(more.l).max(s.monitor.l).floor(),
        t: layer.t.min(more.t).max(s.monitor.t).floor(),
        r: layer.r.max(more.r).min(s.monitor.r).ceil(),
        b: layer.b.max(more.b).min(s.monitor.b).ceil(),
    };
    let frame = [s.window.l - layer.l, s.window.t - layer.t, w, h];
    let panel = (p.number("aperture-panels-panel-size") * k).max(1.0);
    let backdrop = p.number("aperture-panels-backdrop") as u32;
    let random = |key: &str, last: u32, r: f32| if p.number(key) as u32 == last { (r * last as f32).floor() } else { p.number(key) };
    let wave = random("aperture-panels-wave-shape", 5, seed[0]);
    let flip = random("aperture-panels-flip-axis", 2, seed[1]);
    let cake = p.on("aperture-panels-easter-egg") && chance() < 0.05;
    let yes = |b: bool| [b as u8 as f32, 0.0, 0.0, 0.0];
    let one = |v: f32| [v, 0.0, 0.0, 0.0];

    let input = |name: &str| -> [f32; 4] {
        if let Some(key) = config::effects()[effect]["inputs"][name].as_str() {
            return match p.get(key) {
                Value::Bool(b) => yes(b),
                Value::String(_) => p.color(key),
                _ => one(p.number(key)),
            };
        }
        match (nick, name) {
            (_, "uSeed" | "uCakePos") => [seed[0], seed[1], 0.0, 0.0],
            ("broken-glass", "uEpicenter") if !s.opening && p.on("broken-glass-use-pointer") => [pointer.0, pointer.1, 0.0, 0.0],
            ("broken-glass", "uEpicenter") => [0.5, 0.5, 0.0, 0.0],
            ("doom", "uActorScale") => one(doom),
            ("doom", "uHorizontalScale") => one(p.number("doom-horizontal-scale")),
            ("doom", "uVerticalScale") => one(p.number("doom-vertical-scale")),
            ("shredder", "uActorScale") => one(2.5),
            ("incinerate", "uStartPos") if p.on("incinerate-use-pointer") => near,
            // somewhere on an edge
            ("incinerate", "uStartPos") if seed[0] > seed[1] => [seed[0], (seed[1] + 0.5).floor(), 0.0, 0.0],
            ("incinerate", "uStartPos") => [(seed[0] + 0.5).floor(), seed[1], 0.0, 0.0],
            ("pixel-wipe", "uStartPos") => near,
            ("materialize", "uColor") => accent().filter(|_| p.on("materialize-use-accent-color")).unwrap_or_else(|| p.color("materialize-color")),
            ("morph", "uFrameRect") | ("aperture-panels", "uFrame") => frame,
            ("morph", "uStyle") => one(p.number("morph-style")),
            ("morph", "uStrength") => one(p.number("morph-strength")),
            ("wormhole", "uCenter") => [middle.0 - layer.l, middle.1 - layer.t, 0.0, 0.0],
            ("wormhole", "uAxes") => [axes.0, axes.1, 0.0, 0.0],
            ("wormhole", "uFrameHalf") => [w / 2.0, h / 2.0, 0.0, 0.0],
            ("wormhole", "uVoidSize") => one(p.number("wormhole-void-size")),
            ("wormhole", "uTunnelDepth") => one(p.number("wormhole-tunnel-depth")),
            ("wormhole", "uBounce") => one(p.number("wormhole-bounce")),
            ("aperture-panels", "uCell") => [w / (w / panel).round().max(1.0), h / (h / panel).round().max(1.0), 0.0, 0.0],
            ("aperture-panels", "uWaveShape") => one(wave),
            ("aperture-panels", "uVerticalAxis") => yes(flip == 0.0),
            ("aperture-panels", "uBorderStyle") => one(p.number("aperture-panels-border-style")),
            ("aperture-panels", "uBorderColor") => p.color("aperture-panels-border-color"),
            ("aperture-panels", "uBlackVoid") => yes(matches!(backdrop, 1 | 3 | 4)),
            ("aperture-panels", "uStarField") => yes(matches!(backdrop, 3 | 4)),
            ("aperture-panels", "uNebula") => yes(backdrop == 4),
            ("aperture-panels", "uStarSeed") => one(seed[0]),
            ("aperture-panels", "uShowCake") => yes(cake),
            ("aperture-panels", "uScreenOrigin") => [layer.l - s.monitor.l, layer.t - s.monitor.t, 0.0, 0.0],
            _ => {
                debug_assert!(false, "{nick} {name}");
                [0.0; 4]
            }
        }
    };

    let mut inputs = [[0.0; 4]; SLOTS];
    inputs[0] = [s.opening as u8 as f32, s.maximized as u8 as f32, 0.0, s.seconds];
    inputs[1] = [full_w / k, full_h / k, margin, 0.0];
    for (slot, name) in config::effects()[effect]["slots"].as_array().into_iter().flatten().enumerate() {
        inputs[4 + slot] = input(name.as_str().unwrap_or_default());
    }
    if !layered(effect) {
        return vec![Pass { shader: Some(effect), pic: Pic::Window, area: around(full_w / 2.0 * grow.0, full_h / 2.0 * grow.1), part: WHOLE, shade: 1.0, inputs }];
    }

    inputs[2] = [layer.r - layer.l, layer.b - layer.t, 0.0, 0.0];
    let on = |pic: Pic, number: f32, rect: [f32; 4]| {
        let mut inputs = inputs;
        inputs[1][3] = number;
        inputs[3] = rect;
        // a pixel of the box and a pixel of the layer are the same: the shader wants the place in the picture
        let part = Rect {
            l: -rect[0] / rect[2],
            t: -rect[1] / rect[3],
            r: (layer.r - layer.l - rect[0]) / rect[2],
            b: (layer.b - layer.t - rect[1]) / rect[3],
        };
        Pass { shader: Some(effect), pic, area: layer, part, shade: 1.0, inputs }
    };
    let screen = [s.monitor.l - layer.l, s.monitor.t - layer.t, screen_w, screen_h];
    let mut out = Vec::new();
    if wants_wall(effect, p) {
        let part = on(Pic::Wall, 0.0, screen).part;
        out.push(Pass { shader: None, pic: Pic::Wall, area: layer, part, shade: 1.0, inputs });
    }
    out.push(on(Pic::Screen, 0.0, screen));
    out.push(on(Pic::Window, 1.0, frame));
    out
}

/// The colour chosen in Windows' settings, a little see-through as in the original.
fn accent() -> Option<[f32; 4]> {
    let [r, g, b, _] = config::registry(r"Software\Microsoft\Windows\DWM", "AccentColor")?.to_le_bytes().map(|v| v as f32 / 255.0);
    Some([r, g, b, 0.85])
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_genie_starts_as_the_window_and_ends_invisible() {
        let from = Rect { l: 100.0, t: 50.0, r: 900.0, b: 700.0 };
        let to = Target { x: 900.0, y: 1042.0, w: 41.0 };
        let start = genie(0.0, from, to);
        assert!(start.len() <= MOST);
        for p in &start {
            assert!((p.x - (100.0 + p.u * 800.0)).abs() < 0.01 && (p.y - (50.0 + p.v * 650.0)).abs() < 0.01, "{p:?}");
            assert!(p.alpha == 1.0 && p.shade == 1.0);
        }
        assert!(genie(1.0, from, to).iter().all(|p| p.alpha == 0.0));
    }

    /// Every input of every shader is known (the assertion in `input`), fits, and is a number.
    #[test]
    fn every_shader_gets_its_inputs() {
        let monitor = Rect { l: 0.0, t: 0.0, r: 1920.0, b: 1080.0 };
        for window in [Rect { l: 100.0, t: 50.0, r: 900.0, b: 700.0 }, Rect { l: -900.0, t: 900.0, r: 100.0, b: 1500.0 }] {
            for opening in [true, false] {
                let s = Scene { window, monitor, maximized: false, scale: 1.25, opening, seconds: 1.0, pointer: (5.0, 5.0) };
                for e in 1..config::effects().len() {
                    assert!(config::effects()[e]["slots"].as_array().unwrap().len() + 4 <= SLOTS);
                    let all = passes(e, &Profile::default(), &s);
                    assert_eq!(all.len() > 1, layered(e));
                    for p in all {
                        assert!(p.area.r > p.area.l && p.area.b > p.area.t, "{} {:?}", config::nick(e), p.area);
                        assert!(p.inputs.iter().flatten().all(|v| v.is_finite()), "{}", config::nick(e));
                    }
                }
            }
        }
    }
}
