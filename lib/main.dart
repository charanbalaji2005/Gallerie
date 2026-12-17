import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'gallery.dart';
part 'studio.dart';
part 'screens.dart';
part 'extras.dart';
part 'welcome.dart';

const midnight = Color(0xff101115), blue = Color(0xfff4bb4f);
const bridge = MethodChannel('mywalls/device');
late SharedPreferences prefs;
late ui.FragmentProgram program;
final alerts = GlobalKey<ScaffoldMessengerState>();
final marks = ValueNotifier<Set<String>>({});
void notice(String text) => alerts.currentState
  ?..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(text)));
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  prefs = await SharedPreferences.getInstance();
  marks.value = (prefs.getStringList('stars') ?? []).toSet();
  program = await ui.FragmentProgram.fromAsset('shaders/studio.frag');
  for (final name in ['sora', 'manrope']) {
    LicenseRegistry.addLicense(() async* {
      yield LicenseEntryWithLineBreaks([
        name,
      ], await rootBundle.loadString('assets/$name-OFL.txt'));
    });
  }
  await loadStorage(prefs);
  themeName.value = prefs.getString('theme') ?? 'Dark';
  try {
    accent = Color(await bridge.invokeMethod<int>('accent') ?? blue.toARGB32());
  } catch (_) {}
  runApp(app());
}

final themeName = ValueNotifier('Dark');
Color accent = blue;
Widget app() => ValueListenableBuilder(
  valueListenable: themeName,
  builder: (_, theme, child) => MaterialApp(
    title: 'Gallerie',
    debugShowCheckedModeBanner: false,
    scaffoldMessengerKey: alerts,
    theme: ThemeData(
      brightness: theme == 'Light' ? Brightness.light : Brightness.dark,
      scaffoldBackgroundColor: theme == 'Light'
          ? const Color(0xfff3f5fb)
          : theme == 'AMOLED'
          ? Colors.black
          : midnight,
      fontFamily: 'Manrope',
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: blue,
          foregroundColor: midnight,
          minimumSize: const Size(0, 48),
          textStyle: const TextStyle(
            fontFamily: 'Manrope',
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: const StadiumBorder(),
        labelPadding: const EdgeInsets.symmetric(horizontal: 5),
        selectedColor: blue,
        showCheckmark: false,
      ),
      colorScheme: ColorScheme.fromSeed(
        seedColor: blue,
        brightness: theme == 'Light' ? Brightness.light : Brightness.dark,
      ).copyWith(primary: blue),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
        },
      ),
    ),
    home: const Gate(),
  ),
);

Duration speed(BuildContext c) => MediaQuery.disableAnimationsOf(c)
    ? Duration.zero
    : const Duration(milliseconds: 300);
TextStyle heading(double size) => TextStyle(
  fontFamily: 'Sora',
  fontWeight: FontWeight.w600,
  fontSize: size,
  height: 1.16,
  letterSpacing: -.6,
);
Widget glass(
  Widget child, {
  double radius = 26,
  Color tint = blue,
  double inset = 14,
}) => ClipRRect(
  borderRadius: BorderRadius.circular(radius),
  child: BackdropFilter(
    filter: ui.ImageFilter.blur(sigmaX: 23, sigmaY: 23),
    child: Container(
      padding: EdgeInsets.all(inset),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        color: Colors.white.withValues(alpha: .10),
        border: Border.all(color: Colors.white.withValues(alpha: .12)),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            tint.withValues(alpha: .25),
            midnight.withValues(alpha: .63),
          ],
        ),
      ),
      child: child,
    ),
  ),
);
Widget action(IconData icon, String hint, VoidCallback? tap) => IconButton(
  tooltip: hint,
  onPressed: tap,
  icon: Icon(icon),
  constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
);
Future<void> push(BuildContext context, Widget page) =>
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page));
Widget picture(Art a, {int width = 960}) => Image(
  image: ResizeImage(
    bundled.contains(a.id)
        ? AssetImage(a.asset) as ImageProvider
        : localFile(a)?.existsSync() == true
        ? FileImage(localFile(a)!)
        : NetworkImage(a['photo']),
    width: width,
    allowUpscaling: false,
  ),
  fit: BoxFit.cover,
  semanticLabel: a.title,
  frameBuilder: (c, w, i, s) => i == null ? const Gleam() : w,
  errorBuilder: (_, e, s) => const Center(
    child: Icon(
      Icons.broken_image_outlined,
      semanticLabel: 'Image unavailable',
    ),
  ),
);

class Gleam extends StatefulWidget {
  const Gleam({super.key});
  @override
  State<Gleam> createState() => _GleamState();
}

class _GleamState extends State<Gleam> with SingleTickerProviderStateMixin {
  late final clock = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  );
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      clock.stop();
    } else {
      clock.repeat();
    }
  }

  @override
  void dispose() {
    clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) => AnimatedBuilder(
    animation: clock,
    builder: (_, child) => DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment(clock.value * 4 - 3, -.3),
          end: Alignment(clock.value * 4 - 1, .3),
          colors: const [
            Color(0xff161922),
            Color(0xff323748),
            Color(0xff161922),
          ],
        ),
      ),
    ),
  );
}

final tints = <String, Future<Color>>{};
Future<Color> tone(Art a) => tints.putIfAbsent(a.id, () async {
  try {
    final codec = await ui.instantiateImageCodec(
      await (await photo(a)).readAsBytes(),
      targetWidth: 32,
      targetHeight: 32,
    );
    final thumb = (await codec.getNextFrame()).image;
    final bytes = (await thumb.toByteData())!;
    codec.dispose();
    thumb.dispose();
    final counts = <int, int>{};
    for (int i = 0; i < bytes.lengthInBytes; i += 4) {
      final key = bytes.getUint32(i) >> 8 & 0xe0e0e0;
      counts[key] = (counts[key] ?? 0) + 1;
    }
    final top = counts.keys.reduce((x, y) => counts[x]! >= counts[y]! ? x : y);
    final h = HSLColor.fromColor(Color(0xff000000 | top));
    return h
        .withSaturation(math.max(.36, h.saturation))
        .withLightness(.74)
        .toColor();
  } catch (_) {
    return blue;
  }
});
Widget tinted(Art a, Widget Function(Color) make) => FutureBuilder<Color>(
  future: tone(a),
  builder: (_, snap) => make(snap.data ?? blue),
);
Future<int?> destination(BuildContext c) => showModalBottomSheet<int>(
  context: c,
  builder: (context) => SafeArea(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final choice in [
          (1, 'Home screen'),
          (2, 'Lock screen'),
          (3, 'Both screens'),
        ])
          ListTile(
            leading: Icon(
              choice.$1 == (prefs.getInt('target') ?? 1)
                  ? Icons.check_circle
                  : Icons.circle_outlined,
            ),
            title: Text(choice.$2),
            trailing: choice.$1 == (prefs.getInt('target') ?? 1)
                ? const Text('Default')
                : null,
            onTap: () => Navigator.pop(context, choice.$1),
          ),
      ],
    ),
  ),
);
Future<void> cycle(BuildContext c, List<Art> list) async {
  final source = await showModalBottomSheet<String>(
    context: c,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final s in [
            'Daily pick',
            'Favorites',
            'Current selection',
            'Morning, evening and night',
            'Stop rotation',
          ])
            ListTile(title: Text(s), onTap: () => Navigator.pop(ctx, s)),
        ],
      ),
    ),
  );
  if (source == null || !c.mounted) return;
  if (source == 'Favorites') {
    list = list.where((a) => marks.value.contains(a.id)).toList();
    if (list.isEmpty) {
      notice('Save a favorite first');
      return;
    }
  }
  if (source.startsWith('Morning')) {
    final slots = <Art>[];
    for (final time in ['Morning', 'Evening', 'Night']) {
      if (!c.mounted) return;
      final pick = await showModalBottomSheet<Art>(
        context: c,
        builder: (ctx) => SafeArea(
          child: ListView(
            children: [
              ListTile(title: Text(time, style: heading(24))),
              for (final a in list)
                ListTile(
                  leading: SizedBox(
                    width: 48,
                    height: 48,
                    child: picture(a, width: 120),
                  ),
                  title: Text(a.title),
                  onTap: () => Navigator.pop(ctx, a),
                ),
            ],
          ),
        ),
      );
      if (pick == null) return;
      slots.add(pick);
    }
    list = slots;
  }
  if (!c.mounted) return;
  if (source == 'Daily pick') {
    list = [...list]..sort((a, b) => a.id.compareTo(b.id));
  }
  final hours = source == 'Stop rotation'
      ? 0
      : source == 'Daily pick'
      ? 24
      : source.startsWith('Morning')
      ? 1
      : await showModalBottomSheet<int>(
          context: c,
          builder: (ctx) => SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  title: Text('Wallpaper rotation', style: heading(20)),
                  subtitle: Text(
                    'Uses original images from this selection. Current interval: ${prefs.getInt("hours") ?? 0} h',
                  ),
                ),
                for (final h in [8, 24, 48, 0])
                  ListTile(
                    title: Text(h == 0 ? 'Stop rotation' : 'Every $h hours'),
                    onTap: () => Navigator.pop(ctx, h),
                  ),
              ],
            ),
          ),
        );
  if (hours == null || !c.mounted) return;
  final where = hours == 0 ? 1 : await destination(c);
  if (where == null) return;
  try {
    final paths = <String>[];
    if (hours > 0) {
      notice('Preparing images…');
      for (final a in list.take(32)) {
        paths.add((await photo(a)).path);
      }
    }
    await bridge.invokeMethod('cycle', {
      'hours': hours,
      'where': where,
      'files': paths,
      'source': source,
    });
    await prefs.setInt('hours', hours);
    notice(
      hours == 0
          ? 'Rotation stopped'
          : 'Rotating ${paths.length} images every $hours hours',
    );
  } catch (e) {
    notice('Unable to update rotation: $e');
  }
}

Widget chipText(String text, bool active) => Text(
  text,
  style: TextStyle(
    inherit: false,
    fontFamily: 'Manrope',
    fontSize: 13,
    height: 1.25,
    fontWeight: FontWeight.w700,
    color: active || themeName.value == 'Light' ? midnight : Colors.white,
  ),
);
