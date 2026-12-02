/// Pure-Dart models of the voice planner (no Flutter import → unit-testable).
library;

class PlanTask {
  String title;
  String notes;
  int estimateMin;
  int dayOffset;
  int priority; // 0 low, 1 normal, 2 high
  String recurrence; // none | daily | weekdays | weekly
  List<String> subtasks; // steps inside this task (a phase)
  bool afterPrevious; // can only start once the previous task is done

  PlanTask({required this.title, this.notes = '', this.estimateMin = 45, this.dayOffset = 0, this.priority = 1, this.recurrence = 'none', List<String>? subtasks, this.afterPrevious = false})
      : subtasks = subtasks ?? [];

  factory PlanTask.fromJson(Map<String, dynamic> j) => PlanTask(
        title: _s(j['title']),
        notes: _s(j['notes']),
        estimateMin: _i(j['estimateMin'], 45),
        dayOffset: _i(j['dayOffset'], 0),
        priority: _i(j['priority'], 1).clamp(0, 2),
        recurrence: const ['none', 'daily', 'weekdays', 'weekly'].contains(j['recurrence']) ? j['recurrence'] as String : 'none',
        subtasks: j['subtasks'] is List ? [for (final s in j['subtasks'] as List) if ('$s'.trim().isNotEmpty) '$s'.trim()] : null,
        afterPrevious: j['afterPrevious'] == true,
      );

  Map<String, dynamic> toJson() => {'title': title, 'notes': notes, 'estimateMin': estimateMin, 'dayOffset': dayOffset, 'priority': priority, 'recurrence': recurrence, 'subtasks': subtasks, 'afterPrevious': afterPrevious};
}

class PlanMilestone {
  String title;
  int dayOffset;
  PlanMilestone({required this.title, this.dayOffset = 0});
  factory PlanMilestone.fromJson(Map<String, dynamic> j) => PlanMilestone(title: _s(j['title']), dayOffset: _i(j['dayOffset'], 0));
  Map<String, dynamic> toJson() => {'title': title, 'dayOffset': dayOffset};
}

class VoicePlan {
  String projectName;
  String summary;
  String kind; // work|learning|fitness|faith|personal|side
  int? endInDays;
  String cleanTranscript;
  List<PlanTask> tasks;
  List<PlanMilestone> milestones;

  /// 'ai' when produced by an LLM, 'local' for the offline heuristic.
  String source;

  VoicePlan({
    required this.projectName,
    this.summary = '',
    this.kind = 'personal',
    this.endInDays,
    this.cleanTranscript = '',
    List<PlanTask>? tasks,
    List<PlanMilestone>? milestones,
    this.source = 'ai',
  })  : tasks = tasks ?? [],
        milestones = milestones ?? [];

  /// Matches the JSON returned by the `voice-plan` Edge Function:
  /// {"project":{name,summary,kind,endInDays},"cleanTranscript","tasks":[…],"milestones":[…]}
  factory VoicePlan.fromJson(Map<String, dynamic> j, {String source = 'ai'}) {
    final p = j['project'] is Map ? Map<String, dynamic>.from(j['project'] as Map) : <String, dynamic>{};
    const kinds = ['work', 'learning', 'fitness', 'faith', 'personal', 'side'];
    final kind = kinds.contains(p['kind']) ? p['kind'] as String : 'personal';
    List<T> list<T>(Object? v, T Function(Map<String, dynamic>) f) =>
        v is List ? [for (final e in v) if (e is Map) f(Map<String, dynamic>.from(e))] : <T>[];
    return VoicePlan(
      projectName: _s(p['name']),
      summary: _s(p['summary']),
      kind: kind,
      endInDays: p['endInDays'] is num ? (p['endInDays'] as num).toInt() : null,
      cleanTranscript: _s(j['cleanTranscript']),
      tasks: list(j['tasks'], PlanTask.fromJson).where((t) => t.title.trim().isNotEmpty).toList(),
      milestones: list(j['milestones'], PlanMilestone.fromJson).where((m) => m.title.trim().isNotEmpty).toList(),
      source: source,
    );
  }

  Map<String, dynamic> toJson() => {
        'project': {'name': projectName, 'summary': summary, 'kind': kind, 'endInDays': endInDays},
        'cleanTranscript': cleanTranscript,
        'tasks': tasks.map((e) => e.toJson()).toList(),
        'milestones': milestones.map((e) => e.toJson()).toList(),
      };
}

String _s(Object? v) => v == null ? '' : '$v'.trim();
int _i(Object? v, int def) => v is num ? v.toInt() : (v is String ? (int.tryParse(v) ?? def) : def);
