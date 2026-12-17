part of 'main.dart';

/// Shows the start page once, then the gallery.
class Gate extends StatefulWidget {
  const Gate({super.key});
  @override
  State<Gate> createState() => _GateState();
}

class _GateState extends State<Gate> {
  bool ready = prefs.getBool('welcomed') ?? false;

  void enter() {
    HapticFeedback.mediumImpact();
    prefs.setBool('welcomed', true);
    setState(() => ready = true);
  }

  @override
  Widget build(BuildContext c) => AnimatedSwitcher(
    duration: speed(c) * 2,
    switchInCurve: Curves.easeOutCubic,
    switchOutCurve: Curves.easeInCubic,
    child: ready ? const Library() : Welcome(onDone: enter),
  );
}

/// A start page picture. The view drifts from [from] to [to] while it shows,
/// which lets a tall phone screen travel across a wide painting.
typedef Slide = ({
  String key,
  String title,
  String by,
  Alignment from,
  Alignment to,
});

const slides = <Slide>[
  (
    key: 'rSK-A-175',
    title: 'The Floating Feather',
    by: "Melchior d'Hondecoeter",
    from: Alignment(-.75, 0),
    to: Alignment(-.2, 0),
  ),
  (
    key: 'm45434',
    title: 'Under the Wave off Kanagawa',
    by: 'Katsushika Hokusai',
    from: Alignment(-.45, 0),
    to: Alignment(.15, 0),
  ),
  (
    key: 'c141639',
    title: 'Twilight in the Wilderness',
    by: 'Frederic Edwin Church',
    from: Alignment(.35, 0),
    to: Alignment(-.15, 0),
  ),
  (
    key: 'm436535',
    title: 'Wheat Field with Cypresses',
    by: 'Vincent van Gogh',
    from: Alignment(.2, 0),
    to: Alignment(.85, 0),
  ),
  (
    key: 'AS11-44-6552',
    title: 'Earth over the Moon',
    by: 'Apollo 11 crew, NASA',
    from: Alignment(-.25, 0),
    to: Alignment(.1, 0),
  ),
];

const steps = [
  (
    'Great art, on your phone',
    'Paintings and space photographs for your home and lock screens.',
  ),
  (
    'Make it your own',
    'Crop a picture, adjust its colors, or add grain, gradients and focus.',
  ),
  (
    'A new look every day',
    'Set the daily pick or your favorites to change automatically.',
  ),
];

/// Keeps text readable over bright parts of a painting.
const lift = [Shadow(color: Color(0xb3000000), blurRadius: 14)];

class Welcome extends StatefulWidget {
  final VoidCallback onDone;
  const Welcome({required this.onDone, super.key});
  @override
  State<Welcome> createState() => _WelcomeState();
}

class _WelcomeState extends State<Welcome> with TickerProviderStateMixin {
  static const hold = Duration(milliseconds: 5200);
  late final reveal =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 1250),
      )..addStatusListener((s) {
        if (s == AnimationStatus.completed && mounted) {
          setState(() => previous = null);
        }
      });
  Timer? timer;
  int step = 0;

  /// Counts up without wrapping, so every showing of a slide is a new layer.
  int shown = 0;
  int? previous;
  bool loading = false;
  bool get still => MediaQuery.disableAnimationsOf(context);

  ImageProvider source(int n) {
    final view = MediaQuery.sizeOf(context);
    final pixels = view.height * MediaQuery.devicePixelRatioOf(context) * 1.1;
    return ResizeImage(
      AssetImage('assets/start/${slides[n % slides.length].key}.jpg'),
      height: math.min(1800, pixels.ceil()),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    schedule();
  }

  void schedule() {
    timer?.cancel();
    if (still) return;
    precacheImage(source(shown + 1), context);
    timer = Timer(hold, advance);
  }

  /// Brings in the next picture once it is decoded, so it never opens blank.
  Future<void> advance() async {
    if (loading || reveal.isAnimating) return;
    loading = true;
    await precacheImage(source(shown + 1), context);
    loading = false;
    if (!mounted) return;
    setState(() {
      previous = still ? null : shown;
      shown++;
      layers.removeWhere((n, _) => n < shown - 1);
    });
    if (!still) reveal.forward(from: 0);
    schedule();
  }

  void go(int to) {
    if (to >= steps.length) return widget.onDone();
    if (to < 0 || to == step) return;
    HapticFeedback.selectionClick();
    setState(() => step = to);
    advance();
  }

  @override
  void dispose() {
    timer?.cancel();
    reveal.dispose();
    super.dispose();
  }

  /// Global keys keep a picture's motion going when it changes from the
  /// incoming layer to the outgoing one.
  final layers = <int, GlobalKey>{};
  Widget layer(int n) => Drift(
    key: layers.putIfAbsent(n, GlobalKey.new),
    image: source(n),
    slide: slides[n % slides.length],
  );

  @override
  Widget build(BuildContext c) {
    final slide = slides[shown % slides.length];
    final last = step == steps.length - 1;
    final edge = MediaQuery.paddingOf(c);
    final pace = speed(c) * 1.6;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
      ),
      child: PopScope(
        canPop: step == 0,
        onPopInvokedWithResult: (popped, _) {
          if (!popped) go(step - 1);
        },
        child: Scaffold(
          backgroundColor: midnight,
          body: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragEnd: (d) {
              final v = d.primaryVelocity ?? 0;
              // Swiping never leaves the page; only the button does that.
              if (v < -250 && !last) go(step + 1);
              if (v > 250) go(step - 1);
            },
            child: Stack(
              fit: StackFit.expand,
              children: [
                ExcludeSemantics(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (previous case final n?)
                        Recede(
                          key: ValueKey(n),
                          clock: reveal,
                          child: layer(n),
                        ),
                      Reveal(
                        key: ValueKey(shown),
                        clock: reveal,
                        active: previous != null,
                        turn: shown,
                        child: layer(shown),
                      ),
                    ],
                  ),
                ),
                const IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: [0, .16, .42, .72, 1],
                        colors: [
                          Color(0x99101115),
                          Color(0x00101115),
                          Color(0x00101115),
                          Color(0xd9101115),
                          Color(0xfa101115),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: edge.top + 10,
                  left: edge.left + 24,
                  right: edge.right + 12,
                  child: Row(
                    children: [
                      Text(
                        'Gallerie',
                        style: heading(20)
                            .copyWith(color: Colors.white, shadows: lift),
                      ),
                      const Spacer(),
                      TextButton(
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.white,
                          minimumSize: const Size(64, 48),
                        ),
                        onPressed: widget.onDone,
                        child: const Text('Skip'),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  left: edge.left + 24,
                  right: edge.right + 24,
                  bottom: edge.bottom + 24,
                  child: Align(
                    alignment: Alignment.bottomLeft,
                    heightFactor: 1,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: 520,
                        maxHeight: math.max(
                          120,
                          MediaQuery.sizeOf(c).height - edge.vertical - 100,
                        ),
                      ),
                      child: SingleChildScrollView(
                        reverse: true,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Swap(
                              pace: pace,
                              id: 'art$shown',
                              child: Text(
                                '${slide.title}  ·  ${slide.by}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  shadows: lift,
                                  fontSize: 13,
                                  height: 1.4,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Swap(
                              pace: pace,
                              id: 'step$step',
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    steps[step].$1,
                                    style: heading(34).copyWith(
                                      color: Colors.white,
                                      shadows: lift,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    steps[step].$2,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      shadows: lift,
                                      fontSize: 16,
                                      height: 1.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 28),
                            Row(
                              children: [
                                Semantics(
                                  label: 'Step ${step + 1} of ${steps.length}',
                                  child: Row(
                                    children: [
                                      for (int i = 0; i < steps.length; i++)
                                        AnimatedContainer(
                                          duration: pace,
                                          curve: Curves.easeOutCubic,
                                          width: i == step ? 28 : 8,
                                          height: 8,
                                          margin: const EdgeInsets.only(
                                            right: 8,
                                          ),
                                          decoration: BoxDecoration(
                                            color: i == step
                                                ? blue
                                                : Colors.white38,
                                            borderRadius: BorderRadius.circular(
                                              4,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Align(
                                    alignment: Alignment.centerRight,
                                    child: FilledButton(
                                      style: FilledButton.styleFrom(
                                        minimumSize: const Size(132, 56),
                                      ),
                                      onPressed: () => go(step + 1),
                                      child: Text(
                                        last ? 'Get started' : 'Next',
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Slow zoom and pan. Each showing keeps its own clock, so a picture goes on
/// moving while the next one opens over it.
class Drift extends StatefulWidget {
  final ImageProvider image;
  final Slide slide;
  const Drift({required this.image, required this.slide, super.key});
  @override
  State<Drift> createState() => _DriftState();
}

class _DriftState extends State<Drift> with SingleTickerProviderStateMixin {
  late final clock = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 8000),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      clock.stop();
    } else if (!clock.isCompleted) {
      clock.forward();
    }
  }

  @override
  void dispose() {
    clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) => ClipRect(
    child: AnimatedBuilder(
      animation: clock,
      builder: (_, child) {
        final t = Curves.easeInOutSine.transform(clock.value);
        return Transform.scale(
          scale: 1 + .09 * t,
          child: Image(
            image: widget.image,
            fit: BoxFit.cover,
            alignment: Alignment.lerp(widget.slide.from, widget.slide.to, t)!,
            width: double.infinity,
            height: double.infinity,
            gaplessPlayback: true,
            filterQuality: FilterQuality.medium,
          ),
        );
      },
    ),
  );
}

/// Opens a picture through a soft edge. Even turns grow a circle from a
/// changing point; odd turns sweep a diagonal across the screen.
class Reveal extends StatelessWidget {
  final AnimationController clock;
  final bool active;
  final int turn;
  final Widget child;
  const Reveal({
    required this.clock,
    required this.active,
    required this.turn,
    required this.child,
    super.key,
  });

  static const origins = [
    Alignment(.6, .7),
    Alignment(-.7, -.4),
    Alignment(.5, -.6),
  ];
  static const fade = [Colors.white, Colors.white, Color(0x00ffffff)];

  Gradient mask(double t) {
    if (turn.isEven) {
      return RadialGradient(
        center: origins[(turn ~/ 2) % origins.length],
        // Measured in short sides: 4 covers a tall phone from any origin.
        radius: math.max(.001, t * 4),
        colors: fade,
        stops: const [0, .68, 1],
      );
    }
    final edge = t * 1.5;
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: fade,
      stops: [0, (edge - .5).clamp(0.0, 1.0), edge.clamp(0.001, 1.0)],
    );
  }

  @override
  Widget build(BuildContext c) => AnimatedBuilder(
    animation: clock,
    child: child,
    builder: (_, child) {
      final t = active ? Curves.easeInOutCubic.transform(clock.value) : 1.0;
      // The mask stays in the tree when idle, so the picture keeps its state.
      return ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (r) =>
            (t >= 1
                    ? const LinearGradient(colors: [Colors.white, Colors.white])
                    : mask(t))
                .createShader(r),
        child: Transform.scale(scale: 1.14 - .14 * t, child: child),
      );
    },
  );
}

/// The outgoing picture moves closer and darkens as the next one opens.
class Recede extends StatelessWidget {
  final AnimationController clock;
  final Widget child;
  const Recede({required this.clock, required this.child, super.key});
  @override
  Widget build(BuildContext c) => AnimatedBuilder(
    animation: clock,
    child: child,
    builder: (_, child) {
      final t = Curves.easeInOutCubic.transform(clock.value);
      return Transform.scale(
        scale: 1 + .1 * t,
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(color: midnight.withValues(alpha: .5 * t)),
          child: child,
        ),
      );
    },
  );
}

/// Fades text out, then lifts the new text into place.
class Swap extends StatelessWidget {
  final Duration pace;
  final String id;
  final Widget child;
  const Swap({
    required this.pace,
    required this.id,
    required this.child,
    super.key,
  });
  @override
  Widget build(BuildContext c) => pace == Duration.zero
      ? child
      : AnimatedSize(
          duration: pace,
          curve: Curves.easeOutCubic,
          alignment: Alignment.bottomLeft,
          child: AnimatedSwitcher(
            duration: pace,
            switchInCurve: const Interval(.35, 1, curve: Curves.easeOutCubic),
            switchOutCurve: const Interval(.6, 1, curve: Curves.easeIn),
            layoutBuilder: (current, old) => Stack(
              alignment: Alignment.bottomLeft,
              children: [...old, ?current],
            ),
            transitionBuilder: (child, a) => FadeTransition(
              opacity: a,
              child: SlideTransition(
                position: Tween(
                  begin: const Offset(0, .25),
                  end: Offset.zero,
                ).animate(a),
                child: child,
              ),
            ),
            child: SizedBox(
              key: ValueKey(id),
              width: double.infinity,
              child: child,
            ),
          ),
        );
}
