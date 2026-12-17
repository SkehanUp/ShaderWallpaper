<p align="center">
  <img src="assets/icon.svg" width="140" alt="ShaderWallpaper icon">
</p>

<h1 align="center">ShaderWallpaper</h1>

<p align="center">
  Live Metal shader wallpapers for macOS.<br>
  Drop in a <code>.metal</code> file, save, and your desktop updates. No Xcode required.
</p>

## Features

- Runtime-compiled shaders: write a `.metal` file, it hot-reloads on save
- Multi-display: one wallpaper window per screen, optional shader per display
- Menu bar control: switch shaders, hide/show, resolution (100/75/50%), frame rate (60/30/15)
- Cheap: stops drawing when the desktop is covered or hidden
- Cursor-aware shaders via `u.mouse`
- Launch at login
- Compile errors show in the menu and keep the last working shader running

## Install

Requires macOS 13+ and the Swift toolchain (Xcode or Command Line Tools).

```sh
git clone https://github.com/SkehanUp/ShaderWallpaper.git
cd ShaderWallpaper
./make-app.sh   # builds, ad-hoc signs, installs to ~/Applications, and launches
```

Or run it unbundled with `swift run` (no launch-at-login).

## Writing shaders

Shaders live in `~/Library/Application Support/ShaderWallpaper/Shaders/`.
Use **New Shader…** in the menu bar menu, or drop in any `.metal` file. Each file defines one function:

```metal
float4 mainImage(float2 fragCoord, constant Uniforms &u) {
    float2 uv = fragCoord / u.resolution;
    return float4(uv, 0.5 + 0.5 * sin(u.time), 1.0);
}
```

- `fragCoord`: pixel position, origin bottom-left (same as Shadertoy)
- `u.time`: seconds since launch
- `u.resolution`: drawable size in pixels
- `u.mouse.xy`: cursor position in pixels, origin bottom-left

`<metal_stdlib>` is already included with `using namespace metal`. Compiler errors report your file's own line numbers.

Examples are copied into the folder on first launch: `Plasma`, `Waves`, `CursorGlow`.

## How it works

One borderless window per screen at the desktop window level, above the system wallpaper and below desktop icons, each hosting an `MTKView` that draws a full-screen triangle. Shaders are assembled with a small prelude and compiled at runtime with `MTLDevice.makeLibrary(source:)`.

## Limitations

- Same shader on every Space (macOS has no public API to detect the active Space)
- Shaders are Metal Shading Language, not GLSL, so Shadertoy code needs porting

## Credits

Inspired by [xxidbr9/mac-os-shader-wallpaper](https://github.com/xxidbr9/mac-os-shader-wallpaper).

## License

MIT
