# MacRuler

**English** · [简体中文](README.zh-CN.md)

MacRuler is a floating ruler for macOS. Measure physical distances on your screen in millimeters or inches, even along a diagonal. Menus and tooltips are in Simplified Chinese.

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
| Hide or show | Click the ruler icon in the menu bar. Right-click it to quit. |

## Build and run

Requires macOS 26 or later and Xcode Command Line Tools with Swift. From the project root, run

```sh
sh build.sh
open MacRuler.app
```

The build script generates the app icon, compiles the Swift source, and signs the app locally.

## Measurement accuracy

MacRuler prioritizes the built-in display. It uses 254 pixels per inch for the 14-inch MacBook Pro models `Mac16,6` and `Mac16,8`. For other displays, it uses the physical dimensions reported by macOS and marks estimates with **≈**.

Turn off display mirroring to enable measurement. For precision work, check the scale against a physical ruler first.
