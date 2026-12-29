# MacRuler contributor guide

MacRuler measures physical distances on screen. The native macOS app and the
browser ruler share a purpose but have separate builds and release paths.
Run commands from the repository root unless indicated otherwise.

## Before editing

- Check `git status --short` and inspect relevant diffs, including untracked files.
  Preserve unrelated work and stage only changes in scope.
- Keep changes local unless the user requests a push, deployment or release.
  Pushing changes under `web/` to `main` publishes them.
- Keep `README.md` (English, default) and `README.zh-CN.md` in sync for
  user-facing changes. Preserve language links and relative image paths.

## Measurement and calibration

- Keep millimeters as the physical reference. One inch equals 25.4 mm.
  Distinguish physical pixels, macOS points and browser CSS pixels.
- Preserve the distinction between detected, estimated and manually calibrated
  measurements. Check the fallback for unknown displays and invalid dimensions.
- For geometry changes, check zero alignment, cursor position, unit switching,
  rotation, resizing and screen edges. Verify against a physical reference
  before claiming measurement accuracy.
- When changing stored settings, check existing values, reset behavior and
  what happens after a display, resolution or browser zoom change.

## Native app

- `main.swift` owns the ruler, interaction and menus. `DisplayCatalog.swift`
  holds panel specifications. `ScreenInfo.swift` handles display calibration.
- Keep native UI text in the English and Simplified Chinese `Localizable.strings`
  files under `MacRuler.app/Contents/Resources/`. Check both languages and
  Follow System through `Language.swift`, including the About window.
- The app bundle contains tracked source resources. Keep `Info.plist` and
  localized strings in Git. Exclude generated executables, icons and signatures.
- `build.sh` lists Swift sources explicitly. Update it when adding app files.
  Keep catalog changes consistent with `docs/displays.md` and the catalog tests.

Build on macOS 26 or later with Swift and the Xcode command line tools.
Run the following checks for native changes. Stop if a command fails.

```sh
mkdir -p build
swiftc DisplayCatalog.swift Tests/DisplayCatalogTests.swift -o build/catalog-tests
./build/catalog-tests
plutil -lint MacRuler.app/Contents/Info.plist MacRuler.app/Contents/Resources/*.lproj/*.strings
sh build.sh
codesign --verify --deep --strict MacRuler.app
```

Use `open MacRuler.app` for interactive checks. Verify that the running app
is the build you just compiled. Report any checks you could not perform.

## Web app and GitHub Pages

- `web/src/main.tsx` handles the ruler and interaction. `display.ts` handles
  display estimates and storage. `Calibration.tsx` provides calibration controls.
- Use Node.js 24 and npm. Keep `web/package-lock.json` aligned with dependencies.
  From `web/`, run `npm ci` for a clean install, then `npm run build` for
  TypeScript checks and the Vite production build.
- Use `npm run dev` for development and `npm run preview` for the built site.
  Check changed interactions in Chrome and Safari on macOS when available.
- Keep asset paths compatible with the `/MacRuler/` project subpath.
  Never commit `web/node_modules/` or `web/dist/`.
- `.github/workflows/pages.yml` publishes only `web/dist` on pushes to
  `main` affecting `web/**`. Manual dispatch remains available.
- After a requested deployment, verify the Actions run for the pushed commit
  and check the [live site](https://lenuxo.github.io/MacRuler/) and its assets.
  Web-only changes do not require an app version bump, DMG or GitHub Release.

## Native release checklist

1. Choose the requested semantic version. Increment `CFBundleVersion` and set
   `CFBundleShortVersionString` in `MacRuler.app/Contents/Info.plist`.
2. Update both README versions, DMG links and bilingual `CHANGELOG.md` entries.
   Preserve earlier entries and keep the current language anchors unique.
3. Run native checks, review the staged diff and commit the release changes.
4. With `uv` installed, run `sh package-dmg.sh HEAD`. The script archives the
   committed app sources and uses packaging assets from the working tree.
   Confirm the script and assets match the release commit before packaging.
5. Verify the DMG under `dist/`. Mount it read-only, check the bundled version,
   architecture, signature, localized resources and Applications link, then eject.
6. Push the release commit and tag that same commit as `vX.Y.Z`. Publish the
   verified DMG with bilingual release notes. State the supported architecture,
   macOS requirement and actual signing and notarization status.
7. Verify the published tag, download link and SHA-256 against the local DMG.
   Report the release URL and any remaining local changes.
