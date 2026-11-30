<p align="center">
  <img src="Resources/AppIcon-1024.png" width="160" alt="Logologo icon">
</p>

<h1 align="center">Logologo</h1>

<p align="center">Stamp your logo or watermark onto a whole batch of photos on your Mac. Your originals are never touched.</p>

---

## What it does

1. **Pick images**: choose files and/or folders, or drag them in. JPEG, PNG, HEIC, TIFF, BMP, GIF and WebP are supported.
2. **Pick a logo**: any PNG. Transparency is kept.
3. **Position it**: start from a preset (Diagonal, Center, Top Left, Top Right, Bottom Left, Bottom Right), then adjust the size and opacity and drag the logo to fine-tune it. You can preview the result on every image.
4. **Save**: Logologo writes **copies** to a new `logologo` folder next to your images, or to a folder you choose.

**Your originals are never modified.** Copies are written to a temporary file first and then moved into place. Existing files are never replaced, and the app refuses to write to an original's path.

Placement is relative to each image, so one setting looks right on landscape, portrait and square photos alike. iPhone photo orientation is handled automatically.

## Install

1. Download **`Logologo-<version>.dmg`** from the [latest release](https://github.com/engjellavdiu/logologo/releases/latest).
2. Open it and drag **Logologo** onto **Applications**.

**First launch:** Logologo is free and not notarized by Apple, so macOS may say it "can't be opened" or that Apple "could not verify" it. To allow it once:

- Open **System Settings → Privacy & Security**, scroll down, click **Open Anyway** next to the Logologo message, and confirm.
- Or run this in Terminal: `xattr -dr com.apple.quarantine /Applications/Logologo.app`

**Requirements:** macOS 14 Sonoma or later, on an Apple Silicon (M-series) Mac.

## Build from source

You only need the Xcode Command Line Tools (`xcode-select --install`). Full Xcode is not required.

```sh
./build.sh                 # builds Logologo.app and installs it to /Applications
./build.sh --no-install    # builds ./Logologo.app only
Scripts/make-dmg.sh        # builds the installer: dist/Logologo-<version>.dmg
swift Scripts/make-icon.swift   # regenerates the app icon
```

## Tests

```sh
swift run LogologoSelfTest        # automated checks (geometry, export safety, orientation, …)

swift Scripts/make-testkit.swift  # sample photos + logo in TestKit/
Scripts/testkit-check.sh before   # record checksums of the originals
# …use the app on TestKit/Photos…
Scripts/testkit-check.sh after    # prove originals are unchanged, list the copies
```

## Project layout

| Path | What |
|---|---|
| `Sources/LogologoCore` | Placement geometry, image loading, rendering and export (no UI) |
| `Sources/Logologo` | The SwiftUI app |
| `Sources/LogologoSelfTest` | Test runner |
| `Scripts/` | Icon, installer and test-kit scripts |
| `PLAN.md` | Design notes and spec |

## Credits

Made by **Engjell Avdiu** · [engjellavdiu01@gmail.com](mailto:engjellavdiu01@gmail.com) · [github.com/engjellavdiu/logologo](https://github.com/engjellavdiu/logologo)

## License

[MIT](LICENSE) © 2026 Engjell Avdiu
