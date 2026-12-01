import 'dart:async';

import '../store/local_store.dart';
import 'supabase_rest.dart';

enum SyncState { off, idle, syncing, error }

/// Push dirty local rows, then pull everything newer than the cursor.
/// Conflict rule: last write wins on `updated_ms` (client clock).
class SyncEngine {
  final LocalStore store;
  SupabaseRest? client;
  String email = '';
  String password = '';
  SyncState state = SyncState.off;
  String? lastError;
  DateTime? lastSync;
  final _status = StreamController<SyncState>.broadcast();
  Timer? _debounce;
  Timer? _periodic;
  bool _running = false;
  void Function(String refreshToken)? onToken;

  SyncEngine(this.store);

  Stream<SyncState> get status => _status.stream;

  void configure({required String url, required String anonKey, required String email, required String password, String refreshToken = ''}) {
    client?.close();
    if (url.isEmpty || anonKey.isEmpty || email.isEmpty) {
      client = null;
      _set(SyncState.off);
      return;
    }
    client = SupabaseRest(url, anonKey, refreshToken: refreshToken.isEmpty ? null : refreshToken);
    this.email = email;
    this.password = password;
    _set(SyncState.idle);
    _periodic?.cancel();
    _periodic = Timer.periodic(const Duration(minutes: 2), (_) => syncNow());
  }

  /// Called after local changes; batches writes.
  void poke() {
    if (client == null) return;
    _debounce?.cancel();
    _debounce = Timer(const Duration(seconds: 3), syncNow);
  }

  Future<bool> syncNow() async {
    final c = client;
    if (c == null || _running) return false;
    _running = true;
    _set(SyncState.syncing);
    try {
      await c.ensureSession(email, password);
      if (c.refreshToken != null) onToken?.call(c.refreshToken!);

      // 1. push
      final dirty = store.dirtyRecords();
      final sent = <String, int>{};
      for (var i = 0; i < dirty.length; i += 200) {
        final batch = dirty.sublist(i, i + 200 > dirty.length ? dirty.length : i + 200);
        await c.upsert([
          for (final r in batch)
            {'collection': r.collection, 'id': r.id, 'data': r.data, 'updated_ms': r.updatedMs, 'deleted': r.deleted},
        ]);
        for (final r in batch) {
          sent['${r.collection}/${r.id}'] = r.updatedMs;
        }
      }
      store.markClean(dirty, sent);

      // 2. pull (paged)
      final touched = <String>{};
      while (true) {
        final rows = await c.pullSince(store.lastPull);
        for (final row in rows) {
          final rec = Rec(
            collection: row['collection'] as String,
            id: row['id'] as String,
            data: Map<String, dynamic>.from(row['data'] as Map),
            updatedMs: (row['updated_ms'] as num).toInt(),
            deleted: row['deleted'] == true,
            dirty: false,
          );
          if (store.applyRemote(rec)) touched.add(rec.collection);
          store.lastPull = row['synced_at'] as String;
        }
        if (rows.length < 1000) break;
      }
      store.notifyRemoteApplied(touched);
      lastSync = DateTime.now();
      lastError = null;
      _set(SyncState.idle);
      return true;
    } catch (e) {
      lastError = e.toString();
      _set(SyncState.error);
      return false;
    } finally {
      _running = false;
    }
  }

  void _set(SyncState s) {
    state = s;
    _status.add(s);
  }

  void dispose() {
    _debounce?.cancel();
    _periodic?.cancel();
    client?.close();
  }
}
