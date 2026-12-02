/// Offline heuristic that turns a messy spoken transcript (EN / FR) into a
/// clean plan. Pure Dart — no Flutter import — so it can be unit-tested.
library;

import 'planner_models.dart';

const _listMark = '\u0002'; // line started with a bullet / number
const _firstMark = '\u0001'; // sentence started with "first / d'abord"

String _w(String alt) => "(?<![\\p{L}'])(?:$alt)(?![\\p{L}'])";
RegExp _re(String p, {bool ci = true}) => RegExp(p, caseSensitive: !ci, unicode: true);

final _fillers = <RegExp>[
  _re('${_w(r'um+|uh+|erm|hmm+|mmm+|euh+|heu+|hum+')}\\s*[,.]?'),
  _re('${_w('you know|i mean|you see|kind of|sort of|basically|literally|tu vois|tu sais|du coup|en fait|enfin bref|bref|voilà|voila|bah|hein|bon ben|ben')}\\s*,?'),
  _re(r'(?:(?<=^)|(?<=[,.!?]\s))\s*(?:like|genre|quoi|alors|so|well|okay|ok|right)\s*,'),
  _re(r',\s*(?:like|genre|quoi)\b(?=\s*[.!?,]|\s*$)'),
  _re(r',\s*(?:like|genre)\s+(?=\S)'),
];

final _connectors = _re(_w("and then|after that|afterwards|then|ensuite|après ça|apres ca|et puis|et après|puis|also|aussi|next step|prochaine étape"));

final _leadIns = _re(
    "^(?:(?:and|et|but|mais|so|alors|also|aussi|well|ok|okay|alright|donc|puis|then|and then|et puis)\\b[,\\s]*|"
    "(?:i'll|i will|i'm going to|i am going to|i need to|i have to|i've got to|i should|i must|i want to|i'd like to|i would like to|we need to|we should|we have to|we must|let's|need to|have to|should|must|will|"
    "je dois|je vais|je voudrais|je veux|j'aimerais|j'ai besoin de|j'ai envie de|on doit|on va|nous devons|il faut que je|il faut|faut|il va falloir|je peux|je pense que je dois)\\s+)+");

final _ordFirst = _re(r"^(?:first(?:ly)?|d'abord|premièrement|premierement|en premier|tout d'abord)\b[,:]?\s*");
final _ordOther = _re(r"^(?:second(?:ly)?|third(?:ly)?|fourth|finally|lastly|last|deuxièmement|troisièmement|quatrièmement|enfin|pour finir|finalement|en dernier)\b[,:]?\s*");

const _verbs = [
  // EN
  'call', 'email', 'mail', 'send', 'write', 'read', 'review', 'design', 'build', 'develop', 'create', 'make', 'finish', 'prepare', 'plan', 'buy', 'book', 'schedule',
  'learn', 'study', 'practice', 'practise', 'fix', 'test', 'deploy', 'setup', 'set', 'install', 'research', 'find', 'check', 'update', 'clean', 'organi', 'memori', 'watch',
  'submit', 'draft', 'register', 'pay', 'talk', 'meet', 'contact', 'ask', 'implement', 'add', 'start', 'finali', 'complete', 'run', 'train', 'go', 'do', 'revise', 'code',
  'launch', 'publish', 'record', 'edit', 'upload', 'download', 'apply', 'follow', 'ship', 'refactor', 'migrate', 'configure', 'sketch', 'outline', 'list', 'choose', 'pick',
  // FR
  'appel', 'envoy', 'écri', 'ecri', 'lis', 'relis', 'relir', 'révis', 'revis', 'conce', 'cré', 'cree', 'constru', 'développ', 'develop', 'fini', 'termin', 'prépar', 'prepar',
  'planifi', 'ach', 'réserv', 'reserv', 'apprend', 'étudi', 'etudi', 'pratiqu', 'corrig', 'testâ', 'déploy', 'deploy', 'install', 'cherch', 'trouv', 'vérifi', 'verifi',
  'mets', 'mettre', 'nettoy', 'organis', 'mémori', 'memori', 'regard', 'soumet', 'rédig', 'redig', 'inscri', 'pay', 'parl', 'rencontr', 'contact', 'demand', 'implémen',
  'implemen', 'ajout', 'commenc', 'finalis', 'complét', 'complet', 'fais', 'faire', 'cour', 'entraîn', 'entrain', 'lanc', 'publi', 'enregistr', 'télécharg', 'postul',
  'suivre', 'suiv', 'configur', 'choisi', 'définir', 'defini', 'rang', 'trier', 'tri',
];

const _stop = {
  'the', 'and', 'for', 'with', 'that', 'this', 'les', 'des', 'une', 'pour', 'avec', 'dans', 'sur', 'que', 'qui', 'est', 'are', 'was', 'from', 'have', 'has', 'will', 'you', 'not',
};

const _heavy = ['build', 'develop', 'implement', 'code', 'refactor', 'migrate', 'construi', 'développ', 'developp', 'implémen', 'coder', 'programm'];
const _medium = ['write', 'design', 'create', 'prepare', 'plan', 'draft', 'record', 'study', 'learn', 'practice', 'rédig', 'redig', 'concev', 'conçoi', 'créer', 'creer', 'écrire', 'ecrire', 'prépar', 'prepar', 'apprend', 'étudi', 'etudi', 'planifi'];
const _short = ['quick', 'call', 'email', 'mail', 'text', 'message', 'ping', 'remind', 'book', 'pay', 'appel', 'envoy', 'rappel', 'réserv', 'reserv', 'payer', 'rapide', 'vite'];
const _read = ['read', 'review', 'check', 'watch', 'lire', 'relire', 'relis', 'lis ', 'vérifi', 'verifi', 'regard', 'revoir', 'revue'];

const _numWords = {
  'one': 1, 'two': 2, 'three': 3, 'four': 4, 'five': 5, 'six': 6, 'seven': 7, 'eight': 8, 'nine': 9, 'ten': 10, 'twelve': 12,
  'un': 1, 'une': 1, 'deux': 2, 'trois': 3, 'quatre': 4, 'cinq': 5, 'sept': 7, 'huit': 8, 'neuf': 9, 'dix': 10, 'douze': 12,
};

/// Main entry point: messy transcript → structured plan (source = 'local').
/// A transcript that describes phases ("the first phase is…, the second phase…")
/// becomes one task per phase, with its steps as subtasks, each phase after the previous one.
VoicePlan localOrganize(String input) {
  final phased = _phasePlan(input);
  if (phased != null) return phased;
  return _flatPlan(input);
}

const _ordinals = r"first|second|third|fourth|fifth|sixth|seventh|next|last|final|1st|2nd|3rd|4th|5th|6th|"
    r"premi[eè]re?|deuxi[eè]me|seconde?|troisi[eè]me|quatri[eè]me|cinqui[eè]me|sixi[eè]me|derni[eè]re?|prochaine";
final _phaseRe = _re("(?:(?:the|a|la|le|une|ma|my)\\s+)?(?:(?:$_ordinals)\\s+(?:phase|step|stage|part|[ée]tape|partie)|(?:phase|step|stage|[ée]tape|partie)\\s+(?:\\d+|one|two|three|four|five|un|une|deux|trois|quatre|cinq))(?![\\p{L}])");
final _consistsRe = _re(r"\b(?:it\s+consists?\s+(?:of|in)|consists?\s+(?:of|in)|consisting\s+of|which\s+(?:is|are|includes?)|includes?|including|with\s+the\s+tasks?|the\s+tasks?\s+(?:are|is)|(?:qui|elle|il)\s+consiste\s+(?:à|a|en)|consiste\s+(?:à|a|en)|comprend|avec\s+les\s+t[âa]ches|les\s+t[âa]ches\s+sont)(?![\p{L}])\s*:?|:");
final _stepSplit = _re(r"\s*(?:[,;]|\band then\b|\bthen\b|\bafter that\b|\band\b|\bet puis\b|\bpuis\b|\bensuite\b|\baprès\b|\bet\b)\s*");
final _stepLead = _re(r"^(?:first(?:ly)?|then|after that|finally|lastly|d'abord|ensuite|puis|enfin|pour finir|to|de|d'|of|is|est|are|sont|will be|sera)\b\s*");

VoicePlan? _phasePlan(String input) {
  final text = input.replaceAll('\r', ' ').replaceAll('\n', ' ');
  final marks = _phaseRe.allMatches(text).toList();
  if (marks.length < 2) return null;
  final intro = text.substring(0, marks.first.start).trim();
  final head = intro.isEmpty ? null : _flatPlan(intro);
  final tasks = <PlanTask>[];
  for (var i = 0; i < marks.length; i++) {
    var seg = text.substring(marks[i].end, i + 1 < marks.length ? marks[i + 1].start : text.length);
    for (final f in _fillers) {
      seg = seg.replaceAll(f, ' ');
    }
    seg = seg.replaceAll(RegExp(r'\s+'), ' ').trim();
    seg = seg.replaceFirst(_re(r"^(?:[:,.\-–]\s*)*(?:is|will be|est|sera|c'est|it's|it is)?\s*[:,]?\s*"), '');
    String title;
    String body;
    final cm = _consistsRe.firstMatch(seg);
    if (cm != null) {
      title = seg.substring(0, cm.start);
      body = seg.substring(cm.end);
    } else {
      final cut = seg.indexOf(RegExp(r'[,.]'));
      title = cut < 0 ? seg : seg.substring(0, cut);
      body = cut < 0 ? '' : seg.substring(cut + 1);
    }
    title = _cleanStep(title.replaceFirst(_re(r"^(?:to|de|d'|of)\s+"), ''));
    final steps = <String>[];
    for (final raw in body.split(RegExp(r'[.!?]+(?=\s|$)')).expand((s) => s.split(_stepSplit))) {
      final s = _cleanStep(raw);
      if (s.length > 1 && !steps.any((x) => x.toLowerCase() == s.toLowerCase())) steps.add(s);
    }
    if (title.isEmpty) title = steps.isNotEmpty ? steps.removeAt(0) : 'Phase ${i + 1}';
    tasks.add(PlanTask(
      title: title.length > 80 ? title.substring(0, 80).trim() : title,
      subtasks: steps,
      estimateMin: (steps.length * 15).clamp(30, 480),
      afterPrevious: i > 0,
      priority: i == 0 ? 2 : 1,
    ));
  }
  final end = _detectEnd(input);
  if (end != null && end > 0) {
    for (var i = 0; i < tasks.length; i++) {
      tasks[i].dayOffset = (end * i / tasks.length).floor();
    }
  }
  var name = head?.projectName ?? '';
  if (name.isEmpty || name == 'Project') name = tasks.first.title;
  return VoicePlan(
    projectName: name,
    summary: head?.summary ?? '',
    kind: _detectKind(input),
    endInDays: end,
    cleanTranscript: input.trim(),
    tasks: tasks,
    milestones: [for (var i = 0; i < tasks.length; i++) PlanMilestone(title: tasks[i].title, dayOffset: tasks[i].dayOffset)],
    source: 'local',
  );
}

String _cleanStep(String s) {
  var r = s.replaceAll(RegExp(r'\s+'), ' ').trim();
  var prev = '';
  while (prev != r) {
    prev = r;
    r = r.replaceFirst(_stepLead, '').replaceFirst(_leadIns, '').replaceFirst(RegExp(r'^[,;:.\-–\s]+'), '').trim();
  }
  r = r.replaceFirst(RegExp(r'[,;:.\s]+$'), '');
  return _cap(r);
}

VoicePlan _flatPlan(String input) {
  var text = input.replaceAll('\r', '');
  // list markers per line
  final lines = text.split('\n').map((l) {
    final m = RegExp(r'^\s*(?:[-*•–]|\d+[.)])\s+').firstMatch(l);
    return m == null ? l.trim() : '$_listMark${l.substring(m.end).trim()}';
  }).where((l) => l.isNotEmpty && l != _listMark);
  text = lines.join('. ');

  for (final f in _fillers) {
    text = text.replaceAll(f, ' ');
  }
  text = text.replaceAll(RegExp(r'\s+'), ' ');
  // repeated words ("donc donc", "the the")
  text = text.replaceAllMapped(_re(r"(?<![\p{L}'])([\p{L}']+)(?:\s+\1(?![\p{L}']))+"), (m) => m[1]!);
  text = text.replaceAll(_connectors, '. ');

  // split into sentences
  final raw = text.split(RegExp(r'[.!?;]+(?=\s|$)')).map(_tidy).where((s) => s.length > 2).toList();

  // dedupe near-identical sentences
  final kept = <String>[];
  final keptTok = <Set<String>>[];
  for (final s in raw) {
    final tok = _tokens(s);
    var dup = -1;
    for (var i = 0; i < kept.length; i++) {
      if (_jaccard(tok, keptTok[i]) >= 0.7) {
        dup = i;
        break;
      }
    }
    if (dup < 0) {
      kept.add(s);
      keptTok.add(tok);
    } else if (s.length > kept[dup].length) {
      kept[dup] = s;
      keptTok[dup] = tok;
    }
  }

  final clean = kept.map((s) => _cap(s.replaceFirstMapped(_wantRe, (m) => m[0]!.replaceAll(',', '')).replaceAll(_listMark, '').replaceAll(_firstMark, '').trim())).where((s) => s.isNotEmpty).map((s) => _endDot(s)).toList();

  // ── project detection ──
  final plain = [for (final s in kept) s.replaceAll(_listMark, '').replaceAll(_firstMark, '').trim()];
  String? name;
  var goalIdx = -1;
  final nameRe = _re(r'''(?:\bmy\s+|\bmon\s+|\bma\s+|\ba\s+|\bun\s+|\bthe\s+)?\b(?:project|projet)\s+(?:called|named|appelé|nommé|intitulé|:)?\s*["“«]?([^.,;!?\n"”»]{2,60})''');
  for (var i = 0; i < plain.length && name == null; i++) {
    final m = nameRe.firstMatch(plain[i]);
    if (m != null) {
      final cand = _cutName(m[1]!);
      if (cand.isNotEmpty) {
        name = cand;
        if (_wantRe.hasMatch(plain[i])) goalIdx = i;
      }
    }
  }
  if (name == null) {
    for (var i = 0; i < plain.length; i++) {
      final m = _wantRe.firstMatch(plain[i]);
      if (m != null) {
        final cand = _cutName(plain[i].substring(m.end));
        if (cand.isNotEmpty) {
          name = cand;
          goalIdx = i;
          break;
        }
      }
    }
  }
  if (name == null && plain.isNotEmpty) {
    name = _cutName(plain.first.replaceFirst(_leadIns, ''), words: 4);
  }
  name = _cap((name ?? '').trim());
  if (name.length > 40) name = name.substring(0, 40).trim();

  // tail after the first comma of the goal sentence becomes its own sentence
  final taskSrc = <String>[];
  var summary = '';
  for (var i = 0; i < kept.length; i++) {
    if (i == goalIdx) {
      final s = plain[i].replaceFirstMapped(_wantRe, (m) => m[0]!.replaceAll(',', ''));
      final c = s.indexOf(',');
      if (c > 0 && s.substring(c + 1).trim().split(' ').length >= 3) {
        summary = _endDot(_cap(s.substring(0, c).trim()));
        taskSrc.add(s.substring(c + 1).trim());
      } else {
        summary = _endDot(_cap(s));
      }
    } else {
      taskSrc.add(kept[i]);
    }
  }
  if (summary.isEmpty && clean.isNotEmpty) summary = clean.first;

  // ── tasks ──
  var tasks = <PlanTask>[];
  var counter = 0;
  final clauseSplit = <String>[];
  for (final src in taskSrc) {
    clauseSplit.addAll(_splitClauses(src));
  }
  final deadlineRe = _re(r"^(?:d'ici|d’ici|dans|within|in the next|by the end|for the next|pendant|en)\s+(?:\d|un|une|deux|trois|the|la|fin|les)");
  for (final src in clauseSplit) {
    if (deadlineRe.hasMatch(src.replaceAll(_listMark, '').trim())) continue;
    final forced = src.startsWith(_listMark);
    var s = src.replaceAll(_listMark, '').trim();
    var urgent = false;
    if (_ordFirst.hasMatch(s) || src.contains(_firstMark)) {
      urgent = true;
      s = s.replaceFirst(_ordFirst, '');
    }
    s = s.replaceFirst(_ordOther, '').replaceAll(_firstMark, '').trim();
    final parts = _enumerate(s);
    for (final part in parts) {
      final p = part.trim();
      if (p.isEmpty) continue;
      if (!forced && parts.length == 1 && !_looksLikeTask(p)) continue;
      final t = _buildTask(p, urgent: urgent);
      if (t == null) continue;
      if (t.recurrence != 'none') {
        t.dayOffset = 0;
      } else if (t.dayOffset < 0) {
        t.dayOffset = counter++;
      }
      tasks.add(t);
    }
  }
  if (tasks.isEmpty) {
    // fallback: every non-goal sentence, else the goal itself
    for (final s in taskSrc) {
      final t = _buildTask(s.replaceAll(_listMark, ''), urgent: false);
      if (t != null) {
        if (t.dayOffset < 0) t.dayOffset = counter++;
        tasks.add(t);
      }
    }
  }
  if (tasks.isEmpty && summary.isNotEmpty) {
    final t = _buildTask(summary, urgent: false);
    if (t != null) {
      t.dayOffset = 0;
      tasks.add(t);
    }
  }
  tasks = _dedupeTasks(tasks);

  // ── end date / milestones ──
  final endInDays = _detectEnd(input);
  final milestones = <PlanMilestone>[];
  final msRe = _re(r'(?:milestone|jalon|launch|release|ship|deliver|livraison|lancement|publier|publish|deadline|go live|mise en prod)');
  for (final t in tasks) {
    if (msRe.hasMatch(t.title) && milestones.length < 4) milestones.add(PlanMilestone(title: t.title, dayOffset: t.dayOffset));
  }

  return VoicePlan(
    projectName: name.isEmpty ? 'Project' : name,
    summary: summary,
    kind: _detectKind(input),
    endInDays: endInDays,
    cleanTranscript: clean.join(' '),
    tasks: tasks,
    milestones: milestones,
    source: 'local',
  );
}

// ───────────────────────── helpers ─────────────────────────

final _wantRe = _re(
    r"(?:^|\b)(?:i want to|i'd like to|i would like to|i'm going to|i am going to|i wanna|i plan to|i need to|je veux|je voudrais|j'aimerais|j'ai envie de|je compte|je vais|on veut|we want to|we're going to)(?:\s*,)?\s+");

final _verbAlt = _verbs.map(RegExp.escape).join('|');

/// "read the docs every day, and call Sam" → two clauses.
List<String> _splitClauses(String s) {
  final re = _re('\\s*,?\\s+(?:and|et)\\s+(?=(?:$_verbAlt))');
  final out = <String>[];
  var rest = s;
  while (true) {
    final m = re.firstMatch(rest);
    if (m == null) break;
    final before = rest.substring(0, m.start).trim();
    final after = rest.substring(m.end).trim();
    final commaForm = rest.substring(m.start, m.end).contains(',');
    if (before.split(' ').length >= (commaForm ? 3 : 4) && after.split(' ').length >= 2 && !_hasEnumTail(before)) {
      out.add(before);
      rest = after;
    } else {
      break;
    }
  }
  out.add(rest);
  return out;
}

bool _hasEnumTail(String s) => s.contains(',') && !_re(r'\b(?:every|each|chaque|daily|tomorrow|demain)\b').hasMatch(s);

String _tidy(String s) {
  var r = s.replaceAll(RegExp(r'\s+'), ' ').trim();
  r = r.replaceAll(RegExp(r'\s+([,.!?;:])'), r'$1');
  r = r.replaceAll(RegExp(r',(\s*,)+'), ',');
  r = r.replaceFirst(RegExp(r'^[,;:\s]+'), '');
  r = r.replaceFirst(RegExp(r'[,;:\s]+$'), '');
  // leading conjunctions left over after splitting
  var prev = '';
  while (prev != r) {
    prev = r;
    r = r.replaceFirst(_re("^(?:and|et|but|mais|so|alors|then|donc|well)\\b[,\\s]*"), '');
    // keep markers but drop pure-conjunction leftovers
  }
  return r.trim();
}

String _cap(String s) {
  final t = s.trim();
  if (t.isEmpty) return t;
  return t[0].toUpperCase() + t.substring(1);
}

String _endDot(String s) {
  final t = s.trim();
  if (t.isEmpty) return t;
  return RegExp(r'[.!?]$').hasMatch(t) ? t : '$t.';
}

Set<String> _tokens(String s) => {
      for (final w in s.toLowerCase().replaceAll(_listMark, '').replaceAll(_firstMark, '').split(RegExp(r"[^\p{L}\p{N}']+", unicode: true)))
        if (w.length >= 3 && !_stop.contains(w)) w
    };

double _jaccard(Set<String> a, Set<String> b) {
  if (a.isEmpty || b.isEmpty) return 0;
  final inter = a.intersection(b).length;
  return inter / (a.length + b.length - inter);
}

String _cutName(String s, {int words = 5}) {
  var r = s.trim();
  r = r.replaceFirst(_re(r'^(?:to|de|d\x27|d’|à|a|the|le|la|les|un|une|a|an)\s+'), '');
  final stop = _re(_w("that|which|where|because|so that|so|and|but|qui|que|où|pour|parce|car|avec|et|mais|with|for|in order|in|dans|by|d'ici|before|avant|within|over|this|cette|ce|every|chaque|each|tous|toutes|from|by the"));
  final m = stop.firstMatch(r);
  if (m != null && m.start > 0) r = r.substring(0, m.start);
  r = r.split(RegExp(r'[,:;]')).first.trim();
  final parts = r.split(' ').where((e) => e.isNotEmpty).toList();
  if (parts.length > words) r = parts.take(words).join(' ');
  return r.replaceAll(RegExp(r'''["“”«»]'''), '').trim();
}

bool _hasVerb(String s) {
  final toks = s.toLowerCase().split(RegExp(r"[^\p{L}']+", unicode: true)).where((e) => e.isNotEmpty).take(6);
  for (final tk in toks) {
    for (final v in _verbs) {
      if (v.length <= 3 ? tk == v : tk.startsWith(v)) return true;
    }
  }
  return false;
}

bool _looksLikeTask(String s) => _hasVerb(s) || s.split(' ').length <= 5;

/// "A, B and C" → [A, B, C] when it clearly is an enumeration.
List<String> _enumerate(String s) {
  var body = s;
  var marked = false;
  final marker = _re(r"(?:\btasks?\s*(?:are|is|will be|:)|\bles tâches\s*(?:sont|:)|\bla tâche\s*(?:est|:)|\bto[- ]?do\s*:|\bà faire\s*:|\bsteps?\s*(?:are|is|:)|\bles étapes\s*(?:sont|:)|\bliste\s*:|\blist\s*:)\s*");
  final mm = marker.firstMatch(body);
  if (mm != null) {
    body = body.substring(mm.end);
    marked = true;
  }
  final sep = _re(r"\s*(?:,|\band\b|\bet\b|\bplus\b)\s*");
  final pieces = body.split(sep).map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
  if (pieces.length < 2) return [body];
  if (!marked) {
    if (pieces.length < 3) return [body];
    if (pieces.any((p) => p.split(' ').length > 8)) return [body];
    if (!_re(r',?\s+(?:and|et)\s+[^,]+$').hasMatch(body)) return [body];
    final tk = pieces.map(_tokens).toList();
    for (var i = 0; i < tk.length; i++) {
      for (var j = i + 1; j < tk.length; j++) {
        if (_jaccard(tk[i], tk[j]) >= 0.4) return [body];
      }
    }
  }
  return pieces;
}

PlanTask? _buildTask(String sentence, {required bool urgent}) {
  var s = sentence.trim();
  if (s.isEmpty) return null;
  final low = s.toLowerCase();

  // recurrence
  var rec = 'none';
  final recDaily = _re(r"(?:every\s?day|each day|daily|everyday|chaque jour|tous les jours|quotidien(?:ne)?(?:ment)?|chaque matin|chaque soir|every morning|every evening|every night)");
  final recWeekdays = _re(r"(?:every weekday|weekdays|jours ouvr\w+|du lundi au vendredi)");
  final recWeekly = _re(r"(?:every week|each week|weekly|chaque semaine|toutes les semaines|hebdo\w*|every (?:monday|tuesday|wednesday|thursday|friday|saturday|sunday)|chaque (?:lundi|mardi|mercredi|jeudi|vendredi|samedi|dimanche)|tous les (?:lundis|mardis|mercredis|jeudis|vendredis|samedis|dimanches))");
  RegExp? used;
  if (recWeekdays.hasMatch(low)) {
    rec = 'weekdays';
    used = recWeekdays;
  } else if (recDaily.hasMatch(low)) {
    rec = 'daily';
    used = recDaily;
  } else if (recWeekly.hasMatch(low)) {
    rec = 'weekly';
    used = recWeekly;
  }
  if (used != null) s = s.replaceAll(used, ' ');

  // explicit day offset
  var offset = -1;
  final inDays = _re(r"(?:\bin|\bdans)\s+(\d+|one|two|three|four|five|six|seven|un|une|deux|trois|quatre|cinq|six|sept)\s+(days?|jours?|weeks?|semaines?)\b");
  final im = inDays.firstMatch(s);
  if (im != null) {
    final n = int.tryParse(im[1]!) ?? _numWords[im[1]!.toLowerCase()] ?? 1;
    final unit = im[2]!.toLowerCase();
    offset = unit.startsWith('w') || unit.startsWith('s') ? n * 7 : n;
    s = s.replaceFirst(im[0]!, ' ');
  } else if (_re(_w("tomorrow|demain")).hasMatch(s)) {
    offset = 1;
    s = s.replaceAll(_re(_w("tomorrow|demain")), ' ');
  } else if (_re(_w("today|aujourd'hui|aujourd’hui|ce jour|tonight|ce soir")).hasMatch(s)) {
    offset = 0;
    s = s.replaceAll(_re(_w("today|aujourd'hui|aujourd’hui|ce jour|tonight|ce soir")), ' ');
  } else if (_re(_w("next week|la semaine prochaine|semaine prochaine")).hasMatch(s)) {
    offset = 7;
    s = s.replaceAll(_re(_w("next week|la semaine prochaine|semaine prochaine")), ' ');
  }

  // priority
  var prio = 1;
  if (urgent || _re(_w("important|urgent|urgently|asap|priority|priorité|priorite|prioritaire|critical|crucial|must|obligatoire|absolument")).hasMatch(low)) prio = 2;
  if (_re(_w("maybe|optional|nice to have|if i have time|peut-être|peut etre|si j'ai le temps|éventuellement|one day")).hasMatch(low)) prio = 0;

  // estimate
  var est = 45;
  final hm = _re(r"(\d+(?:[.,]\d+)?)\s*(?:h|hours?|heures?)\b").firstMatch(low);
  final mn = _re(r"(\d+)\s*(?:min|mins|minutes?)\b").firstMatch(low);
  if (mn != null) {
    est = int.parse(mn[1]!);
  } else if (hm != null) {
    est = (double.parse(hm[1]!.replaceAll(',', '.')) * 60).round();
  } else if (_re(_w("an hour|une heure|one hour|1 hour")).hasMatch(low)) {
    est = 60;
  } else if (_re(_w("half an hour|une demi-heure|demi-heure")).hasMatch(low)) {
    est = 30;
  } else if (_containsAny(low, _heavy)) {
    est = 120;
  } else if (_containsAny(low, _medium)) {
    est = 90;
  } else if (_containsAny(low, _short)) {
    est = 15;
  } else if (_containsAny(low, _read)) {
    est = 30;
  }
  est = est.clamp(5, 480);

  // title
  var title = s.replaceFirst(_ordFirst, '').replaceFirst(_ordOther, '').replaceFirst(_leadIns, '').trim();
  title = title.replaceAll(RegExp(r'\s+'), ' ').replaceAll(RegExp(r'\s+([,.!?;:])'), r'$1').replaceFirst(RegExp(r'^[,;:\s\-]+'), '').replaceFirst(RegExp(r'[,;:\s]+$'), '');
  title = title.replaceFirst(_re(r'^(?:to|de|d\x27|d’)\s+'), '');
  title = title.replaceFirst(RegExp(r'\s*(?:every|each|chaque|par)\s*$', caseSensitive: false), '');
  if (title.length < 2) return null;
  var notes = '';
  if (title.length > 80) {
    final cut = title.substring(0, 80);
    final sp = cut.lastIndexOf(' ');
    final short = sp > 40 ? cut.substring(0, sp) : cut;
    notes = _endDot(_cap(title));
    title = short;
  }
  return PlanTask(title: _cap(title), notes: notes, estimateMin: est, dayOffset: offset, priority: prio, recurrence: rec);
}

bool _containsAny(String s, List<String> keys) {
  for (final k in keys) {
    if (s.contains(k)) return true;
  }
  return false;
}

List<PlanTask> _dedupeTasks(List<PlanTask> list) {
  final out = <PlanTask>[];
  final toks = <Set<String>>[];
  for (final t in list) {
    final tk = _tokens(t.title);
    var dup = false;
    for (final o in toks) {
      if (_jaccard(tk, o) >= 0.7) {
        dup = true;
        break;
      }
    }
    if (!dup) {
      out.add(t);
      toks.add(tk);
    }
  }
  return out;
}

int? _detectEnd(String text) {
  final low = text.toLowerCase();
  final re = _re(r"(?:\bin|\bwithin|\bover|\bfor|\bd'ici|\bdans|\bsous|\bpendant|\bd’ici)\s+(?:the next\s+|les\s+|about\s+|environ\s+)?(\d+|one|two|three|four|five|six|seven|eight|nine|ten|twelve|un|une|deux|trois|quatre|cinq|sept|huit|neuf|dix|douze)\s+(days?|weeks?|months?|jours?|semaines?|mois)\b");
  for (final m in re.allMatches(low)) {
    final n = int.tryParse(m[1]!) ?? _numWords[m[1]!] ?? 0;
    if (n <= 0) continue;
    final u = m[2]!;
    if (u.startsWith('d') || u.startsWith('j')) return n;
    if (u.startsWith('w') || u.startsWith('s')) return n * 7;
    return n * 30;
  }
  if (_re(_w("by the end of the month|end of the month|fin du mois|d'ici la fin du mois")).hasMatch(low)) {
    final now = DateTime.now();
    return DateTime(now.year, now.month + 1, 0).difference(DateTime(now.year, now.month, now.day)).inDays;
  }
  if (_re(_w("next week|la semaine prochaine|semaine prochaine|by next week")).hasMatch(low)) return 7;
  return null;
}

String _detectKind(String text) {
  final low = text.toLowerCase();
  final table = <String, List<String>>{
    'faith': ['quran', 'coran', 'prayer', 'prière', 'priere', 'surah', 'sourate', 'salat', 'dua', 'hifz', 'dhikr', 'mosque', 'mosquée', 'islam'],
    'fitness': ['gym', 'workout', 'running', 'muscle', 'pull-up', 'pullup', 'training', 'sport', 'entraînement', 'entrainement', 'musculation', 'course à pied', 'push-up', 'cardio', 'diet', 'régime'],
    'work': ['client', 'interview', 'entretien', 'meeting', 'réunion', 'reunion', 'boss', 'manager', 'employer', 'company', 'entreprise', 'deliverable', 'sprint', 'office', 'bureau', 'cv ', ' cv', 'job'],
    'side': ['startup', 'side project', 'saas', 'freelance', 'business', 'app ', ' app', 'launch', 'lancement', 'mvp', 'produit', 'product'],
    'learning': ['learn', 'study', 'course', 'exam', 'book', 'apprendre', 'étudier', 'etudier', 'formation', 'cours', 'révision', 'revision', 'certification', 'tutorial', 'cours', 'flutter', 'python'],
  };
  var best = 'personal';
  var bestScore = 0;
  table.forEach((k, words) {
    var s = 0;
    for (final w in words) {
      if (low.contains(w)) s++;
    }
    if (s > bestScore) {
      best = k;
      bestScore = s;
    }
  });
  return best;
}
