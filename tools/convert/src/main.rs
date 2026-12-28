//! Turns the shaders of Burn My Windows (GLSL, `bmw/shaders`) into Direct3D's (`bmw/hlsl`), and lists where each one expects its
//! inputs (`bmw/slots.json`). Run by hand when they change: `cargo run --release -- ../../bmw`

use std::fmt::Write;
use std::path::Path;

/// What GNOME gives every shader, see `common.glsl`. Each input has a whole slot of its own, so that no layout has to be worked out.
const PRELUDE: &str = r#"#version 450
layout(location = 0) in vec2 iTexCoord;
layout(location = 0) out vec4 outputColor;
layout(std140, binding = 0) uniform Inputs { vec4 U[32]; };
layout(binding = 1) uniform sampler2D uTexture;
#define uForOpening (U[0].x > 0.5)
#define uIsFullscreen (U[0].y > 0.5)
#define uProgress U[0].z
#define uDuration U[0].w
#define uSize U[1].xy
#define uPadding U[1].z
#define uLayer U[1].w
#define uLayerSize U[2].xy
#define uTexRect U[3]
#define texture2D(s, c) textureLod(s, c, 0.0)
vec4 getInputColor(vec2 coords) {
  // (the picture has no shadow around it: uPadding is empty space that is only reckoned with)
  vec2 p = (coords * uSize - uPadding) / (uSize - 2.0 * uPadding);
  // (some effects end with a division by zero: what is not a number is outside too)
  vec4 color = vec4(0.0);
  if (p.x > -0.01 && p.x < 1.01 && p.y > -0.01 && p.y < 1.01) color = texture2D(uTexture, p);
  if (color.a > 0.0) color.rgb /= color.a;
  return color;
}
void setOutputColor(vec4 c) {
  c = clamp(c, 0.0, 1.0);
  outputColor = vec4(c.rgb * c.a, c.a);
}
vec2 getLayerPx() { return uTexRect.xy + iTexCoord.st * uTexRect.zw; }
vec4 getLayerColor(vec2 p) {
  p = clamp(p, vec2(0.5), uLayerSize - 0.5);
  return getInputColor((p - uTexRect.xy) / uTexRect.zw);
}
"#;
const FIRST: usize = 4;

fn convert(source: &str) -> Result<String, Box<dyn std::error::Error>> {
    use glslang::*;
    let compiler = Compiler::acquire().ok_or("glslang")?;
    let source = ShaderSource::try_from(source.to_string())?;
    let input = ShaderInput::new(&source, ShaderStage::Fragment, &CompilerOptions::default(), None::<&[(&str, Option<&str>)]>, None)?;
    let shader = Shader::new(compiler, input)?;
    let mut program = Program::new(compiler);
    program.add_shader(&shader);
    let words = program.compile(ShaderStage::Fragment)?;

    use spirv_cross2::compile::{CompilableTarget, hlsl::HlslShaderModel};
    use spirv_cross2::{Compiler as Cross, Module, targets::Hlsl};
    let cross = Cross::<Hlsl>::new(Module::from_words(&words))?;
    let mut options = Hlsl::options();
    options.shader_model = HlslShaderModel::ShaderModel5_0;
    Ok(cross.compile(&options)?.to_string())
}

fn main() -> Result<(), Box<dyn std::error::Error>> {
    let root = std::env::args().nth(1).ok_or("the bmw folder?")?;
    let root = Path::new(&root);
    let common = std::fs::read_to_string(root.join("shaders/common.glsl"))?;
    let common = common.split_once("#endif  // ---").and_then(|c| c.1.split_once('\n')).ok_or("common.glsl changed")?.1;
    let mut files: Vec<_> = std::fs::read_dir(root.join("shaders"))?.flatten().map(|f| f.path()).filter(|f| f.extension().is_some_and(|e| e == "frag")).collect();
    files.sort();
    let mut slots = String::new();
    let mut bad = 0;
    for file in files {
        let nick = file.file_stem().unwrap().to_str().unwrap();
        let (mut head, mut body, mut names) = (PRELUDE.to_string(), String::new(), Vec::new());
        for line in std::fs::read_to_string(&file)?.lines() {
            let mut words = line.split(';').next().unwrap().split_whitespace();
            // a negative number to an even power: some drivers square it, Direct3D does not
            let line = &line.replace("pow((t - 0.5) / (0.5), power)", "pow(abs((t - 0.5) / (0.5)), power)").replace("-1.0 * pow((uv.", "-1.0 * pow(abs(uv.");
            match (words.next(), words.next(), words.next()) {
                (Some("uniform"), Some("sampler2D"), Some(name)) => writeln!(head, "layout(binding = 2) uniform sampler2D {name};")?,
                (Some("uniform"), Some(kind), Some(name)) => {
                    let slot = FIRST + names.len();
                    match kind {
                        "bool" => writeln!(head, "#define {name} (U[{slot}].x > 0.5)")?,
                        "float" => writeln!(head, "#define {name} U[{slot}].x")?,
                        "vec2" => writeln!(head, "#define {name} U[{slot}].xy")?,
                        "vec3" => writeln!(head, "#define {name} U[{slot}].xyz")?,
                        "vec4" => writeln!(head, "#define {name} U[{slot}]")?,
                        _ => return Err(format!("{nick}: {line}").into()),
                    }
                    names.push(format!("{name:?}"));
                }
                _ => {
                    body += line;
                    body.push('\n');
                }
            }
        }
        match convert(&format!("{head}{common}{body}")) {
            Ok(hlsl) => std::fs::write(root.join("hlsl").join(format!("{nick}.hlsl")), hlsl)?,
            Err(e) => {
                bad += 1;
                println!("{nick}: {e}");
            }
        }
        writeln!(slots, "  {nick:?}: [{}],", names.join(", "))?;
    }
    std::fs::write(root.join("slots.json"), format!("{{\n{}\n}}\n", slots.trim_end().trim_end_matches(',')))?;
    if bad > 0 { Err(format!("{bad} not converted").into()) } else { Ok(()) }
}
