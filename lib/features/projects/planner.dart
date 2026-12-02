import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../../ui/kit/kit.dart';
import 'planner_local.dart';
import 'planner_models.dart';

export 'planner_local.dart' show localOrganize;
export 'planner_models.dart';

const _systemPrompt = '''You turn a messy spoken transcript (English and/or French, with filler words, repetitions and hesitations) into a clean, actionable plan.
Reply with ONLY one JSON object, no markdown, no commentary, exactly this shape:
{"project":{"name":str,"summary":str,"kind":"work|learning|fitness|faith|personal|side","endInDays":int|null},
"cleanTranscript":str,
"tasks":[{"title":str,"notes":str,"estimateMin":int,"dayOffset":int,"priority":0|1|2,"recurrence":"none|daily|weekdays|weekly","subtasks":[str],"afterPrevious":bool}],
"milestones":[{"title":str,"dayOffset":int}]}
Rules: remove fillers and repetitions; keep the speaker's language for all texts; cleanTranscript is the cleaned, punctuated text; project.name is short (max 5 words);
tasks are concrete, ordered, deduplicated, with realistic estimateMin (5-240) and dayOffset (days from today, 0 = today, spread about one task per day; recurring tasks use 0);
priority 2 only for urgent/important items; milestones mark key checkpoints (2-4 max); endInDays is the overall duration if mentioned or inferable, else null;
when the speaker describes phases/steps/stages ("the first phase is X, it consists of A, B, C"), make ONE task per phase titled X with subtasks [A, B, C] in order, afterPrevious true for every phase but the first, and never drop the first phase.''';

/// Transcript → structured plan. Tries the Supabase Edge Function, then a
/// direct LLM call, then falls back to the offline heuristic.
Future<VoicePlan> organizeTranscript(AppState app, String transcript, {String? projectId}) async {
  final text = transcript.trim();
  final existing = app.projects.byId(projectId)?.name;
  final mode = app.secrets.aiMode;
  try {
    if (mode == 'edge' && app.sync.client != null) {
      final client = app.sync.client!;
      await client.ensureSession(app.secrets.supabaseEmail, app.secrets.supabasePassword);
      final res = await client.invoke('voice-plan', {
        'transcript': text,
        'today': dayKey(today()),
        'lang': I18n.lang,
        'existingProject': existing,
      }).timeout(const Duration(seconds: 60));
      final plan = _fromAny(res);
      if (plan != null && plan.tasks.isNotEmpty) return plan;
    } else if (mode == 'direct' && app.secrets.aiKey.trim().isNotEmpty) {
      final out = await _direct(app, text, existing).timeout(const Duration(seconds: 70));
      final plan = _fromAny(out);
      if (plan != null && plan.tasks.isNotEmpty) return plan;
    }
  } catch (_) {
    // fall through to the offline organizer
  }
  return localOrganize(text);
}

VoicePlan? _fromAny(dynamic res) {
  Map<String, dynamic>? m;
  if (res is Map) {
    m = Map<String, dynamic>.from(res);
  } else if (res is String) {
    m = _extractJson(res);
  }
  if (m == null) return null;
  if (m['project'] == null && m['plan'] is Map) m = Map<String, dynamic>.from(m['plan'] as Map);
  if (m['project'] == null && m['tasks'] == null) return null;
  return VoicePlan.fromJson(m);
}

/// First '{' to last '}' (models like to wrap JSON in prose or fences).
Map<String, dynamic>? _extractJson(String s) {
  final a = s.indexOf('{'), b = s.lastIndexOf('}');
  if (a < 0 || b <= a) return null;
  try {
    final v = jsonDecode(s.substring(a, b + 1));
    return v is Map ? Map<String, dynamic>.from(v) : null;
  } catch (_) {
    return null;
  }
}

Future<String> _direct(AppState app, String transcript, String? existing) async {
  final sec = app.secrets;
  final user = 'Today: ${dayKey(today())}. UI language: ${I18n.lang}.'
      '${existing != null ? ' The tasks belong to the existing project "$existing".' : ''}\nTranscript:\n$transcript';
  final http = HttpClient()..connectionTimeout = const Duration(seconds: 15);
  try {
    final isOpenAi = sec.aiProvider == 'openai';
    final uri = Uri.parse(isOpenAi ? 'https://api.openai.com/v1/chat/completions' : 'https://api.anthropic.com/v1/messages');
    final req = await http.postUrl(uri);
    req.headers.contentType = ContentType.json;
    Map<String, dynamic> body;
    if (isOpenAi) {
      req.headers.set('Authorization', 'Bearer ${sec.aiKey.trim()}');
      body = {
        'model': sec.aiModel.trim().isEmpty ? 'gpt-4o-mini' : sec.aiModel.trim(),
        'response_format': {'type': 'json_object'},
        'messages': [
          {'role': 'system', 'content': _systemPrompt},
          {'role': 'user', 'content': user},
        ],
      };
    } else {
      req.headers.set('x-api-key', sec.aiKey.trim());
      req.headers.set('anthropic-version', '2023-06-01');
      body = {
        'model': sec.aiModel.trim().isEmpty ? 'claude-haiku-5-5' : sec.aiModel.trim(),
        'max_tokens': 4000,
        'system': _systemPrompt,
        'messages': [
          {'role': 'user', 'content': user},
        ],
      };
    }
    req.add(utf8.encode(jsonEncode(body)));
    final res = await req.close();
    final raw = await res.transform(utf8.decoder).join();
    if (res.statusCode >= 300) throw HttpException('LLM ${res.statusCode}: $raw');
    final j = jsonDecode(raw) as Map<String, dynamic>;
    if (isOpenAi) return ((j['choices'] as List).first as Map)['message']['content'] as String;
    final parts = (j['content'] as List).whereType<Map>().map((e) => '${e['text'] ?? ''}').join();
    return parts;
  } finally {
    http.close(force: true);
  }
}
