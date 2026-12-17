part of 'main.dart';

bool acceptColor(Art a, String name) {
  final rgb = Color(
    0xff000000 | (int.tryParse(a.fields['rgb'] ?? '', radix: 16) ?? 0),
  );
  final h = HSLColor.fromColor(rgb);
  final diff = (h.hue - HSLColor.fromColor(accent).hue).abs();
  return switch (name) {
    'Warm' => rgb.r > rgb.b && rgb.r > rgb.g,
    'Cool' => rgb.b >= rgb.r,
    'Green' => rgb.g > rgb.r && rgb.g > rgb.b,
    'Light' => h.lightness >= .45,
    'Dark' => h.lightness < .23,
    'Material match' => math.min(diff, 360 - diff) < 60 || h.saturation < .08,
    _ => true,
  };
}

class Preferences extends StatefulWidget {
  final List<Art> items;
  const Preferences(this.items, {super.key});
  @override
  State<Preferences> createState() => _PrefsState();
}

class _PrefsState extends State<Preferences> {
  Widget choice(
    String key,
    String name,
    List<int> values,
    List<String> names,
    int initial,
  ) => ListTile(
    title: Text(name),
    trailing: DropdownButton<int>(
      value: prefs.getInt(key) ?? initial,
      items: [
        for (final (i, n) in names.indexed)
          DropdownMenuItem(value: values[i], child: Text(n)),
      ],
      onChanged: (value) async {
        if (value == null) return;
        await prefs.setInt(key, value);
        if (key == 'cache') {
          capacity = value;
          await trimCache('');
        }
        if (mounted) setState(() {});
      },
    ),
  );
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('Settings', style: heading(24))),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Appearance', style: heading(17)),
        const SizedBox(height: 10),
        Wrap(
          spacing: 9,
          children: [
            for (final t in ['Light', 'Dark', 'AMOLED'])
              ChoiceChip(
                label: chipText(t, themeName.value == t),
                selected: themeName.value == t,
                onSelected: (_) {
                  prefs.setString('theme', t);
                  themeName.value = t;
                  setState(() {});
                },
              ),
          ],
        ),
        const Divider(height: 36),
        choice(
          'target',
          'Default screen',
          [1, 2, 3],
          ['Home', 'Lock', 'Both'],
          1,
        ),
        choice(
          'quality',
          'Export quality',
          [1440, 2400, 3840],
          ['Data saver', 'Standard', '4K long edge'],
          2400,
        ),
        choice(
          'cache',
          'Cache limit',
          [64, 128, 256, 512],
          ['64 MB', '128 MB', '256 MB', '512 MB'],
          128,
        ),
        ListTile(
          leading: const Icon(Icons.schedule),
          title: const Text('Automatic changes'),
          onTap: () => cycle(context, widget.items),
        ),
        ListTile(
          leading: const Icon(Icons.auto_awesome),
          title: const Text('Generate wallpaper'),
          onTap: () => push(context, const Creator()),
        ),
        ListTile(
          leading: const Icon(Icons.collections_bookmark_outlined),
          title: const Text('Artwork credits'),
          onTap: () => push(
            context,
            Scaffold(
              appBar: AppBar(title: const Text('Artwork credits')),
              body: ListView(
                children: [
                  for (final a in widget.items)
                    ListTile(
                      title: Text(a.title),
                      subtitle: Text(
                        [
                          a['artist'],
                          a['museum'],
                          a['rights'],
                          a['credit'],
                        ].join(' · '),
                      ),
                      onTap: () => launchUrl(Uri.parse(a['page'])),
                    ),
                ],
              ),
            ),
          ),
        ),
        ListTile(
          leading: const Icon(Icons.description_outlined),
          title: const Text('Software licenses'),
          onTap: () =>
              showLicensePage(context: context, applicationName: 'Gallerie'),
        ),
        ListTile(
          leading: const Icon(Icons.shield_outlined),
          title: const Text('Privacy'),
          subtitle: const Text('No ads or tracking'),
          onTap: () => showDialog(
            context: context,
            builder: (c) => const AlertDialog(
              title: Text('Privacy'),
              content: Text(
                'Edits and personal photos stay on your device. Gallery requests and source links disclose your IP address to their hosts. Share sends a copy to the app you choose. Clear app storage to remove local preferences and cached photos. Exported images remain in Pictures.',
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class Creator extends StatefulWidget {
  const Creator({super.key});
  @override
  State<Creator> createState() => _CreatorState();
}

class _CreatorState extends State<Creator> {
  int mode = 1, seed = 18;
  @override
  Widget build(BuildContext c) {
    final design = Sky(mode, seed);
    return Scaffold(
      appBar: AppBar(title: const Text('Generate')),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: AspectRatio(
                  aspectRatio: screen(c).aspectRatio,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: CustomPaint(painter: design),
                  ),
                ),
              ),
            ),
            Wrap(
              children: [
                for (final (i, t) in [
                  'Gradient',
                  'Starfield',
                  'Geometry',
                ].indexed)
                  ChoiceChip(
                    label: chipText(t, mode == i),
                    selected: mode == i,
                    onSelected: (_) => setState(() => mode = i),
                  ),
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                action(Icons.shuffle, 'Shuffle', () => setState(() => seed++)),
                FilledButton(
                  onPressed: () async {
                    final r = ui.PictureRecorder();
                    final size = screen(c) * (2400 / screen(c).longestSide);
                    design.paint(Canvas(r), size);
                    final pic = r.endRecording();
                    final image = await pic.toImage(
                      size.width.round(),
                      size.height.round(),
                    );
                    final bytes = await image.toByteData(
                      format: ui.ImageByteFormat.png,
                    );
                    image.dispose();
                    pic.dispose();
                    final f = File(
                      '${(await getTemporaryDirectory()).path}/generated.png',
                    );
                    await f.writeAsBytes(bytes!.buffer.asUint8List());
                    if (c.mounted) push(c, Studio(file: f));
                  },
                  child: const Text('Edit creation'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class Sky extends CustomPainter {
  final int mode, seed;
  Sky(this.mode, this.seed);
  @override
  void paint(Canvas canvas, Size size) {
    final r = math.Random(seed);
    final box = Offset.zero & size;
    final palette = pairs[seed % pairs.length];
    final light = Color(0xff000000 | palette.$2);
    canvas.drawRect(
      box,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [midnight, Color(0xff000000 | palette.$1), light],
        ).createShader(box),
    );
    if (mode == 1) {
      for (int i = 0; i < 750; i++) {
        canvas.drawCircle(
          Offset(r.nextDouble() * size.width, r.nextDouble() * size.height),
          size.width * .003 * r.nextDouble(),
          Paint()..color = Colors.white.withValues(alpha: r.nextDouble()),
        );
      }
      canvas.drawCircle(
        Offset(size.width * .61, size.height * .31),
        size.width * .18,
        Paint()
          ..shader =
              const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Colors.white, blue, midnight],
              ).createShader(
                Rect.fromLTWH(
                  size.width * .43,
                  size.height * .31 - size.width * .18,
                  size.width * .36,
                  size.width * .36,
                ),
              ),
      );
    }
    if (mode == 2) {
      for (int i = 0; i < 30; i++) {
        canvas.drawCircle(
          Offset(r.nextDouble() * size.width, r.nextDouble() * size.height),
          size.width * r.nextDouble() * .36,
          Paint()
            ..color = light.withValues(alpha: .22)
            ..style = PaintingStyle.stroke
            ..strokeWidth = size.width * .02,
        );
      }
    }
  }

  @override
  bool shouldRepaint(Sky old) => old.seed != seed || old.mode != mode;
}
