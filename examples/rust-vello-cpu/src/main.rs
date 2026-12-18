// Minimal headless CPU-rendered animation -> raw RGBA -> ffmpeg MP4 pipe.
// Build: cargo run --release
use std::io::Write;
use std::process::{Command, Stdio};

use vello_cpu::color::palette::css::{BLUE, WHITE, YELLOW, RED};
use vello_cpu::kurbo::{Affine, Circle, Rect, Shape, Stroke};
use vello_cpu::{Pixmap, RenderContext, RenderMode, RenderSettings, RasterizerSettings, Resources};

const W: u16 = 1920;
const H: u16 = 1080;
const FPS: u32 = 30;
const FRAMES: u32 = 30;

fn main() {
    let mut ffmpeg = Command::new("ffmpeg")
        .args([
            "-y", "-loglevel", "error",
            "-f", "rawvideo", "-pix_fmt", "rgba", "-s", "1920x1080", "-r", "30", "-i", "-",
            "-c:v", "libx264", "-pix_fmt", "yuv420p", "-movflags", "+faststart",
            "out.mp4",
        ])
        .stdin(Stdio::piped())
        .spawn()
        .expect("ffmpeg not found");
    let mut stdin = ffmpeg.stdin.take().unwrap();

    let settings = RenderSettings { level: vello_cpu::Level::new(), num_threads: 0 };
    let rast = RasterizerSettings { render_mode: RenderMode::OptimizeSpeed, ..Default::default() };
    let mut ctx = RenderContext::new_with(W, H, settings);
    let mut resources = Resources::new();
    let mut pixmap = Pixmap::new(W, H);

    for frame in 0..FRAMES {
        let t = frame as f64 / FPS as f64;
        ctx.reset();
        // opaque background
        ctx.set_paint(WHITE);
        ctx.fill_rect(&Rect::new(0.0, 0.0, W as f64, H as f64));
        // moving circle with pulse
        let cx = W as f64 / 2.0 + (t * 2.0).sin() * 180.0;
        let cy = H as f64 / 2.0 + (t * 3.0).cos() * 90.0;
        let r = 40.0 + (t * 4.0).sin() * 10.0;
        ctx.set_paint(BLUE.with_alpha(0.8));
        ctx.fill_path(&Circle::new((cx, cy), r).to_path(0.1));
        // rotating rounded rect
        ctx.set_paint(YELLOW);
        ctx.set_transform(Affine::translate((W as f64 / 2.0, H as f64 - 60.0)) * Affine::rotate(t * 1.5));
        let rect = Rect::new(-50.0, -25.0, 50.0, 25.0).to_rounded_rect(8.0).to_path(0.1);
        ctx.fill_path(&rect);
        ctx.reset_transform();
        // stroked ring
        ctx.set_paint(RED);
        ctx.set_stroke(Stroke::new(4.0));
        let c = Circle::new((W as f64 / 2.0, H as f64 / 2.0), 120.0 + (t * 2.5).sin() * 15.0);
        ctx.stroke_path(&c.to_path(0.1));
        ctx.flush();
        ctx.render_with(&mut pixmap, &mut resources, rast);
        stdin.write_all(pixmap.data_as_u8_slice()).unwrap();
    }
    drop(stdin);
    let status = ffmpeg.wait().unwrap();
    assert!(status.success(), "ffmpeg failed");
    println!("wrote out.mp4 ({FRAMES} frames, {W}x{H}@{FPS})");
}
