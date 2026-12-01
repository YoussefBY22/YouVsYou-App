import '../data/store/local_store.dart';

/// Typed view over one collection of the [LocalStore], with a cached list
/// that is rebuilt only when the store version changes.
class Repo<T> {
  final LocalStore store;
  final String collection;
  final T Function(Map<String, dynamic>) fromJson;
  final Map<String, dynamic> Function(T) toJson;
  final String Function(T) idOf;

  List<T>? _cache;
  Map<String, T>? _index;
  int _cacheVersion = -1;

  Repo(this.store, this.collection, {required this.fromJson, required this.toJson, required this.idOf});

  void _ensure() {
    if (_cacheVersion == store.version && _cache != null) return;
    final list = <T>[];
    for (final m in store.list(collection)) {
      try {
        list.add(fromJson(m));
      } catch (_) {
        // skip malformed rows instead of crashing the UI
      }
    }
    _cache = list;
    _index = {for (final e in list) idOf(e): e};
    _cacheVersion = store.version;
  }

  List<T> get all {
    _ensure();
    return _cache!;
  }

  T? byId(String? id) {
    if (id == null) return null;
    _ensure();
    return _index![id];
  }

  Iterable<T> where(bool Function(T) test) => all.where(test);

  /// Inserts or updates. Always pass the full object.
  void save(T item) => store.put(collection, idOf(item), toJson(item));

  void saveAll(Iterable<T> items) {
    for (final i in items) {
      save(i);
    }
  }

  void remove(String id) => store.delete(collection, id);

  bool get isEmpty => all.isEmpty;
  int get length => all.length;
}
