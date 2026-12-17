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
    final out = Directory('previews')..createSync();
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
    await snap('01-home');
    await tap('Explore');
    await snap('02-browse');
    await icon('Color filter');
    await snap('21-color');
    await back();
    await t.enterText(find.byType(TextField).first, 'moon');
    await snap('22-search');
    await icon('Clear');
    await tap('Saved');
    await snap('03-favorites');
    await t.tap(find.byType(Hero).last);
    await snap('04-viewer');
    await icon('Image credits');
    await snap('05-credits');
    await back();
    await icon('Edit');
    await snap('06-studio');
    await tap('Style');
    await tap('Duotone');
    await snap('07-duotone');
    await tap('Adjust');
    await snap('08-adjust');
    await tap('Fit');
    await tap('Blur fit');
    await snap('09-fit');
    await icon('Cycle lock and home previews');
    await snap('10-lock');
    await icon('Cycle lock and home previews');
    await snap('11-home-preview');
    await tap('Text');
    await t.enterText(find.byType(TextFormField).first, 'Our blue planet');
    await snap('12-text');
    await icon('Export');
    await snap('23-export');
    await back();
    await tap('Set wallpaper');
    await snap('13-apply');
    await back();
    await icon('Presets');
    await snap('14-presets');
    await back();
    await back();
    await back();
    await tap('Today');
    await icon('Automatic wallpaper');
    await snap('15-rotation');
    await tap('Current selection');
    await snap('24-interval');
    await back();
    await icon('Settings');
    await snap('16-settings');
    await tap('Generate wallpaper');
    await snap('17-generate');
    await back();
    await tap('Artwork credits');
    await snap('18-artwork');
    await back();
    await tap('Privacy');
    await snap('19-privacy');
    await back();
    await tap('Software licenses');
    await snap('20-licenses');
    await t.runAsync(() async {
      final image = await wall.decodePhoto(File('assets/photos/m436535.jpg'));
      for (final (i, title) in wall.looks.indexed) {
        final rec = ui.PictureRecorder();
        wall.PrintArt(
          image,
          [...wall.base]..[10] = i.toDouble(),
        ).paint(Canvas(rec), const Size(300, 450));
        final pic = rec.endRecording();
        final painted = await pic.toImage(300, 450);
        final bytes = await painted.toByteData(format: ui.ImageByteFormat.png);
        File('previews/f${i.toString().padLeft(2, "0")}-$title.png')
            .writeAsBytesSync(bytes!.buffer.asUint8List());
        painted.dispose();
        pic.dispose();
      }
      image.dispose();
      for (final group in [
        [1, 2, 4, 7],
        [8, 9, 10, 11],
        [15, 16, 17, 18],
      ]) {
        final rec = ui.PictureRecorder();
        final cv = Canvas(rec);
        cv.drawColor(const Color(0xff171a22), BlendMode.src);
        for (final (i, n) in group.indexed) {
          final file = out.listSync().whereType<File>().firstWhere(
            (f) => f.uri.pathSegments.last.startsWith(
              "${n.toString().padLeft(2, '0')}-",
            ),
          );
          final codec = await ui.instantiateImageCodec(
            file.readAsBytesSync(),
            targetWidth: 392,
          );
          final panel = (await codec.getNextFrame()).image;
          cv.drawImage(panel, Offset(12 + i * 404, 12), Paint());
          codec.dispose();
          panel.dispose();
        }
        final composite = await rec.endRecording().toImage(1628, 876);
        final data = await composite.toByteData(format: ui.ImageByteFormat.png);
        File('previews/overview-${group.first}.png')
            .writeAsBytesSync(data!.buffer.asUint8List());
        composite.dispose();
      }
    });
  }, timeout: const Timeout(Duration(minutes: 25)));
}
