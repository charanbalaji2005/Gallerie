<div align="center">

# Gallerie

**Art, space photography and your own photos, framed for Android.**

[Download Gallerie 1.2.0](https://github.com/charanbalaji2005/Gallerie/releases/download/v1.2.0/Gallerie-1.2.0.apk) · [Release notes](https://github.com/charanbalaji2005/Gallerie/releases/tag/v1.2.0) · [Live collection](https://gallerie-art-api.onrender.com/catalog.json) · [Privacy](PRIVACY.md) · [Build from source](#build-from-source)

<img src="docs/media/tour.gif" width="860" alt="Seven screens showing discovery, search, palette selection, cropping, adjustments, effects and wallpaper placement">

Android 8+ · Flutter · Free features · No ads or analytics

</div>

## Find a wallpaper

<p align="center">
<img src="docs/media/home.png" width="300" alt="Gallerie home with a horizontal category strip and floating navigation">
<img src="docs/media/explore.png" width="300" alt="Explore grid with shuffled pictures">
</p>

Open Gallerie for a new featured picture. A fresh launch shuffles the collection and avoids repeating the last cover when another picture is available. Switching apps keeps your place. Tap a category to open its masonry grid, or choose **All** to see the entire collection.

| Discover | Make it yours |
| --- | --- |
| Search titles, artists, dates, credits, tags and descriptions. Filter by color, favorites, offline availability or additions this week. | Import a photo through Android’s picker. Pinch, drag and rotate, then fill the screen or fit with a blurred or fading background. |
| Browse Old Masters, Landscapes, Wild West, Space, Night, Astronomy Art and On canvas. New categories appear with their first published picture. | Compare with the original, undo or redo changes, reset individual sliders and reuse saved presets. |
| Swipe through pictures, zoom in and open the information card for credits, links, dimensions and other available details. | Preview the home and lock screens. Apply to either or both, with Android’s wallpaper chooser as a fallback. |

## Inside the studio

<img src="docs/media/effects.gif" width="900" alt="Side-by-side previews of 27 studio looks, including the unedited image">

| Tool | Options |
| --- | --- |
| Adjust | Brightness, contrast, saturation, exposure, warmth, tint, highlights, shadows, sharpness, dim and blur |
| Color | Natural, True Black, Duotone with six palettes, Mono, Sepia, Vintage, Cinematic, Fade, Pastel Fade, Color Splash, Color Tint and Gradient Tint |
| Focus and glass | Focus Circle, Bottom Blur, Radial Blur, Tilt Shift, Frosted Glass and Ribbed Glass |
| Texture and light | Grain, Paper, Halftone, Vignette, Light Leak, Color Glow, Noise Gradient, Pixelate and Chromatic Shift |
| Finishing touches | Text and symbols, effect strength, saved looks and sharing with attribution |

**Try it** · Open a landscape, choose **Fit**, rotate or reposition it, then use **Style → Bottom Blur** to soften the area behind your dock. Hold to compare and tap **Set wallpaper** when the preview looks right.

<details>
<summary><b>Browse the screen captures</b></summary>

### Gallerie 1.2.0

| Viewer | Fit | Adjust | Style |
| --- | --- | --- | --- |
| ![Artwork viewer](docs/media/screens/1-viewer.png) | ![Fit](docs/media/screens/2-editor-Fit.png) | ![Adjust](docs/media/screens/2-editor-Adjust.png) | ![Style](docs/media/screens/2-editor-Style.png) |

| Text | Dark details | Light details | Settings |
| --- | --- | --- | --- |
| ![Text editor](docs/media/screens/2-editor-Text.png) | ![Dark artwork details](docs/media/screens/3-card-Dark.png) | ![Light artwork details](docs/media/screens/3-card-Light.png) | ![Settings](docs/media/screens/7-settings.png) |

[Browse all launch, transition and layout captures](docs/media/screens/)

### Earlier layouts

| Today | Explore | Colors |
| --- | --- | --- |
| ![Featured art](previews/Gallerie/Today.png) | ![Explore](previews/Gallerie/Explore.png) | ![Color picker](previews/Gallerie/Colors.png) |

| Fit | Adjust | Style | Apply |
| --- | --- | --- | --- |
| ![Fit](previews/Gallerie/Fit.png) | ![Adjust](previews/Gallerie/Adjust.png) | ![Style](previews/Gallerie/Style.png) | ![Apply](previews/Gallerie/Apply.png) |

[Download the seven-screen set](previews/Gallerie/Gallerie-screens.zip) · [More screen captures and effects](previews/)

These Flutter captures include sample favorites. The tour includes earlier layouts. Available pictures and controls can vary by build.

</details>

## Beyond a single wallpaper

- **Automatic changes** use a snapshot of up to 32 original images. Android may defer scheduled work. Reconfigure rotation to refresh the selection.
- **Personalization** includes local wallpaper generation, live wallpaper settings, a home-screen widget, dark, light and AMOLED themes, and reduced motion.
- **Offline use** starts with a bundled collection. Favorites, presets and cached files stay on the device. Adjust the cache limit in Settings.
- **Preview limits** apply to the contrast-based depth clock. It simulates layering inside the editor and leaves the system clock unchanged. Use Share for edited pictures. Direct gallery export is unavailable.

## Publishing a collection

[Download Gallerie Admin 1.0.0](https://github.com/charanbalaji2005/Gallerie/releases/download/v1.2.0/Gallerie-Admin-1.0.0.apk) · For authorized gallery managers only. A separate restricted login is required. Wallpaper users only need Gallerie.

Gallerie Admin → Neon Postgres → [Render API](https://gallerie-art-api.onrender.com/health) → Android

1. In the private admin app, sign in with the limited gallery administrator account. Choose a phone image or import an eligible museum record.
2. Add optional details such as a category, title, description, tags, artist, year, source link and credit. For personal uploads, confirm distribution permission. **Creator supplied** makes no public-domain claim.
3. Review duplicates, save edits, manage visibility and schedule a date. The public feed includes published pictures from their release date in India. Drafts and hidden pictures stay out.
4. Pull down in Explore to refresh. A free server may need time to wake up. If a refresh fails, the app retains its last usable catalog. Previously downloaded copies can remain on devices.

The public API accepts reads only. Its [deployment branch](https://github.com/charanbalaji2005/Gallerie/tree/gallerie-api/server) uses Node, npm ci and npm start in the server directory. Set DATABASE_URL on the server to a restricted gallerie_web account with row-level visibility. Never include database credentials in an APK or repository.

## Build from source

Use Flutter 3.50.1 or a compatible stable SDK, Dart 3.14, JDK 17 and Android SDK 36. The application ID is `dev.charanbalaji.gallerie`.

```sh
flutter pub get
flutter analyze
flutter test
flutter build apk --release --dart-define=GALLERY_URL=https://gallerie-art-api.onrender.com/catalog.json
```

Omit the gallery flag for a bundled-only build. The APK is written to `build/app/outputs/flutter-apk/app-release.apk`. Release signing expects `gallerie.p12` and `password.txt` under `~/.android/gallerie-signing/`. Back up your own signing files privately. Verify wallpaper placement, the Android picker, rotation, accessibility and large screens on hardware.

<details>
<summary><b>Maintain the catalog and preview media</b></summary>

- Use Python 3.11+ and install `tool/requirements.txt`. Run `python tool/harvest.py` to rebuild the museum and NASA starter assets. Review each record’s rights and credit before publishing.
- For database maintenance, keep DATABASE_URL in an ignored local .env file. Run `python tool/store.py list` to inspect the catalog. The push command writes bundled pictures to the database.
- GitHub Pages is an optional alternative. The Publish gallery workflow replaces that Pages deployment and uses the GALLERY_DATABASE_URL secret. Use a limited publisher login. Set GALLERY_URL to the resulting HTTPS catalog when building.
- The onboarding artwork lives in `assets/start`. Android’s reduced-motion setting disables automatic movement. Use `flutter test test/capture.dart` and `python tool/showcase.py` for the HTML showcase. Install Pillow and run `python tool/readme_media.py` to rebuild the GIFs from the checked-in captures.

</details>

## Store description

Explore paintings and space photography, or turn a photo of your own into a wallpaper. Find a color that fits your phone, soften the space behind your icons and preview the result on both screens. Save a favorite look or let a collection rotate throughout the day. Start offline with the included gallery.

Artwork credits and usage terms appear on individual picture cards. Manrope and Sora include their OFL notices.
