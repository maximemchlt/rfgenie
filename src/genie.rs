//! The shape of the genie effect, screen px. Pure.

#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Rect {
    pub l: f32,
    pub t: f32,
    pub r: f32,
    pub b: f32,
}

/// Where the window goes: the icon's centre and width.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Target {
    pub x: f32,
    pub y: f32,
    pub w: f32,
}

fn smooth(x: f32) -> f32 {
    let x = x.clamp(0.0, 1.0);
    x * x * (3.0 - 2.0 * x)
}

fn lerp(a: f32, b: f32, k: f32) -> f32 {
    a + (b - a) * k
}

/// Row `v` (0 top, 1 bottom) of the window at time `t` (0 to 1): `(y, left, right)`.
/// As on macOS the bottom is drawn into the icon first and the top then slides down the two curves.
pub fn row(v: f32, t: f32, src: Rect, to: Target) -> (f32, f32, f32) {
    let top = lerp(src.t, to.y, smooth((t - 0.2) / 0.8));
    let bottom = lerp(src.b, to.y, smooth(t / 0.5));
    let y = lerp(top, bottom, v);
    let down = (y - src.t) / (to.y - src.t).max(1.0);
    let k = smooth(down) * smooth(t / 0.4);
    // (a window lower than the icon, or a time at the very end, must still finish in the icon)
    let k = k.max(smooth((t - 0.8) / 0.2));
    (y, lerp(src.l, to.x - to.w / 2.0, k), lerp(src.r, to.x + to.w / 2.0, k))
}

#[cfg(test)]
mod tests {
    use super::*;
    const TO: Target = Target { x: 900.0, y: 1042.0, w: 41.0 };

    #[test]
    fn starts_as_the_window_and_ends_in_the_icon() {
        // the last two: a maximized window over the dock, and one lying lower than the icon
        for src in [Rect { l: 100.0, t: 50.0, r: 900.0, b: 700.0 }, Rect { l: 0.0, t: 0.0, r: 1920.0, b: 1080.0 }, Rect { l: 5.0, t: 1050.0, r: 300.0, b: 1300.0 }] {
            for i in 0..=20 {
                let v = i as f32 / 20.0;
                assert_eq!(row(v, 0.0, src, TO), (lerp(src.t, src.b, v), src.l, src.r));
                let (y, l, r) = row(v, 1.0, src, TO);
                assert!((y - TO.y).abs() < 0.01 && (l - 879.5).abs() < 0.01 && (r - 920.5).abs() < 0.01);
            }
        }
    }

    #[test]
    fn never_folds_over_itself() {
        let src = Rect { l: 100.0, t: 50.0, r: 900.0, b: 700.0 };
        for t in (0..=100).map(|i| i as f32 / 100.0) {
            let rows: Vec<_> = (0..=100).map(|i| row(i as f32 / 100.0, t, src, TO)).collect();
            assert!(rows.windows(2).all(|p| p[1].0 >= p[0].0 - 0.01), "t={t}");
            assert!(rows.iter().all(|r| r.2 - r.1 >= TO.w - 0.01), "t={t}");
        }
    }
}
