# Keycap

A lightweight macOS menu bar utility for 1-to-1 key remapping built on `hidutil`.

- No DriverKit extensions, no Accessibility or Input Monitoring permissions required.
- Ships with `Right Option (⌥) → Left Arrow (←)` enabled by default; add, toggle, or remove mappings from the menu bar panel.
- Automatically reapplies mappings when external HID devices connect or after system wake.
- Optional Launch at Login via `SMAppService`.

## Requirements

- macOS 27.0 or later
- Swift 6.2 / Xcode

## Build & Install

```sh
./build.sh --install
open ~/Applications/Keycap.app
```

## License

MIT
