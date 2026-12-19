# MacRuler

**English** · [简体中文](README.zh-CN.md)

**1.1.0** · macOS 26 or later · [Release notes](CHANGELOG.md#en)

MacRuler turns your MacBook screen into a floating ruler. Line up a real object with zero and drag the orange marker to read its length in millimeters or inches. Rotate the ruler to measure at an angle.

![Light mode with the orange cursor at 94.0 mm](docs/metric.png)

## Using the ruler

Drag the numbers or a blank area to align zero with the start of your measurement. Drag along the tick marks until the orange cursor reaches the other end. The readout shows the distance from zero.

Click **mm** beside zero to switch to inches. In the example below, the orange cursor lines up with **3** and the readout shows **3.000 in**.

![Inch markings in dark mode](docs/inches.png)

| Action | Control |
| --- | --- |
| Switch units | Click **mm** or **in**. |
| Resize | Drag the end of the ruler. |
| Rotate | Drag a circular handle. The ruler snaps at 90° intervals. |
| Switch between horizontal and vertical | Double-click a circular handle. |
| Keep on top | Click the pin. |
| Show or hide | Click the menu bar icon. Press Esc to hide the focused ruler. |
| Quit | Press ⌘Q while the ruler has focus or choose Quit MacRuler from the menu. |

## Language and app information

Click **•••** on the ruler or right-click its menu bar icon.

- **Language** defaults to **Follow System**. Choose **English** or **简体中文** to switch immediately. MacRuler remembers the selection across launches.
- **About MacRuler…** shows the version and build number, with links to the [repository](https://github.com/lenuxo/MacRuler) and [author](https://github.com/lenuxo).

## Build and run

Requires macOS 26 or later and Xcode Command Line Tools with Swift. From the project root, run

```sh
sh build.sh
open MacRuler.app
```

The build script generates the app icon, compiles the Swift source, and signs the app locally.

## Measurement accuracy

The catalog maps 107 model identifiers to 20 display profiles. Apple lists a pixel density for 70 of those identifiers. The other 37 use estimates.

MacRuler prioritizes the built-in display. It uses Apple’s native resolution and pixel density when available. The **≈** symbol indicates an estimate based on nominal diagonal size and aspect ratio for older panels, or macOS display dimensions for unknown models and external displays. See the [display catalog and Apple sources](docs/displays.md). Catalog entries do not change the macOS 26 minimum requirement.

Turn off display mirroring to enable measurement. For precision work, check the scale against a physical ruler first.
