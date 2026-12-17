part of 'main.dart';

class Library extends StatefulWidget {
  const Library({super.key});
  @override
  State<Library> createState() => _LibraryState();
}

class _LibraryState extends State<Library> {
  List<Art> art = [];
  bool browse = false;
  String color = 'Any';
  String group = 'All', query = '';
  final field = TextEditingController();
  final scroll = ScrollController();
  Offset lean = Offset.zero;
  @override
  void initState() {
    super.initState();
    starter()
        .then((v) {
          if (mounted) setState(() => art = v);
          if (feed.isNotEmpty) reload();
        })
        .catchError((Object e) => notice('$e'));
  }

  Future<void> reload() async {
    try {
      final v = await refreshGallery();
      if (mounted) setState(() => art = v);
      if (feed.isEmpty) notice('Offline gallery refreshed');
    } catch (_) {
      notice('Showing the offline gallery');
    }
  }

  @override
  void dispose() {
    field.dispose();
    scroll.dispose();
    super.dispose();
  }

  void select(String value) {
    if (scroll.hasClients) scroll.jumpTo(0);
    setState(() {
      browse = true;
      group = value;
      query = '';
      field.clear();
    });
  }

  Future<void> pick() async {
    try {
      final path = await bridge.invokeMethod<String>('choose');
      if (path != null && mounted) {
        await push(context, Studio(file: File(path)));
      }
    } catch (e) {
      notice('Could not open photo: $e');
    }
  }

  @override
  Widget build(BuildContext c) {
    if (art.isEmpty) return const Scaffold(body: Gleam());
    final today = feature(art, DateTime.now());
    final groups = art.map((a) => a['series']).toSet();
    return PopScope(
      canPop: !browse,
      onPopInvokedWithResult: (ok, _) {
        if (!ok) setState(() => browse = false);
      },
      child: Scaffold(
        resizeToAvoidBottomInset: true,
        body: SafeArea(
          top: false,
          bottom: false,
          child: Stack(
            fit: StackFit.expand,
            children: [
              IndexedStack(
                index: browse ? 1 : 0,
                children: [
                  home(today, groups),
                  ValueListenableBuilder(
                    valueListenable: marks,
                    builder: (_, saved, child) => grid(
                      groups,
                      art
                          .where(
                            (a) =>
                                a.matches(query, group, saved) &&
                                acceptColor(a, color),
                          )
                          .toList(),
                    ),
                  ),
                ],
              ),
              if (MediaQuery.viewInsetsOf(c).bottom == 0)
                Positioned(
                  bottom: MediaQuery.paddingOf(c).bottom + 14,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: glass(
                      SizedBox(
                        width: 268,
                        height: 56,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            AnimatedAlign(
                              duration: speed(c),
                              curve: Curves.easeOutCubic,
                              alignment: browse
                                  ? Alignment.centerRight
                                  : Alignment.centerLeft,
                              child: FractionallySizedBox(
                                widthFactor: .5,
                                heightFactor: 1,
                                child: Container(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(40),
                                    color: blue.withValues(alpha: .32),
                                    border: Border.all(color: Colors.white24),
                                  ),
                                ),
                              ),
                            ),
                            Row(
                              children: [
                                for (final tab in [
                                  (false, Icons.auto_awesome_outlined, 'Home'),
                                  (true, Icons.grid_view_rounded, 'Browse'),
                                ])
                                  Expanded(
                                    child: Semantics(
                                      selected: browse == tab.$1,
                                      child: TextButton.icon(
                                        style: TextButton.styleFrom(
                                          foregroundColor: Colors.white,
                                          minimumSize: const Size(0, 52),
                                        ),
                                        onPressed: () {
                                          FocusScope.of(c).unfocus();
                                          setState(() => browse = tab.$1);
                                        },
                                        icon: Icon(tab.$2, size: 19),
                                        label: FittedBox(child: Text(tab.$3)),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      radius: 42,
                      inset: 5,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget home(Art a, Set<String> groups) => LayoutBuilder(
    builder: (c, box) {
      final edge = MediaQuery.paddingOf(c);
      final reduced = MediaQuery.disableAnimationsOf(c);
      return Stack(
        fit: StackFit.expand,
        children: [
          GestureDetector(
            onPanUpdate: reduced
                ? null
                : (d) => setState(
                    () => lean = Offset(
                      (lean.dx + d.delta.dx).clamp(-16, 16),
                      (lean.dy + d.delta.dy).clamp(-16, 16),
                    ),
                  ),
            onPanEnd: (_) => setState(() => lean = Offset.zero),
            onTap: () => open(art, art.indexOf(a), prefix: 'lead'),
            child: AnimatedContainer(
              duration: speed(c),
              curve: Curves.easeOutCubic,
              transformAlignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, .001)
                ..translateByDouble(lean.dx, lean.dy, 0, 1)
                ..rotateY(lean.dx * .002)
                ..rotateX(-lean.dy * .002)
                ..scaleByDouble(1.14, 1.14, 1, 1),
              child: Hero(tag: 'lead${a.id}', child: picture(a, width: 1600)),
            ),
          ),
          const IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.black54, Colors.transparent, Colors.black87],
                  stops: [0, .36, 1],
                ),
              ),
            ),
          ),
          Positioned(
            top: edge.top + 8,
            left: 20,
            right: 16,
            child: Row(
              children: [
                Expanded(child: Text('My Walls', style: heading(26))),
                action(Icons.add_photo_alternate_outlined, 'Open photo', pick),
                action(
                  Icons.schedule,
                  'Automatic wallpaper',
                  () => cycle(c, art),
                ),
                action(
                  Icons.settings_outlined,
                  'Settings',
                  () => push(c, Preferences(art)),
                ),
              ],
            ),
          ),
          Positioned(
            bottom: edge.bottom + 100,
            left: 18,
            right: 18,
            child: Align(
              alignment: Alignment.bottomLeft,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: 560,
                  maxHeight: math.max(100, box.maxHeight - edge.vertical - 180),
                ),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      tinted(
                        a,
                        (color) => glass(
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'DAILY SELECTION',
                                      style: TextStyle(
                                        color: color,
                                        fontSize: 11,
                                        letterSpacing: 2,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      a.title,
                                      style: heading(24),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      a['artist'],
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              IconButton.filled(
                                style: IconButton.styleFrom(
                                  backgroundColor: color,
                                  foregroundColor: midnight,
                                  minimumSize: const Size.square(50),
                                ),
                                tooltip: 'View artwork',
                                onPressed: () =>
                                    open(art, art.indexOf(a), prefix: 'lead'),
                                icon: const Icon(Icons.north_east),
                              ),
                            ],
                          ),
                          tint: color,
                          inset: 19,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text('Collections', style: heading(18)),
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 86,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: groups.length,
                          separatorBuilder: (_, i) => const SizedBox(width: 10),
                          itemBuilder: (_, i) {
                            final name = groups.elementAt(i);
                            return Semantics(
                              button: true,
                              label: name,
                              child: GestureDetector(
                                onTap: () => select(name),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(20),
                                  child: SizedBox(
                                    width: 148,
                                    child: Stack(
                                      fit: StackFit.expand,
                                      children: [
                                        picture(
                                          art.firstWhere(
                                            (v) => v['series'] == name,
                                          ),
                                          width: 360,
                                        ),
                                        const ColoredBox(color: Colors.black45),
                                        Center(
                                          child: Text(
                                            name,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    },
  );
  void open(List<Art> items, int i, {String prefix = 'tile'}) =>
      push(context, Viewer(items, i, prefix));
  Widget grid(Set<String> groups, List<Art> results) => RefreshIndicator(
    onRefresh: reload,
    edgeOffset: 164,
    child: CustomScrollView(
      controller: scroll,
      physics: const AlwaysScrollableScrollPhysics(),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverAppBar(
          pinned: true,
          automaticallyImplyLeading: false,
          toolbarHeight: 136,
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          flexibleSpace: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: glass(
                Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: field,
                            onChanged: (v) => setState(() => query = v),
                            decoration: InputDecoration(
                              border: InputBorder.none,
                              prefixIcon: const Icon(Icons.search),
                              hintText: 'Find artwork or artist',
                              suffixIcon: query.isEmpty
                                  ? null
                                  : action(Icons.close, 'Clear', () {
                                      field.clear();
                                      setState(() => query = '');
                                    }),
                            ),
                          ),
                        ),
                        action(
                          Icons.schedule,
                          'Rotate selection',
                          results.isEmpty
                              ? null
                              : () => cycle(context, results),
                        ),
                        action(
                          Icons.add_photo_alternate_outlined,
                          'Open photo',
                          pick,
                        ),
                      ],
                    ),
                    SizedBox(
                      height: 48,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          PopupMenuButton<String>(
                            icon: Icon(
                              Icons.palette_outlined,
                              color: color == 'Any' ? null : blue,
                            ),
                            tooltip: 'Color filter',
                            initialValue: color,
                            onSelected: (s) => setState(() => color = s),
                            itemBuilder: (_) => [
                              for (final name in [
                                'Any',
                                'Warm',
                                'Cool',
                                'Green',
                                'Dark',
                                'Light',
                                'Material match',
                              ])
                                PopupMenuItem(value: name, child: Text(name)),
                            ],
                          ),
                          for (final g in [
                            'All',
                            'Saved',
                            'New this week',
                            'Offline',
                            ...groups,
                          ])
                            Padding(
                              padding: const EdgeInsets.only(right: 7),
                              child: ChoiceChip(
                                selected: g == group,
                                label: Text(g),
                                onSelected: (_) => select(g),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                inset: 9,
              ),
            ),
          ),
        ),
        if (results.isEmpty)
          const SliverFillRemaining(
            hasScrollBody: false,
            child: Center(child: Text('No pictures in this selection.')),
          )
        else
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              14,
              12,
              14,
              112 + MediaQuery.paddingOf(context).bottom,
            ),
            sliver: SliverMasonryGrid.count(
              crossAxisCount: math.max(
                2,
                MediaQuery.sizeOf(context).width ~/ 195,
              ),
              mainAxisSpacing: 14,
              crossAxisSpacing: 12,
              childCount: results.length,
              itemBuilder: (c, i) {
                final a = results[i];
                return Semantics(
                  button: true,
                  child: GestureDetector(
                    onTap: () => open(results, i),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AspectRatio(
                          aspectRatio: [.72, .93, .8, .67][i % 4],
                          child: Hero(
                            tag: 'tile${a.id}',
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(20),
                              child: picture(a, width: 600),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(5, 7, 3, 0),
                          child: Text(
                            a.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    ),
  );
}

class Viewer extends StatefulWidget {
  final List<Art> list;
  final int start;
  final String prefix;
  const Viewer(this.list, this.start, this.prefix, {super.key});
  @override
  State<Viewer> createState() => _ViewerState();
}

class _ViewerState extends State<Viewer> {
  late int index = widget.start;
  late final pages = PageController(initialPage: index);
  @override
  void dispose() {
    pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) {
    final a = widget.list[index];
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          PageView.builder(
            controller: pages,
            itemCount: widget.list.length,
            onPageChanged: (i) => setState(() => index = i),
            itemBuilder: (_, i) {
              final work = widget.list[i];
              return Hero(
                tag: '${widget.prefix}${work.id}',
                child: InteractiveViewer(
                  maxScale: 5,
                  child: SizedBox.expand(child: picture(work, width: 1600)),
                ),
              );
            },
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      glass(const BackButton(), inset: 0),
                      glass(
                        action(
                          Icons.download_outlined,
                          'Keep offline',
                          () async {
                            try {
                              await photo(a);
                              await pin(a);
                              notice('Available offline');
                            } catch (e) {
                              notice('$e');
                            }
                          },
                        ),
                        inset: 0,
                      ),
                    ],
                  ),
                  const Spacer(),
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 540),
                      child: tinted(
                        a,
                        (color) => glass(
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                a.title,
                                style: heading(20),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                a['artist'],
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: FilledButton(
                                      style: FilledButton.styleFrom(
                                        backgroundColor: color,
                                        foregroundColor: midnight,
                                        minimumSize: const Size(0, 48),
                                      ),
                                      onPressed: () => applyArt(c, a),
                                      child: const FittedBox(
                                        child: Text('Apply'),
                                      ),
                                    ),
                                  ),
                                  action(Icons.tune, 'Edit', () async {
                                    try {
                                      final file = await photo(a);
                                      if (c.mounted) {
                                        push(
                                          c,
                                          Studio(
                                            file: file,
                                            credit: [
                                              a.title,
                                              a['artist'],
                                              a['credit'],
                                              a['page'],
                                            ].join(' · '),
                                          ),
                                        );
                                      }
                                    } catch (e) {
                                      notice('$e');
                                    }
                                  }),
                                  ValueListenableBuilder(
                                    valueListenable: marks,
                                    builder: (_, saved, child) => action(
                                      saved.contains(a.id)
                                          ? Icons.favorite
                                          : Icons.favorite_border,
                                      saved.contains(a.id)
                                          ? 'Remove favorite'
                                          : 'Favorite',
                                      () {
                                        HapticFeedback.selectionClick();
                                        final next = {...saved};
                                        if (!next.add(a.id)) next.remove(a.id);
                                        marks.value = next;
                                        if (next.contains(a.id)) {
                                          pin(a).catchError(
                                            (Object e) => notice(
                                              'Cannot save offline: $e',
                                            ),
                                          );
                                        }
                                        prefs.setStringList(
                                          'stars',
                                          next.toList(),
                                        );
                                      },
                                    ),
                                  ),
                                  action(
                                    Icons.info_outline,
                                    'Image credits',
                                    () => showModalBottomSheet(
                                      context: c,
                                      showDragHandle: true,
                                      builder: (ctx) => SafeArea(
                                        child: ListView(
                                          shrinkWrap: true,
                                          padding: const EdgeInsets.all(22),
                                          children: [
                                            Text(a.title, style: heading(23)),
                                            for (final key in [
                                              'artist',
                                              'date',
                                              'museum',
                                              'rights',
                                              'credit',
                                              'page',
                                            ])
                                              SelectableText(a[key]),
                                            TextButton(
                                              onPressed: () async {
                                                if (!await launchUrl(
                                                  Uri.parse(a['page']),
                                                )) {
                                                  notice(
                                                    'Unable to open source',
                                                  );
                                                }
                                              },
                                              child: const Text(
                                                'Open source record',
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          tint: color,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
