import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:path_provider/path_provider.dart';
import 'geocoding_service.dart';

class _Entry {
  final String name, norm;
  final LatLng point;
  _Entry(this.name, this.point) : norm = PlacesRepository.normalize(name);
}

/// مواقع قضاء السماوة: تنحفظ بالجوال وتنسحب من الإنترنت كل 6 ساعات بدون تحديث التطبيق.
class PlacesRepository {
  PlacesRepository._();
  static final instance = PlacesRepository._();

  static const url =
      'https://raw.githubusercontent.com/Hussein1988-ops/obra/main/data/muthanna_places.json';
  static const maxAge = Duration(hours: 6);

  List<_Entry> _items = [];
  Future<void>? _init;

  static String normalize(String s) => s
      .replaceAll(RegExp(r'[\u064B-\u065F\u0670\u0640]'), '')
      .replaceAll(RegExp(r'[أإآ]'), 'ا')
      .replaceAll('ة', 'ه')
      .replaceAll('ى', 'ي')
      .toLowerCase()
      .trim();

  Future<File> _file() async {
    final dir = await getApplicationSupportDirectory();
    return File('${dir.path}/muthanna_places.json');
  }

  bool _parse(String body) {
    try {
      final list = (jsonDecode(body) as Map)['places'] as List;
      final items = [
        for (final e in list)
          _Entry(e['n'] as String,
              LatLng((e['lat'] as num).toDouble(), (e['lon'] as num).toDouble()))
      ];
      if (items.isEmpty) return false;
      _items = items;
      return true;
    } catch (_) {
      return false;
    }
  }

  /// يحمّل النسخة المحفوظة فوراً، ويحدّثها بالخلفية إذا مرّت 6 ساعات.
  Future<void> ensureInit() => _init ??= _load();

  Future<void> _load() async {
    final f = await _file();
    final exists = await f.exists();
    if (exists) _parse(await f.readAsString());
    final stale =
        !exists || DateTime.now().difference(await f.lastModified()) > maxAge;
    if (stale) unawaited(_refresh(f));
  }

  Future<void> _refresh(File f) async {
    try {
      final r = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 20));
      if (r.statusCode != 200) return;
      final body = utf8.decode(r.bodyBytes);
      if (_parse(body)) await f.writeAsString(body);
    } catch (_) {}
  }

  Future<List<Place>> search(String q, {int limit = 8}) async {
    await ensureInit();
    final n = normalize(q);
    if (n.length < 2) return [];
    final starts = <Place>[], contains = <Place>[];
    for (final e in _items) {
      if (e.norm.startsWith(n)) {
        starts.add(Place(e.name, e.point));
      } else if (e.norm.contains(n)) {
        contains.add(Place(e.name, e.point));
      }
    }
    return [...starts, ...contains].take(limit).toList();
  }
}
