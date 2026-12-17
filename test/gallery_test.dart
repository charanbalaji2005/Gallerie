import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mywalls/gallery.dart';
import 'package:mywalls/main.dart';

void main() {
  final raw = File('assets/catalog.json').readAsStringSync();
  final works = decodeGallery(raw);
  test('starter images exist and records are unique', () {
    expect(works.length, (jsonDecode(raw) as List).length);
    for (final a in works) {
      expect(File(a.asset).existsSync(), true);
    }
  });
  test('reject unsafe rights and URLs', () {
    for (final change in [
      {'rights': 'Unknown'},
      {'photo': 'http://example.org'},
    ]) {
      expect(
        () => decodeGallery(
          jsonEncode([
            {...works.first.fields, ...change},
          ]),
        ),
        throwsFormatException,
      );
    }
  });
  test('selection independent of order', () {
    final d = DateTime(2026, 11, 25);
    expect(feature(works, d), feature(works.reversed.toList(), d));
    expect(feature(works, d), isNot(feature(works, DateTime(2026, 11, 26))));
  });
  test('search, collections and favorites', () {
    final a = works.first;
    expect(a.matches(a.title.toUpperCase(), a['series'], {}), true);
    expect(a.matches('', 'Saved', {}), false);
    expect(a.matches('', 'Saved', {a.id}), true);
  });
  test('effect options', () {
    expect(looks.toSet().length, 27);
    expect(pairs.toSet().length, 6);
  });
}
