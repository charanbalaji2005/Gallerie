import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:mywalls/main.dart';

void main() {
  testWidgets('All effects render and differ from natural', (tester) async {
    await tester.runAsync(() async {
      program = await ui.FragmentProgram.fromAsset('shaders/studio.frag');
      const size = ui.Size(48, 80);
      final bounds = ui.Offset.zero & size;
      final source = ui.PictureRecorder();
      final canvas = ui.Canvas(source);
      canvas.drawRect(bounds, ui.Paint()..color = const ui.Color(0xffbc6538));
      canvas.drawCircle(
        bounds.center,
        18,
        ui.Paint()..color = const ui.Color(0xff317bc9),
      );
      final image = await source.endRecording().toImage(48, 80);
      List<int>? original;
      for (var i = 0; i < looks.length; i++) {
        final output = ui.PictureRecorder();
        PrintArt(
          image,
          [...base]..[10] = i.toDouble(),
        ).paint(ui.Canvas(output), size);
        final result = await output.endRecording().toImage(48, 80);
        final pixels = (await result.toByteData())!.buffer.asUint8List();
        if (i == 0) {
          original = pixels;
        } else {
          expect(pixels, isNot(equals(original)), reason: looks[i]);
        }
        result.dispose();
      }
      image.dispose();
    });
    expect(tester.takeException(), isNull);
  });
}
