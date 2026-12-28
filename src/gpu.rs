//! Pictures of windows (Windows.Graphics.Capture) and the see-through overlay the effect is drawn on. They stay on the graphics
//! card: nothing is ever read back, saved or sent.

use crate::config::{self, GENIE};
use crate::effects::{self, Pass, Pic, Vertex};
use crate::genie::{Rect, Target};
use std::cell::RefCell;
use std::collections::HashMap;
use windows::Graphics::Capture::*;
use windows::Graphics::DirectX::Direct3D11::IDirect3DDevice;
use windows::Graphics::DirectX::DirectXPixelFormat;
use windows::Graphics::SizeInt32;
use windows::Win32::Foundation::*;
use windows::Win32::Graphics::Direct3D::*;
use windows::Win32::Graphics::Direct3D11::*;
use windows::Win32::Graphics::DirectComposition::*;
use windows::Win32::Graphics::Dxgi::Common::*;
use windows::Win32::Graphics::Dxgi::*;
use windows::Win32::Graphics::Gdi::*;
use windows::Win32::System::LibraryLoader::GetModuleHandleW;
use windows::Win32::System::WinRT::Direct3D11::{CreateDirect3D11DeviceFromDXGIDevice, IDirect3DDxgiInterfaceAccess};
use windows::Win32::System::WinRT::Graphics::Capture::IGraphicsCaptureItemInterop;
use windows::Win32::UI::WindowsAndMessaging::*;
use windows::core::{Interface, Result, s, w};

const FORMAT: DXGI_FORMAT = DXGI_FORMAT_B8G8R8A8_UNORM;
include!(concat!(env!("OUT_DIR"), "/shaders.rs"));

/// The pictures that some shaders draw with, and whether they repeat.
fn extra(nick: &str) -> Option<(&'static [u8], bool)> {
    Some(match nick {
        "broken-glass" => (include_bytes!("../bmw/img/shards.png"), true),
        "matrix" => (include_bytes!("../bmw/img/matrixFont.png"), false),
        "paint-brush" => (include_bytes!("../bmw/img/brush.png"), false),
        "snap" => (include_bytes!("../bmw/img/dust.png"), true),
        "trex" => (include_bytes!("../bmw/img/claws.png"), false),
        _ => return None,
    })
}

/// Width, height and RGBA.
pub fn decode(file: &[u8]) -> (u32, u32, Vec<u8>) {
    let mut d = png::Decoder::new(std::io::Cursor::new(file));
    d.set_transformations(png::Transformations::normalize_to_color8());
    let mut reader = d.read_info().expect("one of our own pictures");
    let mut raw = vec![0; reader.output_buffer_size().expect("a small picture")];
    let info = reader.next_frame(&mut raw).expect("one of our own pictures");
    let rgba = match info.color_type.samples() {
        1 => raw.iter().flat_map(|&v| [v, v, v, 255]).collect(),
        3 => raw.chunks_exact(3).flat_map(|p| [p[0], p[1], p[2], 255]).collect(),
        _ => raw,
    };
    (info.width, info.height, rgba)
}

/// A running capture of one window.
pub struct Capture {
    pool: Direct3D11CaptureFramePool,
    session: GraphicsCaptureSession,
    size: SizeInt32,
    // (the frame owns one of the pool's two pictures: held, so that it is not drawn over)
    last: Option<Direct3D11CaptureFrame>,
}

impl Capture {
    /// No new pictures; the last one stays.
    pub fn stop(&mut self) {
        let _ = self.session.Close();
        let _ = self.pool.Close();
    }

    pub fn ready(&self) -> bool {
        self.last.is_some()
    }

    /// Takes over the newest picture. Called ten times a second: the pool then fills only that often. Whether there was one.
    pub fn poll(&mut self, gpu: &Gpu) -> Result<bool> {
        let mut new = false;
        while let Ok(frame) = self.pool.TryGetNextFrame() {
            let size = frame.ContentSize()?;
            if size != self.size && size.Width > 0 && size.Height > 0 {
                self.size = size;
                self.last = None;
                drop(frame);
                self.pool.Recreate(&gpu.winrt, DirectXPixelFormat::B8G8R8A8UIntNormalized, 2, size)?;
                break;
            }
            self.last = Some(frame);
            new = true;
        }
        Ok(new)
    }

    /// A copy of the newest picture, with smaller versions for when it shrinks.
    pub fn picture(&self, gpu: &Gpu, smaller: bool) -> Result<Option<ID3D11ShaderResourceView>> {
        let Some(frame) = &self.last else { return Ok(None) };
        unsafe {
            let from: ID3D11Texture2D = frame.Surface()?.cast::<IDirect3DDxgiInterfaceAccess>()?.GetInterface()?;
            let desc = D3D11_TEXTURE2D_DESC {
                Width: self.size.Width as u32,
                Height: self.size.Height as u32,
                MipLevels: !smaller as u32,
                ArraySize: 1,
                Format: FORMAT,
                SampleDesc: DXGI_SAMPLE_DESC { Count: 1, Quality: 0 },
                BindFlags: (D3D11_BIND_SHADER_RESOURCE.0 | D3D11_BIND_RENDER_TARGET.0) as u32,
                MiscFlags: if smaller { D3D11_RESOURCE_MISC_GENERATE_MIPS.0 as u32 } else { 0 },
                ..Default::default()
            };
            let (mut tex, mut view) = (None, None);
            gpu.device.CreateTexture2D(&desc, None, Some(&mut tex))?;
            let tex: ID3D11Texture2D = tex.unwrap();
            gpu.ctx.CopySubresourceRegion(&tex, 0, 0, 0, 0, &from, 0, None);
            gpu.device.CreateShaderResourceView(&tex, None, Some(&mut view))?;
            if smaller {
                gpu.ctx.GenerateMips(view.as_ref().unwrap());
            }
            Ok(view)
        }
    }
}

impl Drop for Capture {
    fn drop(&mut self) {
        self.stop();
    }
}

/// This part of the screen as it is now, some 10 ms, or 80 while a program starts. (To start a capture takes 100 ms.)
pub fn grab(r: RECT) -> Result<Vec<u32>> {
    let (width, height) = (r.right - r.left, r.bottom - r.top);
    unsafe {
        let screen = GetDC(None);
        let dc = CreateCompatibleDC(Some(screen));
        let info = BITMAPINFO {
            bmiHeader: BITMAPINFOHEADER { biSize: size_of::<BITMAPINFOHEADER>() as u32, biWidth: width, biHeight: -height, biPlanes: 1, biBitCount: 32, ..Default::default() },
            ..Default::default()
        };
        let mut bits = std::ptr::null_mut();
        let pixels = CreateDIBSection(Some(dc), &info, DIB_RGB_COLORS, &mut bits, None, 0).and_then(|bitmap| {
            let before = SelectObject(dc, bitmap.into());
            let done = BitBlt(dc, 0, 0, width, height, Some(screen), r.left, r.top, SRCCOPY).map(|_| {
                let _ = GdiFlush();
                std::slice::from_raw_parts(bits.cast::<u32>(), (width * height) as usize).to_vec()
            });
            SelectObject(dc, before);
            let _ = DeleteObject(bitmap.into());
            done
        });
        let _ = DeleteDC(dc);
        ReleaseDC(None, screen);
        pixels
    }
}

/// One window on its way out, or back.
#[derive(Clone)]
pub struct Flight {
    pub effect: usize,
    pub picture: ID3D11ShaderResourceView,
    pub from: Rect,
    pub to: Target,
    /// What a shader effect draws; the genie has none.
    pub passes: Vec<Pass>,
    /// The screen without the window and the desktop, for the effects that bend them.
    pub screen: Option<ID3D11ShaderResourceView>,
    pub wall: Option<ID3D11ShaderResourceView>,
}

/// An effect's shader with the picture it brings along.
type Shader = (ID3D11PixelShader, Option<ID3D11ShaderResourceView>, bool);

pub struct Gpu {
    device: ID3D11Device,
    ctx: ID3D11DeviceContext,
    winrt: IDirect3DDevice,
    chain: IDXGISwapChain1,
    vertices: ID3D11Buffer,
    inputs: ID3D11Buffer,
    /// For a picture that shrinks, one with nothing around it, one that goes on at its edge and one that repeats.
    samplers: [Option<ID3D11SamplerState>; 4],
    plain: ID3D11PixelShader,
    /// Made when an effect is first seen.
    shaders: RefCell<HashMap<usize, Shader>>,
    pub overlay: HWND,
    screen: RECT,
    _comp: (IDCompositionDevice, IDCompositionTarget, IDCompositionVisual),
}

fn virtual_screen() -> RECT {
    unsafe {
        let (x, y) = (GetSystemMetrics(SM_XVIRTUALSCREEN), GetSystemMetrics(SM_YVIRTUALSCREEN));
        RECT { left: x, top: y, right: x + GetSystemMetrics(SM_CXVIRTUALSCREEN), bottom: y + GetSystemMetrics(SM_CYVIRTUALSCREEN) }
    }
}

unsafe extern "system" fn overlay_proc(h: HWND, m: u32, wp: WPARAM, lp: LPARAM) -> LRESULT {
    if m == WM_NCHITTEST { LRESULT(HTTRANSPARENT as isize) } else { unsafe { DefWindowProcW(h, m, wp, lp) } }
}

impl Gpu {
    pub fn new() -> Result<Gpu> {
        unsafe {
            let (mut device, mut ctx) = (None, None);
            D3D11CreateDevice(None, D3D_DRIVER_TYPE_HARDWARE, HMODULE::default(), D3D11_CREATE_DEVICE_BGRA_SUPPORT, None, D3D11_SDK_VERSION, Some(&mut device), None, Some(&mut ctx))?;
            let (device, ctx): (ID3D11Device, ID3D11DeviceContext) = (device.unwrap(), ctx.unwrap());
            let dxgi: IDXGIDevice = device.cast()?;
            let winrt = CreateDirect3D11DeviceFromDXGIDevice(&dxgi)?.cast()?;

            let class = WNDCLASSW { lpfnWndProc: Some(overlay_proc), hInstance: GetModuleHandleW(None)?.into(), lpszClassName: w!("rfgenie.Overlay"), ..Default::default() };
            RegisterClassW(&class);
            let screen = virtual_screen();
            let (width, height) = (screen.right - screen.left, screen.bottom - screen.top);
            let ex = WS_EX_NOREDIRECTIONBITMAP | WS_EX_TOPMOST | WS_EX_TRANSPARENT | WS_EX_LAYERED | WS_EX_TOOLWINDOW | WS_EX_NOACTIVATE;
            let overlay = CreateWindowExW(ex, class.lpszClassName, w!("rfgenie"), WS_POPUP, screen.left, screen.top, width, height, None, None, Some(class.hInstance), None)?;

            let desc = DXGI_SWAP_CHAIN_DESC1 {
                Width: width as u32,
                Height: height as u32,
                Format: FORMAT,
                SampleDesc: DXGI_SAMPLE_DESC { Count: 1, Quality: 0 },
                BufferUsage: DXGI_USAGE_RENDER_TARGET_OUTPUT,
                BufferCount: 2,
                Scaling: DXGI_SCALING_STRETCH,
                SwapEffect: DXGI_SWAP_EFFECT_FLIP_SEQUENTIAL,
                AlphaMode: DXGI_ALPHA_MODE_PREMULTIPLIED,
                ..Default::default()
            };
            let chain = dxgi.GetAdapter()?.GetParent::<IDXGIFactory2>()?.CreateSwapChainForComposition(&device, &desc, None)?;
            let comp: IDCompositionDevice = DCompositionCreateDevice(&dxgi)?;
            let target = comp.CreateTargetForHwnd(overlay, true)?;
            let visual = comp.CreateVisual()?;
            visual.SetContent(&chain)?;
            target.SetRoot(&visual)?;
            comp.Commit()?;

            let vs = shader("vs").expect("built in");
            let (mut vshader, mut plain, mut layout, mut vertices, mut blend, mut inputs) = (None, None, None, None, None, None);
            device.CreateVertexShader(vs, None, Some(&mut vshader))?;
            device.CreatePixelShader(shader("genie").expect("built in"), None, Some(&mut plain))?;
            let field = |name, format, at| D3D11_INPUT_ELEMENT_DESC { SemanticName: name, Format: format, AlignedByteOffset: at, InputSlotClass: D3D11_INPUT_PER_VERTEX_DATA, ..Default::default() };
            let fields = [field(s!("POSITION"), DXGI_FORMAT_R32G32_FLOAT, 0), field(s!("TEXCOORD"), DXGI_FORMAT_R32G32_FLOAT, 8), field(s!("ALPHA"), DXGI_FORMAT_R32_FLOAT, 16), field(s!("SHADE"), DXGI_FORMAT_R32_FLOAT, 20)];
            device.CreateInputLayout(&fields, vs, Some(&mut layout))?;
            let size = (size_of::<Vertex>() * effects::MOST) as u32;
            device.CreateBuffer(&D3D11_BUFFER_DESC { ByteWidth: size, BindFlags: D3D11_BIND_VERTEX_BUFFER.0 as u32, ..Default::default() }, None, Some(&mut vertices))?;
            device.CreateBuffer(&D3D11_BUFFER_DESC { ByteWidth: (effects::SLOTS * 16) as u32, BindFlags: D3D11_BIND_CONSTANT_BUFFER.0 as u32, ..Default::default() }, None, Some(&mut inputs))?;
            let sampler = |filter, at| -> Result<Option<ID3D11SamplerState>> {
                let mut made = None;
                device.CreateSamplerState(&D3D11_SAMPLER_DESC { Filter: filter, AddressU: at, AddressV: at, AddressW: at, MaxAnisotropy: 8, MaxLOD: f32::MAX, ..Default::default() }, Some(&mut made))?;
                Ok(made)
            };
            let linear = D3D11_FILTER_MIN_MAG_MIP_LINEAR;
            let samplers = [sampler(D3D11_FILTER_ANISOTROPIC, D3D11_TEXTURE_ADDRESS_CLAMP)?, sampler(linear, D3D11_TEXTURE_ADDRESS_BORDER)?, sampler(linear, D3D11_TEXTURE_ADDRESS_CLAMP)?, sampler(linear, D3D11_TEXTURE_ADDRESS_WRAP)?];
            let mut mix = D3D11_BLEND_DESC::default();
            mix.RenderTarget[0] = D3D11_RENDER_TARGET_BLEND_DESC {
                BlendEnable: true.into(),
                SrcBlend: D3D11_BLEND_ONE,
                DestBlend: D3D11_BLEND_INV_SRC_ALPHA,
                BlendOp: D3D11_BLEND_OP_ADD,
                SrcBlendAlpha: D3D11_BLEND_ONE,
                DestBlendAlpha: D3D11_BLEND_INV_SRC_ALPHA,
                BlendOpAlpha: D3D11_BLEND_OP_ADD,
                RenderTargetWriteMask: D3D11_COLOR_WRITE_ENABLE_ALL.0 as u8,
            };
            device.CreateBlendState(&mix, Some(&mut blend))?;

            // this much is the same for the life of the device
            ctx.VSSetShader(vshader.as_ref(), None);
            ctx.PSSetConstantBuffers(0, Some(&[inputs.clone()]));
            ctx.OMSetBlendState(blend.as_ref(), None, u32::MAX);
            ctx.IASetInputLayout(layout.as_ref());
            ctx.IASetPrimitiveTopology(D3D11_PRIMITIVE_TOPOLOGY_TRIANGLELIST);
            let (stride, offset) = (size_of::<Vertex>() as u32, 0);
            ctx.IASetVertexBuffers(0, 1, Some(&vertices), Some(&stride), Some(&offset));
            ctx.RSSetViewports(Some(&[D3D11_VIEWPORT { Width: width as f32, Height: height as f32, MaxDepth: 1.0, ..Default::default() }]));
            Ok(Gpu { device, ctx, winrt, chain, vertices: vertices.unwrap(), inputs: inputs.unwrap(), samplers, plain: plain.unwrap(), shaders: Default::default(), overlay, screen, _comp: (comp, target, visual) })
        }
    }

    /// The card is there and the screens are as they were.
    pub fn healthy(&self) -> bool {
        unsafe { self.device.GetDeviceRemovedReason() }.is_ok() && virtual_screen() == self.screen
    }

    pub fn capture(&self, hwnd: HWND) -> Result<Capture> {
        self.start(unsafe { windows::core::factory::<GraphicsCaptureItem, IGraphicsCaptureItemInterop>()?.CreateForWindow(hwnd)? })
    }

    /// A whole screen, without the overlay (see [`Gpu::unseen`]).
    pub fn capture_screen(&self, monitor: HMONITOR) -> Result<Capture> {
        self.start(unsafe { windows::core::factory::<GraphicsCaptureItem, IGraphicsCaptureItemInterop>()?.CreateForMonitor(monitor)? })
    }

    /// The part `r` of a picture of the screen `of`, screen px.
    pub fn still(&self, pixels: &[u32], of: RECT, r: RECT) -> Result<ID3D11ShaderResourceView> {
        let wide = (of.right - of.left) as usize;
        let start = (r.top - of.top) as usize * wide + (r.left - of.left) as usize;
        if r.left < of.left || r.top < of.top || r.right > of.right || r.bottom > of.bottom || r.right <= r.left || r.bottom <= r.top || pixels.len() < wide * (of.bottom - of.top) as usize {
            return Err(E_INVALIDARG.into());
        }
        let desc = D3D11_TEXTURE2D_DESC {
            Width: (r.right - r.left) as u32,
            Height: (r.bottom - r.top) as u32,
            MipLevels: 1,
            ArraySize: 1,
            // (what GDI leaves there is no transparency)
            Format: DXGI_FORMAT_B8G8R8X8_UNORM,
            SampleDesc: DXGI_SAMPLE_DESC { Count: 1, Quality: 0 },
            BindFlags: D3D11_BIND_SHADER_RESOURCE.0 as u32,
            ..Default::default()
        };
        let data = D3D11_SUBRESOURCE_DATA { pSysMem: pixels[start..].as_ptr().cast(), SysMemPitch: wide as u32 * 4, ..Default::default() };
        let (mut tex, mut view) = (None, None);
        unsafe {
            self.device.CreateTexture2D(&desc, Some(&data), Some(&mut tex))?;
            self.device.CreateShaderResourceView(tex.as_ref().unwrap(), None, Some(&mut view))?;
        }
        Ok(view.unwrap())
    }

    /// Whether captures of the screen, anyone's, leave the overlay out.
    pub fn unseen(&self, on: bool) {
        let _ = unsafe { SetWindowDisplayAffinity(self.overlay, if on { WDA_EXCLUDEFROMCAPTURE } else { WDA_NONE }) };
    }

    fn start(&self, item: GraphicsCaptureItem) -> Result<Capture> {
        let size = item.Size()?;
        let pool = Direct3D11CaptureFramePool::CreateFreeThreaded(&self.winrt, DirectXPixelFormat::B8G8R8A8UIntNormalized, 2, size)?;
        let session = pool.CreateCaptureSession(&item)?;
        // (without these there would be a yellow border around every window)
        session.SetIsBorderRequired(false)?;
        session.SetIsCursorCaptureEnabled(false)?;
        session.StartCapture()?;
        Ok(Capture { pool, session, size, last: None })
    }

    pub fn ready(&self, effect: usize) -> bool {
        effect == GENIE || self.shaders.borrow().contains_key(&effect)
    }

    /// Makes what the effect needs, so that its first picture is not late.
    pub fn prepare(&self, effect: usize) -> Result<()> {
        let nick = config::nick(effect);
        if self.ready(effect) {
            return Ok(());
        }
        let mut made = None;
        unsafe { self.device.CreatePixelShader(shader(nick).ok_or(E_INVALIDARG)?, None, Some(&mut made))? };
        let (mut view, mut repeats) = (None, false);
        if let Some((file, again)) = extra(nick) {
            let (width, height, rgba) = decode(file);
            let desc = D3D11_TEXTURE2D_DESC {
                Width: width,
                Height: height,
                MipLevels: 1,
                ArraySize: 1,
                Format: DXGI_FORMAT_R8G8B8A8_UNORM,
                SampleDesc: DXGI_SAMPLE_DESC { Count: 1, Quality: 0 },
                BindFlags: D3D11_BIND_SHADER_RESOURCE.0 as u32,
                ..Default::default()
            };
            let data = D3D11_SUBRESOURCE_DATA { pSysMem: rgba.as_ptr().cast(), SysMemPitch: width * 4, ..Default::default() };
            let mut tex = None;
            unsafe {
                self.device.CreateTexture2D(&desc, Some(&data), Some(&mut tex))?;
                self.device.CreateShaderResourceView(tex.as_ref().unwrap(), None, Some(&mut view))?;
            }
            repeats = again;
        }
        self.shaders.borrow_mut().insert(effect, (made.unwrap(), view, repeats));
        Ok(())
    }

    fn triangles(&self, mut mesh: Vec<Vertex>) {
        let (w, h) = ((self.screen.right - self.screen.left) as f32, (self.screen.bottom - self.screen.top) as f32);
        let corners = mesh.len() as u32;
        for p in &mut mesh {
            p.x = (p.x - self.screen.left as f32) / w * 2.0 - 1.0;
            p.y = 1.0 - (p.y - self.screen.top as f32) / h * 2.0;
        }
        // (the whole buffer is copied)
        mesh.resize(effects::MOST, Vertex::default());
        unsafe {
            self.ctx.UpdateSubresource(&self.vertices, 0, None, mesh.as_ptr().cast(), 0, 0);
            self.ctx.Draw(corners, 0);
        }
    }

    fn picture_as_it_is(&self, picture: &ID3D11ShaderResourceView, mesh: Vec<Vertex>) {
        unsafe {
            self.ctx.PSSetShader(&self.plain, None);
            self.ctx.PSSetShaderResources(1, Some(&[Some(picture.clone())]));
            self.ctx.PSSetSamplers(1, Some(&self.samplers[..1]));
        }
        self.triangles(mesh);
    }

    fn flight(&self, f: &Flight, t: f32, back: bool) -> Result<()> {
        if f.effect == GENIE {
            self.picture_as_it_is(&f.picture, effects::genie(if back { 1.0 - t } else { t }, f.from, f.to));
            return Ok(());
        }
        // (its pictures of what is behind are not there yet)
        if f.passes.is_empty() {
            if !back {
                self.picture_as_it_is(&f.picture, effects::sheet(f.from, effects::WHOLE, 1.0));
            }
            return Ok(());
        }
        self.prepare(f.effect)?;
        let shaders = self.shaders.borrow();
        let (shader, extra, repeats) = &shaders[&f.effect];
        for p in &f.passes {
            let Some(picture) = (match p.pic {
                Pic::Window => Some(&f.picture),
                Pic::Screen => f.screen.as_ref(),
                Pic::Wall => f.wall.as_ref(),
            }) else {
                continue;
            };
            let mesh = effects::sheet(p.area, p.part, p.shade);
            if p.shader.is_none() {
                self.picture_as_it_is(picture, mesh);
                continue;
            }
            let mut inputs = p.inputs;
            inputs[0][2] = t;
            unsafe {
                self.ctx.UpdateSubresource(&self.inputs, 0, None, inputs.as_ptr().cast(), 0, 0);
                self.ctx.PSSetShader(shader, None);
                self.ctx.PSSetShaderResources(1, Some(&[Some(picture.clone()), extra.clone()]));
                self.ctx.PSSetSamplers(1, Some(&[self.samplers[1].clone(), self.samplers[if *repeats { 3 } else { 2 }].clone()]));
            }
            self.triangles(mesh);
        }
        Ok(())
    }

    /// Draws the flights, each at its time (0 to 1) and on its way out or back, and waits for the screen.
    pub fn draw<'a>(&self, flights: impl Iterator<Item = (&'a Flight, f32, bool)>) -> Result<()> {
        unsafe {
            self.paint(&self.chain.GetBuffer(0)?, flights)?;
            self.chain.Present(1, DXGI_PRESENT(0)).ok()
        }
    }

    fn paint<'a>(&self, on: &ID3D11Texture2D, flights: impl Iterator<Item = (&'a Flight, f32, bool)>) -> Result<()> {
        unsafe {
            let mut target = None;
            self.device.CreateRenderTargetView(on, None, Some(&mut target))?;
            self.ctx.OMSetRenderTargets(Some(&[target.clone()]), None);
            self.ctx.ClearRenderTargetView(target.as_ref().unwrap(), &[0.0; 4]);
            for (f, t, back) in flights {
                self.flight(f, t, back)?;
            }
            Ok(())
        }
    }

    pub fn show(&self, on: bool) {
        unsafe {
            if on {
                let _ = SetWindowPos(self.overlay, Some(HWND_TOPMOST), 0, 0, 0, 0, SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE | SWP_SHOWWINDOW);
            } else {
                let _ = ShowWindow(self.overlay, SW_HIDE);
            }
        }
    }
}

impl Drop for Gpu {
    fn drop(&mut self) {
        let _ = unsafe { DestroyWindow(self.overlay) };
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::config::Profile;
    use crate::effects::Scene;

    const W: usize = 1920;
    const H: usize = 1080;

    fn texture(gpu: &Gpu, usage: D3D11_USAGE, bind: u32, cpu: u32, w: usize, h: usize, data: Option<&[u8]>) -> ID3D11Texture2D {
        let desc = D3D11_TEXTURE2D_DESC {
            Width: w as u32,
            Height: h as u32,
            MipLevels: 1,
            ArraySize: 1,
            Format: FORMAT,
            SampleDesc: DXGI_SAMPLE_DESC { Count: 1, Quality: 0 },
            Usage: usage,
            BindFlags: bind,
            CPUAccessFlags: cpu,
            ..Default::default()
        };
        let data = data.map(|d| D3D11_SUBRESOURCE_DATA { pSysMem: d.as_ptr().cast(), SysMemPitch: w as u32 * 4, ..Default::default() });
        let mut t = None;
        unsafe { gpu.device.CreateTexture2D(&desc, data.as_ref().map(|d| d as _), Some(&mut t)) }.unwrap();
        t.unwrap()
    }

    fn painted(gpu: &Gpu, w: usize, h: usize, color: impl Fn(usize, usize) -> [u8; 3]) -> ID3D11ShaderResourceView {
        let bgra: Vec<u8> = (0..w * h).flat_map(|i| color(i % w, i / w)).collect::<Vec<_>>().chunks(3).flat_map(|c| [c[2], c[1], c[0], 255]).collect();
        let mut v = None;
        unsafe { gpu.device.CreateShaderResourceView(&texture(gpu, D3D11_USAGE_DEFAULT, D3D11_BIND_SHADER_RESOURCE.0 as u32, 0, w, h, Some(&bgra)), None, Some(&mut v)) }.unwrap();
        v.unwrap()
    }

    /// Draws every effect at some moments into pictures to look at, without anything on the screen, and says how long a frame takes
    /// the graphics card: `RFGENIE_PHOTOS=<folder> cargo test photographs -- --ignored --nocapture`
    #[test]
    #[ignore = "to look at"]
    fn photographs() {
        use windows::Win32::UI::HiDpi::*;
        let _ = unsafe { SetProcessDpiAwarenessContext(DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2) };
        let gpu = Gpu::new().unwrap();
        let from = Rect { l: 360.0, t: 190.0, r: 1560.0, b: 890.0 };
        let window = painted(&gpu, 1200, 700, |x, y| match (x, y) {
            (_, 0..40) => [60, 90, 160],
            (0..260, _) => [225, 228, 235],
            _ if y % 40 < 12 && x % 300 > 40 => [90, 90, 95],
            _ => [250, 250, 250],
        });
        let screen = painted(&gpu, W, H, |x, y| if (x / 120 + y / 120) % 2 == 0 { [40, 110, 90] } else { [50, 130, 110] });
        let wall = painted(&gpu, W, H, |x, _| [150, (x / 10) as u8, 60]);
        let target = texture(&gpu, D3D11_USAGE_DEFAULT, D3D11_BIND_RENDER_TARGET.0 as u32, 0, W, H, None);
        let staging = texture(&gpu, D3D11_USAGE_STAGING, 0, D3D11_CPU_ACCESS_READ.0 as u32, W, H, None);
        let read = || unsafe {
            gpu.ctx.CopyResource(&staging, &target);
            let mut m = D3D11_MAPPED_SUBRESOURCE::default();
            gpu.ctx.Map(&staging, 0, D3D11_MAP_READ, 0, Some(&mut m)).unwrap();
            let all = std::slice::from_raw_parts(m.pData.cast::<u8>(), m.RowPitch as usize * H);
            let (small, step) = ((W / 8, H / 8), 8);
            let mut out = Vec::with_capacity(small.0 * small.1 * 3);
            for i in 0..small.0 * small.1 {
                let (x, y) = (i % small.0 * step, i / small.0 * step);
                let at = |dx, dy, c| all[(y + dy) * m.RowPitch as usize + (x + dx) * 4 + c] as u32;
                let sum = |c| [(1, 1), (5, 1), (1, 5), (5, 5)].iter().map(|&(a, b)| at(a, b, c)).sum::<u32>() / 4;
                // over the screen's green, as it will be seen
                let under = if (x / 120 + y / 120) % 2 == 0 { [40, 110, 90] } else { [50, 130, 110] };
                for c in 0..3 {
                    out.push((sum(2 - c) + under[c] * (255 - sum(3)) / 255).min(255) as u8);
                }
            }
            gpu.ctx.Unmap(&staging, 0);
            out
        };
        let folder = std::env::var("RFGENIE_PHOTOS").expect("RFGENIE_PHOTOS");
        let moments = [(0.02, false), (0.2, false), (0.4, false), (0.6, false), (0.8, false), (0.15, true), (0.5, true), (0.98, true)];
        let profile = Profile::default();
        let all: Vec<usize> = (0..config::effects().len()).collect();
        for (part, some) in all.chunks(9).enumerate() {
            let (cw, ch) = (W / 8, H / 8);
            let (sw, sh) = (cw * moments.len(), ch * some.len());
            let mut sheet = vec![0u8; sw * sh * 3];
            for (line, &effect) in some.iter().enumerate() {
                for (col, &(t, opening)) in moments.iter().enumerate() {
                    let scene = Scene { window: from, monitor: Rect { l: 0.0, t: 0.0, r: W as f32, b: H as f32 }, maximized: false, scale: 1.25, opening, seconds: profile.ms(effect) as f32 / 1000.0, pointer: (900.0, 500.0) };
                    let passes = if effect == GENIE { Vec::new() } else { effects::passes(effect, &profile, &scene) };
                    let f = Flight { effect, picture: window.clone(), from, to: Target { x: 900.0, y: 1042.0, w: 41.0 }, passes, screen: Some(screen.clone()), wall: Some(wall.clone()) };
                    gpu.paint(&target, std::iter::once((&f, t, opening))).unwrap();
                    let small = read();
                    if col == 2 {
                        // (reading back waits for the card)
                        let start = std::time::Instant::now();
                        for _ in 0..10 {
                            gpu.paint(&target, std::iter::once((&f, t, opening))).unwrap();
                        }
                        unsafe {
                            gpu.ctx.CopyResource(&staging, &target);
                            let mut m = D3D11_MAPPED_SUBRESOURCE::default();
                            gpu.ctx.Map(&staging, 0, D3D11_MAP_READ, 0, Some(&mut m)).unwrap();
                            gpu.ctx.Unmap(&staging, 0);
                        }
                        println!("{part} {line} {:<16} {:5.1} ms a frame", config::nick(effect), start.elapsed().as_secs_f32() * 100.0);
                    }
                    for y in 0..ch {
                        let to = ((line * ch + y) * sw + col * cw) * 3;
                        sheet[to..to + cw * 3].copy_from_slice(&small[y * cw * 3..(y + 1) * cw * 3]);
                    }
                }
            }
            let mut e = png::Encoder::new(std::fs::File::create(format!("{folder}/effects{part}.png")).unwrap(), sw as u32, sh as u32);
            e.set_color(png::ColorType::Rgb);
            e.write_header().unwrap().write_image_data(&sheet).unwrap();
        }
    }
}
