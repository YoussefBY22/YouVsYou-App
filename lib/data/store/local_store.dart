import 'dart:async';
import 'dart:convert';

/// One stored row. Mirrors the Supabase `records` table.
class Rec {
  final String collection;
  final String id;
  Map<String, dynamic> data;
  int updatedMs; // client clock, last-write-wins
  bool deleted;
  bool dirty; // not yet pushed to the server

  Rec({required this.collection, required this.id, required this.data, required this.updatedMs, this.deleted = false, this.dirty = true});

  Map<String, dynamic> toJson() => {'c': collection, 'id': id, 'd': data, 'u': updatedMs, 'x': deleted, 'dirty': dirty};
  factory Rec.fromJson(Map<String, dynamic> j) => Rec(
        collection: j['c'],
        id: j['id'],
        data: Map<String, dynamic>.from(j['d'] as Map),
        updatedMs: (j['u'] as num).toInt(),
        deleted: j['x'] == true,
        dirty: j['dirty'] == true,
      );
}

typedef ReadFn = Future<String?> Function(String name);
typedef WriteFn = Future<void> Function(String name, String content);

/// Local-first document store: everything lives in memory, is persisted to a
/// JSON file (debounced) and synced to Supabase by [SyncEngine].
class LocalStore {
  static const fileName = 'nizam_db.json';
  final ReadFn _read;
  final WriteFn _write;
  final Map<String, Map<String, Rec>> _data = {};
  String lastPull = ''; // server timestamp cursor
  int version = 0; // bumps on every change → cheap cache invalidation
  Timer? _saveTimer;
  final _changes = StreamController<String>.broadcast();

  LocalStore(this._read, this._write);

  /// Emits the collection name whenever it changes.
  Stream<String> get changes => _changes.stream;

  Future<void> load() async {
    final raw = await _read(fileName);
    if (raw == null || raw.isEmpty) return;
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      lastPull = (j['lastPull'] as String?) ?? '';
      for (final r in (j['records'] as List)) {
        final rec = Rec.fromJson(Map<String, dynamic>.from(r as Map));
        _data.putIfAbsent(rec.collection, () => {})[rec.id] = rec;
      }
    } catch (_) {
      // Corrupted file: keep a copy and start fresh rather than crash.
      await _write('$fileName.corrupt', raw);
    }
  }

  Iterable<Rec> _live(String c) => (_data[c]?.values ?? const <Rec>[]).where((r) => !r.deleted);

  List<Map<String, dynamic>> list(String collection) => _live(collection).map((r) => r.data).toList();

  Map<String, dynamic>? get(String collection, String id) {
    final r = _data[collection]?[id];
    return (r == null || r.deleted) ? null : r.data;
  }

  void put(String collection, String id, Map<String, dynamic> data) {
    final map = _data.putIfAbsent(collection, () => {});
    map[id] = Rec(collection: collection, id: id, data: data, updatedMs: DateTime.now().millisecondsSinceEpoch);
    _changed(collection);
  }

  void delete(String collection, String id) {
    final r = _data[collection]?[id];
    if (r == null) return;
    r
      ..deleted = true
      ..dirty = true
      ..updatedMs = DateTime.now().millisecondsSinceEpoch;
    _changed(collection);
  }

  // ── sync helpers ──
  List<Rec> dirtyRecords() => [for (final m in _data.values) ...m.values.where((r) => r.dirty)];

  void markClean(Iterable<Rec> recs, Map<String, int> sentVersions) {
    for (final r in recs) {
      // Only clean it if it was not modified again while the push was in flight.
      if (sentVersions['${r.collection}/${r.id}'] == r.updatedMs) r.dirty = false;
    }
    scheduleSave();
  }

  /// Applies a remote row if it is newer. Returns true when something changed.
  bool applyRemote(Rec remote) {
    final map = _data.putIfAbsent(remote.collection, () => {});
    final local = map[remote.id];
    if (local != null && local.updatedMs >= remote.updatedMs) return false;
    remote.dirty = false;
    map[remote.id] = remote;
    version++;
    return true;
  }

  void notifyRemoteApplied(Set<String> collections) {
    for (final c in collections) {
      _changes.add(c);
    }
    scheduleSave();
  }

  /// Full export (for backup / email).
  Map<String, dynamic> exportAll() => {
        'app': 'nizam',
        'exportedAt': DateTime.now().toIso8601String(),
        'collections': {for (final e in _data.entries) e.key: _live(e.key).map((r) => r.data).toList()},
      };

  /// Imports a backup produced by [exportAll] (merges, imported rows win).
  int importAll(Map<String, dynamic> backup) {
    var n = 0;
    final cols = Map<String, dynamic>.from(backup['collections'] as Map);
    for (final e in cols.entries) {
      for (final row in e.value as List) {
        final m = Map<String, dynamic>.from(row as Map);
        final id = (m['id'] ?? '').toString();
        if (id.isEmpty) continue;
        put(e.key, id, m);
        n++;
      }
    }
    return n;
  }

  void wipe() {
    for (final m in _data.values) {
      for (final r in m.values) {
        r
          ..deleted = true
          ..dirty = true
          ..updatedMs = DateTime.now().millisecondsSinceEpoch;
      }
    }
    version++;
    for (final c in _data.keys) {
      _changes.add(c);
    }
    scheduleSave();
  }

  void _changed(String c) {
    version++;
    _changes.add(c);
    scheduleSave();
  }

  void scheduleSave() {
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 400), flush);
  }

  Future<void> flush() async {
    _saveTimer?.cancel();
    final out = {
      'v': 1,
      'lastPull': lastPull,
      'records': [for (final m in _data.values) ...m.values.map((r) => r.toJson())],
    };
    await _write(fileName, jsonEncode(out));
  }
}
