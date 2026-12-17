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

## Start page

The first launch opens a three-step start page over five full-screen pictures that pan slowly and change every few seconds. The pictures are in assets/start and their order is in lib/welcome.dart. With "Remove animations" on in Android, pictures only change when you tap Next. Clear the app's storage to see the page again.

## Picture database

Pictures and their details are kept in Postgres (Neon), in a schema called gallerie. The app never connects to the database, because anyone can read a password out of an APK. A workflow publishes the stored pictures to GitHub Pages and the app downloads them from there.

Put DATABASE_URL=... in a file called .env, which Git ignores. Then:

    pip install -r tool/requirements.txt
    python tool/store.py push      (save the pictures in assets to the database)
    python tool/store.py list      (show what is stored)

To publish from GitHub:

1. In Settings > Pages, set the source to GitHub Actions.
2. Create a limited database user, so GitHub never holds the owner password:

        create role gallerie_publisher login password 'A-LONG-RANDOM-PASSWORD';
        grant usage on schema gallerie to gallerie_publisher;
        grant select, insert on gallerie.pictures to gallerie_publisher;

3. Add its connection string as an Actions secret called GALLERY_DATABASE_URL.
4. Run Publish gallery. It also runs every Friday.
5. Add an Actions variable called GALLERY_URL with the value https://YOUR-ACCOUNT.github.io/YOUR-REPO/catalog.json and build the app again.

## Screens and effects

Run flutter test test/capture.dart followed by python tool/showcase.py to recreate previews/My-Walls.html. This is a widget rendering test using example favorites. To test on Android, install the debug APK and check the picker, sharing, scheduled work, app widget and live wallpaper on a device. Rotation snapshots the first 32 items at setup, and Android may defer background runs. The depth mask is a contrast-based simulation for the preview clock, not a change to the Android system clock.

Choose Studio > menu to save, share or launch Android live wallpaper settings. Choose Fit for the crop tool, Adjust for tone controls, and Text to add symbols. Settings includes local generation, appearance and attribution. There are no purchase gates.
