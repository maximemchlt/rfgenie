//! Compiles the shaders, so that the program neither carries their source nor compiles anything when an effect starts.

use std::fmt::Write;
use std::path::{Path, PathBuf};
use windows::Win32::Graphics::Direct3D::Fxc::{D3DCOMPILE_OPTIMIZATION_LEVEL3, D3DCompile};
use windows::core::PCSTR;

fn compile(source: &str, entry: &str, target: &str) -> Result<Vec<u8>, String> {
    let (entry, target) = (format!("{entry}\0"), format!("{target}\0"));
    let (mut code, mut errors) = (None, None);
    unsafe {
        let done = D3DCompile(source.as_ptr().cast(), source.len(), None, None, None, PCSTR(entry.as_ptr()), PCSTR(target.as_ptr()), D3DCOMPILE_OPTIMIZATION_LEVEL3, 0, &mut code, Some(&mut errors));
        let bytes = |b: windows::Win32::Graphics::Direct3D::ID3DBlob| std::slice::from_raw_parts(b.GetBufferPointer().cast::<u8>(), b.GetBufferSize()).to_vec();
        match (done, code) {
            (Ok(()), Some(code)) => Ok(bytes(code)),
            (e, _) => Err(format!("{e:?} {}", errors.map(|e| String::from_utf8_lossy(&bytes(e)).into_owned()).unwrap_or_default())),
        }
    }
}

fn main() {
    let out = PathBuf::from(std::env::var_os("OUT_DIR").unwrap());
    println!("cargo:rerun-if-changed=build.rs");
    println!("cargo:rerun-if-changed=src/effects.hlsl");
    println!("cargo:rerun-if-changed=bmw/hlsl");
    let mut jobs = vec![("vs".to_string(), PathBuf::from("src/effects.hlsl"), "vs", "vs_5_0"), ("genie".to_string(), PathBuf::from("src/effects.hlsl"), "ps", "ps_5_0")];
    for file in std::fs::read_dir("bmw/hlsl").unwrap().flatten() {
        jobs.push((file.path().file_stem().unwrap().to_str().unwrap().to_string(), file.path(), "main", "ps_5_0"));
    }
    jobs.sort();
    std::thread::scope(|s| {
        for (name, file, entry, target) in &jobs {
            let to = out.join(format!("{name}.cso"));
            s.spawn(move || {
                let code = compile(&std::fs::read_to_string(file).unwrap(), entry, target).unwrap_or_else(|e| panic!("{name}: {e}"));
                std::fs::write(to, code).unwrap();
            });
        }
    });
    let mut list = String::from("pub fn shader(name: &str) -> Option<&'static [u8]> {\n    Some(match name {\n");
    for (name, ..) in &jobs {
        writeln!(list, "        {name:?} => include_bytes!({:?}),", Path::new(&out).join(format!("{name}.cso"))).unwrap();
    }
    std::fs::write(out.join("shaders.rs"), list + "        _ => return None,\n    })\n}\n").unwrap();

    // the program's icon
    println!("cargo:rustc-link-arg-bins=/MANIFEST:EMBED");
}
