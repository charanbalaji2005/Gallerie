# Gallerie

## Store description

Explore a daily selection of art and space photography. Swipe through collections, save favorites and style your own photos with gradients, grain and focus effects. Preview a look on your home or lock screen, then apply it or rotate a collection on a schedule. A starter gallery is available offline.

## Build

Use Flutter 3.50.1 or compatible stable with Dart 3.14, JDK 17 and Android SDK 36. The minimum phone version is Android 8. The Android app ID is dev.charanbalaji.gallerie.

    flutter pub get
    flutter analyze
    flutter test
    flutter build apk --debug

Install build/app/outputs/flutter-apk/app-debug.apk for testing. Run flutter build apk --release for the signed APK. Keep the gallerie.p12 and password.txt files under ~/.android/gallerie-signing private and backed up for future updates. Test on a physical device, including wallpaper placement, system chooser fallback, rotation, accessibility and foldable screens. WorkManager timing is approximate. Rotation uses up to 32 original images from the selection.

## Gallery

Run python tool/harvest.py with Python 3.11+ to rebuild assets from museum open-data services and selected NASA Apollo records. Inspect each image and its credit and rights fields before shipping. Some providers may reject requests. Source records and artwork remain subject to their respective terms. The app includes OFL notices for Sora and Manrope.

Enable GitHub Pages with GitHub Actions on a dedicated repository and run Publish gallery. It replaces the Pages deployment. Build with --dart-define=GALLERY_URL=https://YOUR-ACCOUNT.github.io/YOUR-REPO/catalog.json to merge fresh records into the starter set. Without this option the gallery uses bundled data. No analytics or accounts.

## Screens and effects

Run flutter test test/capture.dart followed by python tool/showcase.py to recreate previews/My-Walls.html. This is a widget rendering test using example favorites. To test on Android, install the debug APK and check the picker, sharing, scheduled work, app widget and live wallpaper on a device. Rotation snapshots the first 32 items at setup, and Android may defer background runs. The depth mask is a contrast-based simulation for the preview clock, not a change to the Android system clock.

Choose Studio > menu to save, share or launch Android live wallpaper settings. Choose Fit for the crop tool, Adjust for tone controls, and Text to add symbols. Settings includes local generation, appearance and attribution. There are no purchase gates.
