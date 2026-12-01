/// Period statistics for the Compare tab.
library;

import '../../core/utils/dates.dart';
import '../../state/app_state.dart';
import 'rival_metrics.dart';

/// Ordered metric keys shown by the Compare tab.
const compareKeys = ['prayers', 'mosque', 'habits', 'tasks', 'training', 'sleep', 'spend', 'spendDay', 'social', 'deep', 'life', 'match'];

class PeriodStats {
  final DateTime from, to;
  final int days;
  final Map<String, double?> v;
  final Map<String, double?> ideal;
  const PeriodStats(this.from, this.to, this.days, this.v, this.ideal);
}

PeriodStats periodStats(AppState app, DateTime from, DateTime to) {
  final list = daysBetween(from, to).toList();
  final n = list.length;
  double sumPrayers = 0, sumMosque = 0, sumSleep = 0, sumSocial = 0, sumDeep = 0, sumLife = 0, sumMatch = 0, sumHabits = 0, spend = 0;
  var tasksDone = 0, tasksTotal = 0, sleepN = 0, socialN = 0, deepN = 0, habitsN = 0, trainSessions = 0, trainScheduled = 0;
  for (final d in list) {
    final inp = inputsFor(app, d);
    sumPrayers += inp.prayer.onTimeCount;
    sumMosque += inp.prayer.mosqueCount;
    if (inp.habitsDue > 0) {
      sumHabits += inp.habitsDone / inp.habitsDue * 100;
      habitsN++;
    }
    tasksDone += inp.tasksDone;
    tasksTotal += inp.tasksTotal;
    trainSessions += inp.workouts;
    if (inp.trainingScheduled) trainScheduled++;
    final sl = metricValue('sleep_min', inp);
    if (sl != null) {
      sumSleep += sl;
      sleepN++;
    }
    final so = inp.log.value('social_min');
    if (so != null) {
      sumSocial += so;
      socialN++;
    }
    final dp = inp.log.value('deep_work_min');
    if (dp != null) {
      sumDeep += dp;
      deepN++;
    }
    spend += inp.spent;
    sumLife += lifeScoreOf(app, d);
    sumMatch += duelFrom(standardsOf(app), inp).match;
  }
  double? avg(double s, int c) => c == 0 ? null : s / c;
  final std = {for (final s in standardsOf(app)) s.metric: s};
  final allowance = allowancePerDay(app, to);
  return PeriodStats(from, to, n, {
    'prayers': n == 0 ? null : sumPrayers / n,
    'mosque': n == 0 ? null : sumMosque / (n * 5) * 100,
    'habits': avg(sumHabits, habitsN),
    'tasks': tasksDone.toDouble(),
    'training': trainSessions.toDouble(),
    'sleep': avg(sumSleep, sleepN),
    'spend': spend,
    'spendDay': n == 0 ? null : spend / n,
    'social': avg(sumSocial, socialN),
    'deep': avg(sumDeep, deepN),
    'life': avg(sumLife, n),
    'match': avg(sumMatch, n),
  }, {
    'prayers': 5,
    'mosque': 100,
    'habits': 100,
    'tasks': tasksTotal.toDouble(),
    'training': trainScheduled.toDouble(),
    'sleep': app.settings.sleepTargetMin.toDouble(),
    'spend': allowance * n,
    'spendDay': allowance,
    'social': std['social_min']?.target ?? 10,
    'deep': std['deep_work_min']?.target ?? 120,
    'life': 100,
    'match': 100,
  });
}

/// True when a lower value is the better direction for [key].
bool compareLowerBetter(String key) => key == 'spend' || key == 'spendDay' || key == 'social';
