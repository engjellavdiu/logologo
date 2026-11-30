# Logologo: plan

## Execution order (as the user asked)
1. **First:** write this complete plan to `PLAN.md` as the project's living spec.
2. **Then:** build the app according to PLAN.md, in this order:
   1. Package and build script
   2. Placement geometry and its tests
   3. Image loader, renderer, and exporter
   4. The views
   5. Build, test, and do a manual end-to-end check
3. Tick off the checklist at the bottom of PLAN.md as each part lands.

## Context
Logologo is a new macOS app, and the project folder is empty. It stamps a PNG logo or watermark onto a batch of images in three steps:
1. Pick images: one or more files and/or folders.
2. Pick the logo PNG (transparency is kept).
3. Place the logo. Choose a preset (diagonal across the center, center, top-left, top-right, bottom-left, bottom-right), then resize it and nudge it by dragging.

Then export. **The originals are never modified.** The app always writes copies.

Environment: Swift 6.2 with the Command Line Tools only, and no Xcode. The app is therefore a SwiftPM executable that a script wraps into a `.app` bundle. It uses SwiftUI, targets macOS 14+, and has no third-party dependencies.

## Defaults chosen (easy to change)
- **Output location:** a `logologo` subfolder next to the source images (for example `Photos/logologo/IMG_1.jpg`). If that folder already exists, the app uses `logologo 2`, `logologo 3`, and so on. A "Choose output folder…" button lets the user override this.
- **Format:** the same format as the source (JPEG at quality 0.95, PNG, HEIC, TIFF). Metadata is copied, and EXIF orientation is applied to the pixels.
- **Folders:** only the top level is scanned, with no recursion. Supported types are jpg, jpeg, png, heic, tiff, and bmp. Formats that can't be written (for example WebP) are converted to PNG.
- **Placement is relative:** size and offsets are stored as fractions of the image. One placement therefore looks the same on images of any size or orientation.

## Structure
```
Package.swift                      // targets: LogologoCore (lib), Logologo (app), LogologoSelfTest; macOS 14
Sources/LogologoCore/              // UI-free logic, shared by the app and the self-test
  Placement.swift                  // Preset enum + Placement struct + frame() geometry (shared by preview & renderer)
  ImageLoader.swift                // CGImageSource load w/ orientation applied, thumbnails, folder scanning
  Renderer.swift                   // composite logo onto CGImage via CGContext
  Exporter.swift                   // output folder, unique names, temp-file write + no-replace move
Sources/Logologo/
  LogologoApp.swift                // @main, single WindowGroup
  AppState.swift                   // @Observable: step, imageURLs, logo, placement, export progress
  Views/
    ContentView.swift              // step indicator + Back/Next
    Shared.swift                   // async thumbnail, checkerboard, drop zone
    SourceStepView.swift           // NSOpenPanel (files+dirs, multi) + drag-drop, thumbnail grid, count
    LogoStepView.swift             // NSOpenPanel restricted to .png, checkerboard preview
    PlacementStepView.swift        // preview canvas, preset buttons, size slider, drag, ‹ › to cycle images
    ExportView.swift               // output folder, progress bar, errors list, "Show in Finder"
Sources/LogologoSelfTest/main.swift  // `swift run LogologoSelfTest` (CLT has no XCTest / usable swift-testing)
build.sh                           // swift build -c release → Logologo.app (Info.plist, ad-hoc codesign), installs to /Applications (--no-install to skip)
Scripts/make-dmg.sh                // styled drag-to-install DMG → dist/Logologo-<version>.dmg
Scripts/make-dmg-background.swift  // installer window background (1x + 2x)
install.sh                         // curl | bash installer for the latest release
Scripts/make-testkit.swift         // sample photos + logo for manual testing → TestKit/
Scripts/testkit-check.sh           // before/after checksums proving originals are untouched
Scripts/make-icon.swift            // draws the app icon → Resources/AppIcon.icns (+ AppIcon-1024.png preview)
```

## Key design
**Placement model (`Placement.swift`):** `Placement { preset, scale, offset: CGPoint, opacity }`. `opacity` runs from 0 to 1 and is applied with `CGContext.setAlpha` in the renderer and `.opacity` in the preview. `scale` is the logo width as a fraction of the image width. For the diagonal preset it is the fraction of the diagonal length. `offset` is a fraction of the image width and height. The one function `Placement.frame(imageSize:logoSize:) -> Frame(center, size, angle)` works in top-left pixel coordinates:
- Corners: a margin of 3% of the shorter side, with the logo anchored to that corner.
- Center: the image center.
- Diagonal: centered, rotated by `-atan2(h, w)` (bottom-left to top-right), with the default scale filling about 70% of the diagonal.
- Choosing a preset resets `scale` and `offset` to that preset's defaults.

The preview and the renderer both call `Placement.frame`, so what the user sees is what gets exported.

**Preview (`PlacementStepView`):** the image is drawn aspect-fit. The logo is overlaid at `Placement.frame` multiplied by the display scale, with `.rotationEffect`. A `DragGesture` on the logo updates `offset`, divided by the displayed size. A slider covers 5–100% for the size, and a "Reset" button restores the preset defaults. The ‹ › arrows preview the same placement on other selected images.

**Rendering (`Renderer`):** The image is loaded with `CGImageSourceCreateThumbnailAtIndex` using `kCGImageSourceCreateThumbnailWithTransform` and max size equal to the full dimension. This applies EXIF orientation. The image is drawn into an RGBA `CGContext` in the source color space. The logo is drawn by flipping to top-left coordinates, translating to the center, rotating, and drawing it centered with high interpolation quality.

**Exporting (`Exporter`), with the originals-safety guarantees:**
- The output path is always inside the output folder, and the app checks `outputURL.standardized != sourceURL.standardized`.
- Writes go to a temporary file and are then moved into place. The app never replaces existing files and adds ` (2)` etc. to the name instead.
- The export runs on a background task with per-file progress. Errors for individual files are collected and shown, and the batch continues.
- Metadata is copied from the source with `Orientation` set to 1.

## Build and run
`build.sh`: runs `swift build -c release`, creates `Logologo.app/Contents/{MacOS,Resources}`, copies the binary, and writes `Info.plist` (bundle id `com.engjell.logologo`, `LSMinimumSystemVersion` 14.0, `NSHighResolutionCapable`). It then runs `codesign --force -s - Logologo.app`. The app is not sandboxed, so writing next to the sources works.

## UI flow details
- **Window:** a single window of about 900×640. The top shows a step indicator ("1 Images · 2 Logo · 3 Position"), and the bottom has Back and Next/Export buttons. Next is disabled until the step is valid.
- **Step 1:** a "Choose Images or Folder…" button and a drop zone. It shows a thumbnail grid (lazy, downsampled thumbnails) with the count and a remove (×) button on hover, plus "Clear".
- **Step 2:** a "Choose Logo PNG…" button and a drop zone. It shows the logo on a checkerboard background with its pixel size.
- **Step 3:** six preset buttons with small icons, a Size slider, an Opacity slider (5–100%, default 100%, kept when the preset changes or Reset is pressed), a Reset button, the preview canvas (the logo can be dragged), and ‹ › arrows with "3 / 12".
- **Export:** an output folder row showing the default path and a Change… button. The Export button runs the batch, then the screen shows a progress bar, then a summary ("12 saved, 0 failed"), a "Show in Finder" button, and a "Start Over" button.

## Implementation checklist
- [x] PLAN.md written
- [x] Package.swift and build.sh
- [x] Placement.swift and its tests
- [x] ImageLoader, Renderer, and Exporter (plus tests for unique names and never overwriting)
- [x] AppState and the views for all steps
- [x] `swift build`, `swift run LogologoSelfTest` (57/57 checks), and `./build.sh` all succeed
- [x] Manual end-to-end check with the test kit (below)
- [x] About panel credits (Engjell Avdiu, email, repo link) + Help → Logologo on GitHub
- [x] Installer: `Scripts/make-dmg.sh` → `dist/Logologo-<version>.dmg`. It is a styled window: the background from `Scripts/make-dmg-background.swift` shows an arrow and first-launch help, Finder places the icons, and the DMG is unsigned so downloads open. It is published as a GitHub release.
- [x] One-line installer: `install.sh` (`curl … | bash`) downloads the latest release DMG and installs it to /Applications

## Verification
**Automated:** run `swift run LogologoSelfTest`. It covers preset geometry, opacity, unique naming, that originals are untouched, orientation, transparency, and folder scanning.

**Manual (test kit):**
1. Run `swift Scripts/make-testkit.swift`. This creates `TestKit/Photos` with six images: landscape, portrait and EXIF-rotated JPEGs, a square PNG, a HEIC, and a tiny JPEG. It also adds a nested folder and a .txt file that must both be ignored, plus `TestKit/logo.png`. Each photo has coloured corner markers (TL red, TR green, BL blue, BR yellow) and "▲ TOP".
2. Run `Scripts/testkit-check.sh before` to record checksums of the originals.
3. In the app:
   - Choose `TestKit/Photos`. Expect 6 images, without the nested one or the .txt file.
   - Choose the logo.
   - Try every preset, the size and opacity sliders, dragging, and ‹ ›.
   - Save.
4. Run `Scripts/testkit-check.sh after`. It confirms the originals are unchanged and lists the copies and their sizes. Open the copies to check that the logo matches the preview, that TOP is up on `03 rotated-iphone.jpg`, and that the logo's corners are transparent.
5. Save again. The copies should go to `logologo 2`.
