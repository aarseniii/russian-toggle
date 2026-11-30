# RussianToggle

A tiny macOS menu bar app that turns the **Russian – PC** keyboard layout on and off,
so it only shows up in your input sources when you actually need it.

- **Menu bar:** a bullfinch. Outline = Russian off, filled = Russian on.
  Click it for a single "Russian" row with an on/off switch.
- **Hotkey:** ⌃⌥R (Control + Option + R) toggles it from anywhere.
- Turning Russian on switches to it right away; turning it off moves you back to
  another enabled layout first. Your other layouts are never touched.

## Install

Needs macOS 11+ and the Xcode command line tools (`xcode-select --install`).

```bash
./install.sh
```

This builds `RussianToggle.app`, copies it to `~/Applications`, and adds a launch
agent so it starts at login. Run `./install.sh` again after changing the code.

To remove it:

```bash
./uninstall.sh
```

## Files

- `main.swift` – the app: menu bar item, switch, hotkey, enabling/disabling the layout
- `Icon.swift` – menu bar glyph and app icon, drawn in code
- `tools/iconset/` – renders the app icon into an `.icns` at build time
- `build.sh` / `install.sh` / `uninstall.sh`

To use the Mac "Russian" layout instead of "Russian – PC", change `russianID` in
`main.swift` to `com.apple.keylayout.Russian`.
