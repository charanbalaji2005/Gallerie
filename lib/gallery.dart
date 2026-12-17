import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path_provider/path_provider.dart';

/// Pictures shown on the start page. These ship in high resolution, in
/// assets/start, so they stay sharp full screen and without a connection.
const startKeys = [
  'rSK-A-175',
  'm45434',
  'c141639',
  'm436535',
  'AS11-44-6552',
];

class Art {
  final Map<String, String> fields;
  Art(this.fields);
  String operator [](String name) => fields[name]!;
  String get id => this['key'];
  String get title => this['name'];
  String get asset =>
      'assets/${startKeys.contains(id) ? 'start' : 'photos'}/$id.jpg';
  bool matches(String search, String group, Set<String> saved) =>
      (group == 'All' ||
          group == this['series'] ||
          (group == 'Offline' &&
              (bundled.contains(id) ||
                  localFile(this)?.existsSync() == true)) ||
          (group == 'New this week' && recent(this)) ||
          (group == 'Saved' && saved.contains(id))) &&
      [
        'name',
        'artist',
        'museum',
        'date',
        'series',
      ].any((k) => this[k].toLowerCase().contains(search.trim().toLowerCase()));
}

List<Art> decodeGallery(String raw) {
  final keys = <String>{};
  final result = <Art>[];
  for (final row in jsonDecode(raw) as List) {
    if (row is! Map ||
        ![
          'key',
          'name',
          'date',
          'artist',
          'museum',
          'page',
          'photo',
          'rights',
          'credit',
          'series',
        ].every(
          (k) => row[k] is String && (row[k] as String).trim().isNotEmpty,
        )) {
      continue;
    }
    if (![
      'CC0',
      'Public domain',
      'Public domain (US)',
    ].contains(row['rights'])) {
      continue;
    }
    if (!['page', 'photo'].every((k) {
      final u = Uri.tryParse(row[k]);
      return u != null && u.scheme == 'https' && u.host.isNotEmpty;
    })) {
      continue;
    }
    if (!RegExp(r'^[a-zA-Z0-9_-]+$').hasMatch(row['key']) ||
        !keys.add(row['key'])) {
      continue;
    }
    result.add(Art(Map<String, String>.from(row)));
  }
  if (result.isEmpty) throw const FormatException('No open images found');
  return result;
}

Art feature(List<Art> list, DateTime local) {
  final day = DateTime.utc(
    local.year,
    local.month,
    local.day,
  ).difference(DateTime.utc(2025, 3, 20)).inDays;
  final ordered = [...list]..sort((a, b) => a.id.compareTo(b.id));
  return ordered[(day + day ~/ list.length * 3) % ordered.length];
}

const feed = String.fromEnvironment('GALLERY_URL');
final bundled = <String>{};
Future<List<Art>> starter() async {
  final works = decodeGallery(
    await rootBundle.loadString('assets/catalog.json'),
  );
  bundled.addAll(works.map((a) => a.id));
  return works;
}

Future<File> photo(Art a) async {
  final dir = storage ?? await getApplicationSupportDirectory();
  final dest = File('${dir.path}/${a.id}.jpg');
  if (await dest.exists()) return dest;
  if (bundled.contains(a.id)) {
    final data = await rootBundle.load(a.asset);
    return dest.writeAsBytes(
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    );
  }
  await download(Uri.parse(a['photo']), dest, 16000000);
  await trimCache(dest.path);
  return dest;
}

Future<void> download(Uri uri, File file, int limit) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
  final tmp = File('${file.path}.${DateTime.now().microsecondsSinceEpoch}');
  try {
    if (uri.scheme != 'https') throw const FormatException('HTTPS required');
    final request = await client.getUrl(uri);
    final response = await request.close().timeout(const Duration(seconds: 20));
    if (response.statusCode != 200) {
      throw HttpException('Status ${response.statusCode}');
    }
    var total = 0;
    await response
        .timeout(const Duration(seconds: 15))
        .map((chunk) {
          total += chunk.length;
          if (total > limit) throw const FormatException('File too large');
          return chunk;
        })
        .pipe(tmp.openWrite());
    await tmp.rename(file.path);
  } finally {
    client.close(force: true);
    if (await tmp.exists()) await tmp.delete();
  }
}

Future<List<Art>> refreshGallery() async {
  final local = await starter();
  if (feed.isEmpty) return local;
  final dest = File('${(await getTemporaryDirectory()).path}/collection.json');
  await download(Uri.parse(feed), dest, 5000000);
  final incoming = decodeGallery(await dest.readAsString());
  return {
    ...{for (final a in local) a.id: a},
    for (final a in incoming) a.id: a,
  }.values.toList();
}

Directory? storage;
int capacity = 128;
final pinned = <String>{};
late SharedPreferences config;
bool recent(Art a) {
  final date = DateTime.tryParse(a.fields['added'] ?? '');
  if (date == null) return false;
  final n = DateTime.now().difference(date).inDays;
  return n >= 0 && n < 7;
}

Future<void> loadStorage(SharedPreferences settings) async {
  config = settings;
  storage = await getApplicationSupportDirectory();
  capacity = config.getInt('cache') ?? 128;
  pinned.addAll(config.getStringList('pins') ?? []);
}

File? localFile(Art a) =>
    storage == null ? null : File('${storage!.path}/${a.id}.jpg');
Future<void> pin(Art a) async {
  if (bundled.contains(a.id)) return;
  await photo(a);
  pinned.add(a.id);
  await config.setStringList('pins', pinned.toList());
}

Future<void> trimCache(String keep) async {
  if (storage == null) return;
  final files =
      storage!
          .listSync()
          .whereType<File>()
          .where(
            (f) =>
                f.path.endsWith('.jpg') &&
                !pinned.contains(f.uri.pathSegments.last.split('.').first),
          )
          .toList()
        ..sort((a, b) => a.lastModifiedSync().compareTo(b.lastModifiedSync()));
  int bytes = files.fold(0, (sum, f) => sum + f.lengthSync());
  for (final f in files) {
    if (bytes <= capacity * 1048576) break;
    if (f.path != keep) {
      bytes -= f.lengthSync();
      await f.delete();
    }
  }
}
