import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:sk_canvas_zk_studios/sk_canvas_zk_studios.dart';

import 'transport.dart';

class Team {
  final connection = Connection();
  String address = kIsWeb ? Uri.base.origin : 'http://127.0.0.1:4310';
  String user = '', room = '', role = '';
  int revision = 0;
  bool get joined => room.isNotEmpty;
  bool get owner => role == 'owner';
  Future<dynamic> call(String op, [SKCanvasMap data = const {}]) async {
    final origin = Uri.parse(address.trim());
    if (origin.scheme != 'https' &&
        !(origin.scheme == 'http' &&
            ['127.0.0.1', 'localhost'].contains(origin.host))) {
      throw StateError('Use HTTPS for remote servers.');
    }
    final raw = await connection
        .send(
          origin.resolve('/api'),
          jsonEncode({
            'op': op,
            if (joined) 'token': room,
            if (user.isNotEmpty) 'account': user,
            ...data,
          }),
        )
        .timeout(const Duration(seconds: 24));
    final result = jsonDecode(raw);
    if (result is Map && result['error'] != null)
      throw StateError(result['error']);
    return result;
  }

  void leave() {
    room = '';
    role = '';
    revision = 0;
  }
}

bool equal(dynamic a, dynamic b) => jsonEncode(a) == jsonEncode(b);

/// Merge independent properties; a conflicting edit never silently wins.
SKCanvasProject merge(
  SKCanvasProject base,
  SKCanvasProject mine,
  SKCanvasProject remote,
) {
  dynamic pick(dynamic a, dynamic b, dynamic c) {
    if (equal(a, b)) return c;
    if (equal(a, c) || equal(b, c)) return b;
    throw StateError('Concurrent change');
  }

  SKCanvasMap fields(SKCanvasMap a, SKCanvasMap b, SKCanvasMap c) {
    final out = <String, dynamic>{};
    for (final k in {...a.keys, ...b.keys, ...c.keys}) {
      final val = pick(a[k], b[k], c[k]);
      if (val != null) out[k] = val;
    }
    return out;
  }

  Map<String, SKCanvasMap> byId(SKCanvasProject p) => {
        for (final b in p.layers) b['id'] as String: b,
      };
  final a = byId(base), b = byId(mine), c = byId(remote);
  final common =
      a.keys.toSet().intersection(b.keys.toSet()).intersection(c.keys.toSet());
  List<String> order(Map<String, SKCanvasMap> m) =>
      m.keys.where(common.contains).toList();
  final List<String> ids = pick(order(a), order(b), order(c));
  final layers = <SKCanvasMap>[];
  for (final id in <String>{...ids, ...c.keys, ...b.keys}) {
    final item = common.contains(id)
        ? fields(a[id]!, b[id]!, c[id]!)
        : pick(a[id], b[id], c[id]);
    if (item != null) layers.add(item);
  }
  return SKCanvasProject.fromJson({
    'version': 3,
    for (final k in ['width', 'height', 'name', 'background'])
      k: pick(base.data[k], mine.data[k], remote.data[k]),
    'assets': fields(base.assets, mine.assets, remote.assets),
    'blocks': layers,
  });
}
