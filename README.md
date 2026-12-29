# MacRuler

**English** · [简体中文](README.zh-CN.md)

[Open MacRuler Web](https://lenuxo.github.io/MacRuler/) · No installation needed. Calibrate before measuring.

**macOS App 1.2.1** · macOS 26 or later · [Release notes](CHANGELOG.md#en)

MacRuler turns your MacBook screen into a floating ruler. Line up a real object with zero and drag the orange marker to read its length in millimeters or inches. Rotate the ruler to measure at an angle.

![Light mode with the orange cursor at 94.0 mm](docs/metric.png)

[Download the DMG for Apple silicon](https://github.com/lenuxo/MacRuler/releases/download/v1.2.1/MacRuler-1.2.1-arm64.dmg), open it and drag MacRuler into Applications. The app is ad hoc signed and has not been notarized by Apple. macOS may block it on first launch.

## Using the ruler

Drag the numbers or a blank area to align zero with the start of your measurement. Drag along the tick marks until the orange cursor reaches the other end. The readout shows the distance from zero.

Click **mm** beside zero to switch to inches. In the example below, the orange cursor lines up with **3** and the readout shows **3.000 in**.

![Inch markings in dark mode](docs/inches.png)

| Action | Control |
| --- | --- |
| Switch units | Click **mm** or **in**. |
| Resize | Drag the end of the ruler. |
| Rotate | Drag a circular handle. Markings and controls rotate together and snap at 90° intervals. |
| Switch between horizontal and vertical | Double-click a circular handle. |
| Keep on top | Click the pin. |
| Show or hide | Click the menu bar icon. Press Esc to hide the focused ruler. |
| Quit | Press ⌘Q while the ruler has focus or choose Quit MacRuler from the menu. |

## Language and app information

Click **•••** on the ruler or right-click its menu bar icon.

- **Language** defaults to **Follow System**. Choose **English** or **简体中文** to switch immediately. MacRuler remembers the selection across launches.
- **About MacRuler…** shows the version and build number, with links to the [repository](https://github.com/lenuxo/MacRuler) and [author](https://github.com/lenuxo).

## Check and calibrate your display

Click **•••** on the ruler and select the first menu item to open **Display Information**. Compare the size reported by macOS with the visible width and scale MacRuler uses.

If the markings do not line up with a physical ruler, calibrate the display.

1. For a built-in display, select the matching panel profile. For either a built-in or external display, you can choose **Custom width**.
2. For a custom width, measure the entire lit area from left to right, excluding the bezel. Enter the width in millimeters (**100–3000 mm**).
3. Click **Apply** and check the markings again. MacRuler saves the setting for this display. Click **Restore Automatic** to return to automatic detection.

## Build and run

Requires macOS 26 or later and Xcode Command Line Tools with Swift. From the project root, run

```sh
sh build.sh
open MacRuler.app
```

The build script generates the app icon, compiles the Swift source, and signs the app locally.

## Measurement accuracy

The catalog maps 107 model identifiers to 20 display profiles. Apple lists a pixel density for 70 of those identifiers. The other 37 use estimates.

In automatic mode, MacRuler prioritizes the built-in display. It uses Apple’s native resolution and pixel density when available. The **≈** symbol indicates an estimate based on nominal diagonal size and aspect ratio for older panels, or macOS display dimensions for unknown models and external displays. See the [display catalog and Apple sources](docs/displays.md). Catalog entries do not change the macOS 26 minimum requirement.

Turn off display mirroring to enable measurement. For precision work, check the scale against a physical ruler first.

## Web version

[Open MacRuler Web](https://lenuxo.github.io/MacRuler/) in Chrome or Safari on macOS. The site starts in Simplified Chinese for Chinese browser locales and English otherwise. Use the language button to switch. Your browser remembers your choice.

Click **Calibrate** to calibrate with the long edge of a bank card or an object of known length. For **Custom object**, enter its length in millimeters, align the left edge with the start, drag the orange handle to the right edge and click **Apply calibration**. At 100% browser zoom, you can also choose a model or enter the screen width.

Automatic estimates may be inaccurate. The browser saves calibration by screen resolution, pixel ratio and viewport scale. Displays with identical settings can share a calibration. Check it again after changing displays or zoom.

For local development, use Node.js 24 and run `npm ci` followed by `npm run dev` in `web/`. Run `npm run build` to type-check and build, then `npm run preview` to preview.

Pushes to `main` that change files under `web/` automatically publish `web/dist` to GitHub Pages. You can also run **Deploy MacRuler Web** manually from Actions.
