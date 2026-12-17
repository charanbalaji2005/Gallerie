part of 'main.dart';

const looks = [
  'Natural',
  'True Black',
  'Duotone',
  'Grain',
  'Frosted Glass',
  'Color Glow',
  'Light Leak',
  'Halftone',
  'Pastel Fade',
  'Gradient Tint',
  'Vignette',
  'Focus Circle',
  'Bottom Blur',
  'Mono',
  'Sepia',
  'Vintage',
  'Cinematic',
  'Fade',
  'Chromatic Shift',
  'Noise Gradient',
  'Pixelate',
  'Color Splash',
  'Paper',
  'Color Tint',
  'Ribbed Glass',
  'Radial Blur',
  'Tilt Shift',
];
const pairs = [
  (0x211239, 0xff9173),
  (0x083436, 0xe4ff77),
  (0x192041, 0x97d7ff),
  (0x450c2b, 0xffdfa8),
  (0x14281b, 0xffb9f1),
  (0x241707, 0x91ffe6),
];
const base = <double>[0, 0, 1, 0, 0, 1, 1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0];

class PrintArt extends CustomPainter {
  final ui.Image image;
  final List<double> values;
  final String caption;
  PrintArt(this.image, this.values, [this.caption = '']);
  @override
  void paint(Canvas canvas, Size size) {
    final shader = program.fragmentShader();
    final p = pairs[values[11].toInt()];
    final inputs = <double>[
      size.width,
      size.height,
      image.width.toDouble(),
      image.height.toDouble(),
      ...values.take(11),
      ...values.skip(12).take(7),
      for (final rgb in [p.$1, p.$2])
        for (final shift in [16, 8, 0]) ((rgb >> shift) & 255) / 255,
    ];
    for (var i = 0; i < inputs.length; i++) {
      shader.setFloat(i, inputs[i]);
    }
    shader.setImageSampler(0, image);
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
    shader.dispose();
    if (caption.isNotEmpty) {
      final text = TextPainter(
        text: TextSpan(
          text: caption,
          style: TextStyle(
            fontFamily: 'Sora',
            fontSize: size.width * .065,
            color: Colors.white,
            shadows: [Shadow(blurRadius: size.width * .025)],
          ),
        ),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: size.width * .92);
      text.paint(
        canvas,
        Offset(
          (size.width - text.width) / 2,
          (size.height - text.height) * .68,
        ),
      );
      text.dispose();
    }
  }

  @override
  bool shouldRepaint(PrintArt old) =>
      old.caption != caption || old.values != values || old.image != image;
}

Future<ui.Image> decodePhoto(File file) async {
  final codec = await ui.instantiateImageCodec(
    await file.readAsBytes(),
    targetWidth: 2400,
    allowUpscaling: false,
  );
  final image = (await codec.getNextFrame()).image;
  codec.dispose();
  return image;
}

Future<void> applyArt(BuildContext c, Art art) async {
  try {
    final image = await decodePhoto(await photo(art));
    try {
      if (c.mounted) await send(c, image, base);
    } finally {
      image.dispose();
    }
  } catch (e) {
    notice('$e');
  }
}

Size screen(BuildContext c) => MediaQuery.sizeOf(c);
Future<void> send(
  BuildContext c,
  ui.Image image,
  List<double> values, {
  String caption = "",
  String operation = "apply",
  String credit = "",
}) async {
  final size = screen(c);
  final where = operation == "apply" ? await destination(c) : 0;
  if (where == null) return;
  HapticFeedback.mediumImpact();
  try {
    final rec = ui.PictureRecorder();
    final output =
        size * ((prefs.getInt("quality") ?? 2400) / size.longestSide);
    PrintArt(image, values, caption).paint(Canvas(rec), output);
    final pic = rec.endRecording();
    final result = await pic.toImage(
      output.width.round(),
      output.height.round(),
    );
    pic.dispose();
    final bytes = await result.toByteData(format: ui.ImageByteFormat.png);
    result.dispose();
    final file = File('${(await getTemporaryDirectory()).path}/ready.png');
    await file.writeAsBytes(bytes!.buffer.asUint8List());
    if (operation != 'apply') {
      final saved=await bridge.invokeMethod(operation, {
        'path': file.path,
        'credit': credit,
      });
      if (operation == 'save' && saved==true) notice('Saved to Pictures');
      return;
    }
    final done = await bridge.invokeMethod<bool>('apply', {
      'path': file.path,
      'where': where,
    });
    notice(done == true ? 'Wallpaper applied' : 'Finish in Android settings');
  } catch (e) {
    notice('Could not set wallpaper: $e');
  }
}

class Studio extends StatefulWidget {
  final File file;
  final String credit;
  const Studio({super.key, required this.file, this.credit = ""});
  @override
  State<Studio> createState() => _StudioState();
}

class _StudioState extends State<Studio> {
  ui.Image? image;
  List<double> v = base, start = base;
  final past = <List<double>>[], future = <List<double>>[];
  bool compare = false;
  int overlay = 0, tab = 0;
  String caption = '';
  Future<void> smart(ui.Image img) async {
    final r = ui.PictureRecorder();
    Canvas(r).drawImageRect(
      img,
      Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
      const Rect.fromLTWH(0, 0, 48, 48),
      Paint(),
    );
    final pic = r.endRecording();
    final small = await pic.toImage(48, 48);
    final bytes = (await small.toByteData())!;
    small.dispose();
    pic.dispose();
    double best = -1;
    int bx = 0, by = 0;
    for (int y = 6; y < 42; y += 3) {
      for (int x = 6; x < 42; x += 3) {
        double score = 0;
        for (int i = -5; i < 5; i++) {
          for (int j = -5; j < 5; j++) {
            int k = 4 * ((y + i) * 48 + x + j);
            score += (bytes.getUint8(k + 1) - bytes.getUint8(k + 5)).abs();
          }
        }
        if (score > best) {
          best = score;
          bx = x;
          by = y;
        }
      }
    }
    if (!mounted) return;
    final ratio = (img.width / img.height) / screen(context).aspectRatio;
    checkpoint();
    setState(
      () => v = [
        ratio > 1
            ? ((.5 - bx / 48) * ratio).clamp((1 - ratio) / 2, (ratio - 1) / 2)
            : 0.0,
        ratio < 1
            ? ((.5 - by / 48) / ratio).clamp(
                (1 - 1 / ratio) / 2,
                (1 / ratio - 1) / 2,
              )
            : 0.0,
        1,
        0,
        ...v.skip(4),
      ]..[13] = 0,
    );
  }

  Offset anchor = Offset.zero;
  @override
  void initState() {
    super.initState();
    decodePhoto(widget.file)
        .then((i) {
          if (mounted) {
            setState(() => image = i);
          } else {
            i.dispose();
          }
        })
        .catchError((Object e) {
          if (mounted) {
            Navigator.pop(context);
            notice('Invalid image');
          }
        });
  }

  @override
  void dispose() {
    image?.dispose();
    super.dispose();
  }

  void checkpoint() {
    past.add(v);
    future.clear();
  }

  void change(int i, double value) {
    checkpoint();
    setState(() => v = [...v]..[i] = value);
  }

  Future<void> presets() async {
    final saved = prefs.getStringList('looks') ?? [];
    final choice = await showModalBottomSheet<int>(
      context: context,
      builder: (c) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              title: const Text('Save current look'),
              onTap: () => Navigator.pop(c, -1),
            ),
            for (int i = 0; i < saved.length; i++)
              ListTile(
                title: Text('Preset ${i + 1}'),
                onTap: () => Navigator.pop(c, i),
              ),
          ],
        ),
      ),
    );
    if (choice == null) return;
    if (choice < 0) {
      await prefs.setStringList('looks', [...saved, jsonEncode(v.sublist(4))]);
      notice('Look saved');
    } else {
      checkpoint();
      setState(
        () => v = [
          ...v.take(4),
          ...List<double>.from(jsonDecode(saved[choice])),
          ...base.skip(4 + (jsonDecode(saved[choice]) as List).length),
        ],
      );
    }
  }

  @override
  Widget build(BuildContext c) {
    final img = image;
    if (img == null) return const Scaffold(body: Gleam());
    final preview = Center(
      child: AspectRatio(
        aspectRatio: screen(c).aspectRatio,
        child: LayoutBuilder(
          builder: (context, b) => GestureDetector(
            onScaleStart: (d) {
              checkpoint();
              anchor = d.localFocalPoint;
              start = v;
            },
            onScaleUpdate: (d) {
              final delta = d.localFocalPoint - anchor;
              setState(
                () => v = [
                  (start[0] + delta.dx / b.maxWidth).clamp(-.5, .5),
                  (start[1] + delta.dy / b.maxHeight).clamp(-.5, .5),
                  (start[2] * d.scale).clamp(1, 8),
                  start[3] + d.rotation,
                  ...start.skip(4),
                ],
              );
            },
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: CustomPaint(
                painter: PrintArt(
                  img,
                  compare ? [...v.take(4), ...base.skip(4)] : v,
                  compare ? "" : caption,
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (overlay == 1)
                      Align(
                        alignment: const Alignment(0, -.65),
                        child: FittedBox(
                          child: Text(
                            TimeOfDay.now().format(c),
                            style: heading(36),
                          ),
                        ),
                      ),
                    if (overlay == 2)
                      const Align(
                        alignment: Alignment.bottomCenter,
                        child: Padding(
                          padding: EdgeInsets.all(16),
                          child: FittedBox(
                            child: Row(
                              children: [
                                Icon(Icons.phone),
                                SizedBox(width: 24),
                                Icon(Icons.chat),
                                SizedBox(width: 24),
                                Icon(Icons.camera_alt),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    final tools = ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Wrap(
          alignment: WrapAlignment.center,
          children: [
            action(
              Icons.undo,
              'Undo',
              past.isEmpty
                  ? null
                  : () {
                      future.add(v);
                      setState(() => v = past.removeLast());
                    },
            ),
            action(
              Icons.redo,
              'Redo',
              future.isEmpty
                  ? null
                  : () {
                      past.add(v);
                      setState(() => v = future.removeLast());
                    },
            ),
            action(
              [Icons.smartphone, Icons.lock, Icons.home][overlay],
              'Cycle lock and home previews',
              () => setState(() => overlay = (overlay + 1) % 3),
            ),
            action(Icons.refresh, "Reset", () {
              checkpoint();
              setState(() {
                v = base;
                caption = "";
              });
            }),
            action(Icons.bookmarks_outlined, 'Presets', presets),
            Semantics(
              label: 'Hold to compare',
              child: Listener(
                onPointerDown: (_) => setState(() => compare = true),
                onPointerCancel: (_) => setState(() => compare = false),
                onPointerUp: (_) => setState(() => compare = false),
                child: const Padding(
                  padding: EdgeInsets.all(13),
                  child: Icon(Icons.compare),
                ),
              ),
            ),
          ],
        ),
        SizedBox(
          height: 50,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (final (i, t) in ['Filters', 'Adjust', 'Fit', 'Text'].indexed)
                TextButton(
                  onPressed: () => setState(() => tab = i),
                  child: Text(
                    t,
                    style: TextStyle(
                      color: tab == i ? blue : Theme.of(c).hintColor,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (tab == 2)
          Wrap(
            children: [
              for (final (i, t) in [
                'Fill',
                'Blur fit',
                'Gradient fade',
              ].indexed)
                ChoiceChip(
                  label: Text(t),
                  selected: v[13] == i,
                  onSelected: (_) => change(13, i.toDouble()),
                ),
              TextButton(
                onPressed: () => change(3, v[3] + math.pi / 2),
                child: const Text('Rotate 90°'),
              ),
              TextButton(
                onPressed: () => smart(img),
                child: const Text('Smart crop'),
              ),
            ],
          ),
        if (tab == 3)
          TextFormField(
            initialValue: caption,
            decoration: const InputDecoration(
              labelText: 'Quote, name or emoji',
              prefixIcon: Icon(Icons.title),
            ),
            onChanged: (s) => setState(() => caption = s),
          ),
        if (tab == 0)
          SizedBox(
            height: 54,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (int i = 0; i < looks.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(looks[i]),
                      selected: v[10] == i,
                      onSelected: (_) => change(10, i.toDouble()),
                    ),
                  ),
              ],
            ),
          ),
        if (tab == 0 && [2, 9, 21, 23].contains(v[10]))
          Wrap(
            children: [
              for (int i = 0; i < 6; i++)
                IconButton(
                  tooltip: 'Palette ${i + 1}',
                  onPressed: () => change(11, i.toDouble()),
                  icon: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: v[11] == i ? Colors.white : Colors.transparent,
                      ),
                      gradient: LinearGradient(
                        colors: [
                          Color(0xff000000 | pairs[i].$1),
                          Color(0xff000000 | pairs[i].$2),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        for (final (i, name, low, high) in [
          if (tab == 0 && v[10] != 0) (12, 'Strength', 0.0, 1.0),
          if (tab != 3) (8, 'Blur', 0.0, .065),
          if (tab == 1) ...[
            (4, 'Brightness', -.45, .45),
            (5, 'Contrast', .25, 2.0),
            (6, 'Saturation', 0.0, 2.2),
            (7, 'Warmth', -1.0, 1.0),
            (14, 'Tint', -1.0, 1.0),
            (15, 'Exposure', -2.0, 2.0),
            (16, 'Highlights', -1.0, 1.0),
            (17, 'Shadows', -1.0, 1.0),
            (18, 'Sharpness', 0.0, 1.0),
            (9, 'Dim', 0.0, .88),
          ],
        ])
          Row(
            children: [
              SizedBox(width: 95, child: Text(name)),
              Expanded(
                child: Semantics(
                  label: name,
                  child: Slider(
                    min: low,
                    max: high,
                    value: v[i],
                    onChangeStart: (_) => checkpoint(),
                    onChanged: (value) =>
                        setState(() => v = [...v]..[i] = value),
                  ),
                ),
              ),
            ],
          ),
      ],
    );
    return Scaffold(
      appBar: AppBar(
        title: Text('Studio', style: heading(21)),
        actions: [
          PopupMenuButton<String>(
            tooltip: "Export",
            onSelected: (op) => send(
              c,
              img,
              v,
              caption: caption,
              operation: op,
              credit: widget.credit,
            ),
            itemBuilder: (_) => [
              for (final e in [
                ('save', 'Save image'),
                ('share', 'Share with credit'),
                ('live', 'Live wallpaper'),
              ])
                PopupMenuItem(value: e.$1, child: Text(e.$2)),
            ],
          ),
          FilledButton(
            onPressed: () => send(c, img, v, caption: caption),
            child: const Text('Apply'),
          ),
          const SizedBox(width: 10),
        ],
      ),
      body: SafeArea(
        child: Flex(
          direction: screen(c).width > 640 || screen(c).aspectRatio > 1
              ? Axis.horizontal
              : Axis.vertical,
          children: [
            Expanded(flex: 6, child: preview),
            Expanded(flex: 5, child: tools),
          ],
        ),
      ),
    );
  }
}
