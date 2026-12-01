import 'dart:convert';
import 'dart:io';

/// Minimal Supabase client over REST (GoTrue + PostgREST + Functions) using
/// dart:io only. Single-user app: we sign in with email/password once and keep
/// the refresh token in secure storage.
class SupabaseRest {
  final String url; // https://xxxx.supabase.co
  final String anonKey;
  String? accessToken;
  String? refreshToken;
  DateTime _expiresAt = DateTime.fromMillisecondsSinceEpoch(0);
  final HttpClient _http = HttpClient()..connectionTimeout = const Duration(seconds: 12);

  SupabaseRest(String url, this.anonKey, {this.refreshToken}) : url = url.endsWith('/') ? url.substring(0, url.length - 1) : url;

  bool get isSignedIn => accessToken != null && DateTime.now().isBefore(_expiresAt);

  Future<(int, dynamic)> _send(String method, String path, {Object? body, Map<String, String>? headers, bool auth = true}) async {
    final req = await _http.openUrl(method, Uri.parse('$url$path'));
    req.headers.set('apikey', anonKey);
    req.headers.set('Authorization', 'Bearer ${auth && accessToken != null ? accessToken : anonKey}');
    req.headers.contentType = ContentType.json;
    headers?.forEach(req.headers.set);
    if (body != null) req.add(utf8.encode(jsonEncode(body)));
    final res = await req.close().timeout(const Duration(seconds: 30));
    final text = await res.transform(utf8.decoder).join();
    dynamic parsed;
    try {
      parsed = text.isEmpty ? null : jsonDecode(text);
    } catch (_) {
      parsed = text;
    }
    return (res.statusCode, parsed);
  }

  void _takeSession(Map<String, dynamic> j) {
    accessToken = j['access_token'] as String?;
    refreshToken = j['refresh_token'] as String?;
    final exp = (j['expires_in'] as num?)?.toInt() ?? 3600;
    _expiresAt = DateTime.now().add(Duration(seconds: exp - 60));
  }

  Future<void> signIn(String email, String password) async {
    final (code, j) = await _send('POST', '/auth/v1/token?grant_type=password', body: {'email': email, 'password': password}, auth: false);
    if (code != 200) throw SupabaseError('Sign-in failed ($code): ${_msg(j)}');
    _takeSession(Map<String, dynamic>.from(j as Map));
  }

  Future<bool> refresh() async {
    if (refreshToken == null || refreshToken!.isEmpty) return false;
    final (code, j) = await _send('POST', '/auth/v1/token?grant_type=refresh_token', body: {'refresh_token': refreshToken}, auth: false);
    if (code != 200) return false;
    _takeSession(Map<String, dynamic>.from(j as Map));
    return true;
  }

  /// Ensures a valid session using refresh token, else password.
  Future<void> ensureSession(String email, String password) async {
    if (isSignedIn) return;
    if (await refresh()) return;
    if (password.isEmpty) throw SupabaseError('Not signed in — enter your Supabase password in Account › Sync.');
    await signIn(email, password);
  }

  /// Upsert rows into `records`.
  Future<void> upsert(List<Map<String, dynamic>> rows) async {
    if (rows.isEmpty) return;
    final (code, j) = await _send('POST', '/rest/v1/records?on_conflict=collection,id',
        body: rows, headers: {'Prefer': 'resolution=merge-duplicates,return=minimal'});
    if (code >= 300) throw SupabaseError('Push failed ($code): ${_msg(j)}');
  }

  /// Rows changed on the server after [since] (server `synced_at` cursor).
  Future<List<Map<String, dynamic>>> pullSince(String since, {int limit = 1000}) async {
    final filter = since.isEmpty ? '' : '&synced_at=gt.${Uri.encodeComponent(since)}';
    final (code, j) = await _send('GET', '/rest/v1/records?select=collection,id,data,updated_ms,deleted,synced_at$filter&order=synced_at.asc&limit=$limit');
    if (code >= 300) throw SupabaseError('Pull failed ($code): ${_msg(j)}');
    return (j as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  /// Calls an Edge Function (e.g. 'voice-plan').
  Future<dynamic> invoke(String fn, Map<String, dynamic> body) async {
    final (code, j) = await _send('POST', '/functions/v1/$fn', body: body);
    if (code >= 300) throw SupabaseError('Function $fn failed ($code): ${_msg(j)}');
    return j;
  }

  static String _msg(dynamic j) {
    if (j is Map) return '${j['msg'] ?? j['message'] ?? j['error_description'] ?? j['error'] ?? j}';
    return '$j';
  }

  void close() => _http.close(force: true);
}

class SupabaseError implements Exception {
  final String message;
  SupabaseError(this.message);
  @override
  String toString() => message;
}
