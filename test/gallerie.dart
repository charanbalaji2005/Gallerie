import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mywalls/main.dart' as wall;
import 'package:mywalls/gallery.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('capture phone gallery', (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(392, 852);
    final out = Directory('previews/Gallerie')..createSync();
    SharedPreferences.setMockInitialValues({'welcomed': true});
    final works = decodeGallery(File('assets/catalog.json').readAsStringSync());
    bundled.addAll(works.map((a) => a.id));
    storage = Directory('assets/photos');
    wall.marks.value = {works.first.id, works[2].id, works[6].id};
    await t.runAsync(() async {
      wall.prefs = await SharedPreferences.getInstance();
      wall.program = await ui.FragmentProgram.fromAsset('shaders/studio.frag');
      for (final (family, path) in [
        ('Manrope', 'assets/manrope.ttf'),
        ('Sora', 'assets/sora.ttf'),
        ('MaterialIcons', 'fonts/MaterialIcons-Regular.otf'),
      ]) {
        final font = FontLoader(family)..addFont(rootBundle.load(path));
        await font.load();
      }
    });
    final key = GlobalKey();
    Future<void> settle() async {
      for (int i = 0; i < 5; i++) {
        await t.pump(const Duration(milliseconds: 400));
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 140)),
        );
      }
    }

    Future<void> snap(String name) async {
      await settle();
      final boundary =
          key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      await t.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 2);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        File('${out.path}/$name.png')
            .writeAsBytesSync(bytes!.buffer.asUint8List());
        image.dispose();
      });
      debugPrint(name);
    }

    Future<void> tap(String s) async {
      final f = find.text(s);
      await t.ensureVisible(f.first);
      await t.tap(f.first);
      await settle();
    }

    Future<void> icon(String s) async {
      await t.ensureVisible(find.byTooltip(s).first);
      await t.tap(find.byTooltip(s).first);
      await settle();
    }

    Future<void> back() async {
      await Navigator.of(
        t.element(find.byType(Navigator).first),
        rootNavigator: true,
      ).maybePop();
      await settle();
    }

    await t.pumpWidget(RepaintBoundary(key: key, child: wall.app()));
    await snap('Today');
    await tap('Set as wallpaper');
    await snap('Fit');
    await tap('Adjust');
    await snap('Adjust');
    await tap('Style');
    await snap('Style');
    await tap('Set wallpaper');
    await snap('Apply');
    await back();await back();
    await tap('Explore');
    await snap('Explore');
    await icon('Color filter');
    await snap('Colors');
  },timeout:const Timeout(Duration(minutes:15)));
}