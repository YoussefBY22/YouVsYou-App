/// Default "ideal self" standards and training rotation (Flutter-free).
library;

import '../../data/models/models.dart';

/// Id of the hidden config record (stored in the `ideal` collection) that keeps
/// the weekly training rotation: Monday..Sunday joined with '|' (empty = rest day).
const rotationConfigId = 'cfg-training';
const configMetric = 'config:training';
const defaultRotation = ['Push', 'Pull', '', 'Legs', '', 'Calisthenics', ''];

/// English default titles by id; the UI translates them while the user has not renamed them.
const defaultTitles = <String, String>{
  'std-prayers': '5 prayers on time',
  'std-mosque': '5 prayers at the mosque',
  'std-wake': 'Wake up on time',
  'std-sleep': 'Sleep enough',
  'std-deep': 'Deep work',
  'std-social': 'Social media',
  'std-habits': 'All habits done',
  'std-tasks': 'Planned tasks done',
  'std-train': 'Training',
  'std-spend': 'Spending within allowance',
  'std-quran': 'Quran & learning',
};

List<IdealStandard> defaultStandards({int wakeMin = 300, int sleepTargetMin = 450}) {
  var i = 0;
  IdealStandard s(String id, String metric, double target, String unit, String icon, {bool lower = false}) => IdealStandard(
        id: id,
        title: defaultTitles[id]!,
        metric: metric,
        target: target,
        unit: unit,
        lowerIsBetter: lower,
        icon: icon,
        order: (i++).toDouble(),
      );
  return [
    s('std-prayers', 'prayers_on_time', 5, '/5', 'moon'),
    s('std-mosque', 'prayers_mosque', 5, '/5', 'mosque'),
    s('std-wake', 'wake_time', wakeMin.toDouble(), 'time', 'sun', lower: true),
    s('std-sleep', 'sleep_min', sleepTargetMin.toDouble(), 'min', 'bed'),
    s('std-deep', 'deep_work_min', 120, 'min', 'brain'),
    s('std-social', 'social_min', 10, 'min', 'phone_off', lower: true),
    s('std-habits', 'habits_pct', 100, '%', 'check'),
    s('std-tasks', 'tasks_pct', 100, '%', 'flag'),
    s('std-train', 'trained', 1, '', 'dumbbell'),
    s('std-spend', 'spend_vs_allowance', 100, '%', 'wallet', lower: true),
    s('std-quran', 'custom:quran', 20, 'min', 'quran'),
  ];
}

IdealStandard defaultRotationConfig() => IdealStandard(
      id: rotationConfigId,
      title: defaultRotation.join('|'),
      metric: configMetric,
      target: 0,
      enabled: false,
      order: 9999,
    );

List<String> parseRotation(String raw) {
  final p = raw.split('|');
  return [for (var i = 0; i < 7; i++) i < p.length ? p[i].trim() : ''];
}

String joinRotation(List<String> r) => r.map((e) => e.replaceAll('|', ' ').trim()).join('|');

/// Training type scheduled on [weekday] (1 = Mon … 7 = Sun); '' = rest day.
String trainingTypeForWeekday(List<String> rotation, int weekday) => rotation[(weekday - 1).clamp(0, 6)];
