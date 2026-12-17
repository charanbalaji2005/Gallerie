import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mywalls/gallery.dart';
import 'package:mywalls/main.dart' as wall;
import 'package:shared_preferences/shared_preferences.dart';

/// Set to a folder to also save pictures of the start page:
/// flutter test test/welcome_test.dart --dart-define=SHOTS=previews/start
const shots = String.fromEnvironment('SHOTS');

void main() {
  final screen = GlobalKey();

  Future<void> begin(
    WidgetTester t, {
    Map<String, Object> saved = const {},
  }) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(392, 852);
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues(saved);
    await t.runAsync(() async {
      wall.prefs = await SharedPreferences.getInstance();
      for (final (family, path) in [
        ('Manrope', 'assets/manrope.ttf'),
        ('Sora', 'assets/sora.ttf'),
      ]) {
        await (FontLoader(family)..addFont(rootBundle.load(path))).load();
      }
    });
    await t.pumpWidget(RepaintBoundary(key: screen, child: wall.app()));
  }

  // Lets real image decoding finish, then moves the test clock.
  Future<void> run(WidgetTester t, int ms) async {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 250)),
    );
    for (int i = 0; i < ms; i += 50) {
      await t.pump(const Duration(milliseconds: 50));
    }
  }

  // Waits for the next picture to start opening, then goes [ms] into it.
  Future<void> change(WidgetTester t, int ms) async {
    for (int i = 0; i < 200; i++) {
      if (find.byType(wall.Drift).evaluate().length == 2) break;
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await t.pump(const Duration(milliseconds: 50));
    }
    expect(find.byType(wall.Drift), findsNWidgets(2));
    await run(t, ms);
  }

  Future<void> shoot(WidgetTester t, String name) async {
    if (shots.isEmpty) return;
    await t.runAsync(() async {
      final box =
          screen.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await box.toImage(pixelRatio: 2);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      Directory(shots).createSync(recursive: true);
      File('$shots/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
      image.dispose();
    });
  }

  test('every start picture ships with the app and is in the gallery', () {
    expect(wall.slides.map((s) => s.key), startKeys);
    expect(wall.slides.first.key, 'rSK-A-175');
    final works = decodeGallery(File('assets/catalog.json').readAsStringSync());
    for (final key in startKeys) {
      expect(File('assets/start/$key.jpg').existsSync(), true, reason: key);
      expect(works.any((a) => a.id == key), true, reason: key);
    }
  });

  testWidgets('pictures change on their own', (t) async {
    await begin(t);
    await run(t, 600);
    expect(find.textContaining('The Floating Feather'), findsOneWidget);
    await shoot(t, '1-feather');
    await change(t, 600);
    await shoot(t, '2-sweep');
    await run(t, 1500);
    expect(find.textContaining('The Floating Feather'), findsNothing);
    expect(find.textContaining('Under the Wave'), findsOneWidget);
    expect(find.byType(wall.Drift), findsOneWidget);
    await shoot(t, '3-wave');
    await change(t, 500);
    await shoot(t, '4-circle');
    await run(t, 1500);
    await shoot(t, '5-twilight');
  });

  testWidgets('a picture keeps moving while it is replaced', (t) async {
    await begin(t);
    await run(t, 4000);
    final first = t.state(find.byType(wall.Drift));
    await t.tap(find.text('Next'));
    await run(t, 300);
    expect(find.byType(wall.Drift), findsNWidgets(2));
    expect(t.stateList(find.byType(wall.Drift)).contains(first), true);
  });

  testWidgets('steps lead to the gallery, once', (t) async {
    await begin(t);
    await run(t, 300);
    await t.tap(find.text('Next'));
    await run(t, 1800);
    await t.fling(find.byType(wall.Welcome), const Offset(-300, 0), 900);
    await run(t, 1800);
    expect(find.bySemanticsLabel('Step 3 of 3'), findsOneWidget);
    await shoot(t, '6-last');
    // Back returns to the step before instead of leaving the app.
    await t.binding.handlePopRoute();
    await run(t, 1800);
    expect(find.text('Make it your own'), findsOneWidget);
    await t.tap(find.text('Next'));
    await run(t, 1800);
    await t.tap(find.text('Get started'));
    await run(t, 1200);
    expect(find.byType(wall.Library), findsOneWidget);
    expect(find.byType(wall.Welcome), findsNothing);
    expect(wall.prefs.getBool('welcomed'), true);
  });

  testWidgets('returning users go straight to the gallery', (t) async {
    await begin(t, saved: {'welcomed': true});
    expect(find.byType(wall.Welcome), findsNothing);
    expect(find.byType(wall.Library), findsOneWidget);
  });

  testWidgets('remove animations is respected', (t) async {
    t.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await begin(t);
    await run(t, 9000);
    expect(find.textContaining('The Floating Feather'), findsOneWidget);
    await t.tap(find.text('Next'));
    await run(t, 200);
    expect(find.textContaining('Under the Wave'), findsOneWidget);
    expect(find.byType(wall.Drift), findsOneWidget);
  });

  testWidgets('large text and small or wide screens fit', (t) async {
    await begin(t);
    t.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    for (final size in const [
      Size(320, 568),
      Size(852, 392),
      Size(1280, 800),
    ]) {
      t.view.physicalSize = size;
      await run(t, 400);
      expect(t.takeException(), isNull);
      expect(find.text('Next').hitTestable(), findsOneWidget);
      await shoot(t, '7-${size.width.toInt()}');
    }
  });
}
