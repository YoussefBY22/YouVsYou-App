import '../core/utils/dates.dart';
import '../data/models/models.dart';
import 'app_state.dart';

/// Built-in categories & workout types (stable ids so both devices agree).
void seedDefaults(AppState app) {
  final exp = <(String, String, String, int)>[
    ('cat-food', 'Food', 'food', 0),
    ('cat-groceries', 'Groceries', 'groceries', 4),
    ('cat-transport', 'Transport', 'transport', 3),
    // "work from a café" vs "coffee with friends" — deliberately different words
    ('cat-coworking', 'Coworking', 'laptop_coffee', 2),
    ('cat-hangout', 'Hangout', 'coffee', 1),
    ('cat-entertainment', 'Entertainment', 'movie', 5),
    ('cat-sport', 'Sport & Gym', 'gym', 7),
    ('cat-health', 'Health', 'health', 6),
    ('cat-bills', 'Bills & Phone', 'bills', 9),
    ('cat-shopping', 'Shopping', 'shopping', 8),
    ('cat-education', 'Learning', 'education', 3),
    ('cat-family', 'Family & Gifts', 'gift', 8),
    ('cat-charity', 'Sadaqa', 'charity', 4),
    ('cat-subscriptions', 'Subscriptions', 'subscription', 5),
    ('cat-other', 'Other', 'other', 9),
  ];
  var i = 0;
  for (final (id, name, icon, color) in exp) {
    app.categories.save(TxnCategory(id: id, name: name, icon: icon, color: color, order: (i++).toDouble()));
  }
  final inc = <(String, String, String, int)>[
    ('inc-salary', 'Salary', 'salary', 4),
    ('inc-freelance', 'Freelance', 'freelance', 0),
    ('inc-gift', 'Gift', 'gift', 8),
    ('inc-other', 'Other income', 'wallet', 9),
  ];
  for (final (id, name, icon, color) in inc) {
    app.categories.save(TxnCategory(id: id, name: name, icon: icon, color: color, kind: TxnType.income, order: (i++).toDouble()));
  }
  final types = <(String, String, String, int)>[
    ('wt-push', 'Push', 'dumbbell', 0),
    ('wt-pull', 'Pull', 'dumbbell', 1),
    ('wt-legs', 'Legs', 'dumbbell', 2),
    ('wt-full', 'Full body', 'bolt', 3),
    ('wt-cali', 'Calisthenics', 'calisthenics', 4),
    ('wt-boxing', 'Boxing', 'boxing', 6),
    ('wt-stretch', 'Stretching', 'stretch', 5),
    ('wt-run', 'Running', 'run', 7),
  ];
  var o = 0;
  for (final (id, name, icon, color) in types) {
    app.workoutTypes.save(WorkoutType(id: id, name: name, icon: icon, color: color, order: (o++).toDouble()));
  }
  seedDemo(app);
}

/// Realistic sample data (ids prefixed `demo-`, removable from Account).
void seedDemo(AppState app) {
  final t0 = today();
  DateTime d(int days, [int h = 0, int m = 0]) => DateTime(t0.year, t0.month, t0.day + days, h, m);

  // Projects
  final projects = [
    Project(id: 'demo-p1', name: 'You vs You app', subtitle: 'Side project', kind: ProjectKind.side, status: ProjectStatus.active, color: 0, start: d(-20), end: d(25), area: Area.life,
        milestones: [Milestone(id: 'demo-m1', title: 'MVP on phone', date: d(5)), Milestone(id: 'demo-m2', title: 'Desktop build', date: d(18))]),
    Project(id: 'demo-p2', name: 'Memorize Surah Al-Mulk', subtitle: 'Faith', kind: ProjectKind.faith, status: ProjectStatus.active, color: 4, start: d(-14), end: d(16), manualProgress: 0.43),
    Project(id: 'demo-p3', name: 'First muscle-up', subtitle: 'Calisthenics', kind: ProjectKind.fitness, status: ProjectStatus.active, color: 1, start: d(-30), end: d(40), manualProgress: 0.35),
    Project(id: 'demo-p4', name: 'Job search 9-to-5', subtitle: 'Career', kind: ProjectKind.work, status: ProjectStatus.review, color: 3, start: d(-10), end: d(12), area: Area.work),
    Project(id: 'demo-p5', name: 'AWS Cloud Practitioner', subtitle: 'Learning', kind: ProjectKind.learning, status: ProjectStatus.planning, color: 5, start: d(3), end: d(45)),
    Project(id: 'demo-p6', name: 'Inceptum handover', subtitle: 'Inceptum', kind: ProjectKind.work, status: ProjectStatus.done, color: 2, start: d(-45), end: d(-5), area: Area.work),
  ];
  app.projects.saveAll(projects);

  final tasks = <Task>[
    Task(id: 'demo-t1', title: 'Design dashboard cards', projectId: 'demo-p1', status: TaskStatus.done, doneAt: d(-3), due: d(-3), priority: 2),
    Task(id: 'demo-t2', title: 'Supabase sync & RLS', projectId: 'demo-p1', status: TaskStatus.doing, due: d(1), priority: 2, estimateMin: 120),
    Task(id: 'demo-t3', title: 'Android widgets', projectId: 'demo-p1', status: TaskStatus.todo, due: d(3), estimateMin: 90),
    Task(id: 'demo-t4', title: 'Voice capture to tasks', projectId: 'demo-p1', status: TaskStatus.review, due: d(0), priority: 1),
    Task(id: 'demo-t5', title: 'Review verses 1–10', projectId: 'demo-p2', status: TaskStatus.todo, due: d(0, 6, 0), hasTime: true, recurrence: Recurrence.daily, estimateMin: 15),
    Task(id: 'demo-t6', title: 'Negative muscle-ups 5×3', projectId: 'demo-p3', recurrence: Recurrence.weekly, due: d(0), estimateMin: 20),
    Task(id: 'demo-t7', title: 'Send CV to 3 companies', projectId: 'demo-p4', due: d(0, 11, 0), hasTime: true, priority: 2, area: Area.work),
    Task(id: 'demo-t8', title: 'Prepare interview answers', projectId: 'demo-p4', due: d(2), area: Area.work, status: TaskStatus.doing),
    Task(id: 'demo-t9', title: 'Pay phone bill', due: d(0), priority: 1),
    Task(id: 'demo-t10', title: 'Call parents', due: d(-1), priority: 1),
    Task(id: 'demo-t11', title: 'Module 1 — Cloud concepts', projectId: 'demo-p5', due: d(4)),
    Task(id: 'demo-t12', title: 'Handover documents', projectId: 'demo-p6', status: TaskStatus.done, doneAt: d(-6), due: d(-6), area: Area.work),
  ];
  app.tasks.saveAll(tasks);

  // Habits with a few weeks of history
  final hs = [
    Habit(id: 'demo-h1', name: 'Read Quran', icon: 'quran', color: 4, createdAt: d(-35)),
    Habit(id: 'demo-h2', name: 'Drink 2L water', icon: 'water', color: 3, target: 8, unit: 'glasses', createdAt: d(-35)),
    Habit(id: 'demo-h3', name: 'Read 20 pages', icon: 'book', color: 0, createdAt: d(-35)),
    Habit(id: 'demo-h4', name: 'No phone after 23:00', icon: 'phone_off', color: 5, createdAt: d(-35)),
    Habit(id: 'demo-h5', name: 'Morning adhkar', icon: 'sun', color: 1, createdAt: d(-35)),
  ];
  for (final h in hs) {
    for (var i = 1; i <= 34; i++) {
      final seed = (h.id.hashCode + i * 7) % 10;
      if (seed < (h.id == 'demo-h4' ? 5 : 8)) h.log[dayKey(d(-i))] = h.target;
    }
  }
  hs[0].log[dayKey(t0)] = 1;
  hs[1].log[dayKey(t0)] = 5;
  app.habits.saveAll(hs);

  // Goals
  app.goals.saveAll([
    Goal(id: 'demo-g1', title: 'Land a 9-to-5 job', icon: 'flag', color: 3, horizon: GoalHorizon.quarter, projectIds: ['demo-p4'], deadline: d(60)),
    Goal(id: 'demo-g2', title: 'Memorize Juz Tabarak', icon: 'quran', color: 4, target: 30, current: 4, unit: 'surahs', deadline: d(300), projectIds: ['demo-p2']),
    Goal(id: 'demo-g3', title: 'Muscle-up & 20 pull-ups', icon: 'calisthenics', color: 1, target: 20, current: 13, unit: 'pull-ups', habitIds: [], projectIds: ['demo-p3']),
  ]);

  // Budget
  final txns = <Txn>[];
  var k = 0;
  void tx(int day, String cat, double amt, [String note = '', TxnType type = TxnType.expense]) =>
      txns.add(Txn(id: 'demo-x${k++}', type: type, amount: amt, categoryId: cat, note: note, date: d(day, 12)));
  for (var i = 0; i < 26; i++) {
    tx(-i, 'cat-food', 6 + (i * 3 % 9).toDouble(), 'Lunch');
    if (i % 3 == 0) tx(-i, 'cat-coworking', 4.5, 'Café — laptop session');
    if (i % 4 == 1) tx(-i, 'cat-hangout', 7, 'Coffee with friends');
    if (i % 2 == 0) tx(-i, 'cat-transport', 2.4, 'Metro / louage');
    if (i % 7 == 2) tx(-i, 'cat-groceries', 38, 'Groceries');
  }
  tx(-12, 'cat-bills', 35, 'Ooredoo');
  tx(-9, 'cat-sport', 60, 'Gym membership');
  tx(-5, 'cat-charity', 20, 'Sadaqa');
  tx(-15, 'inc-freelance', 850, 'Freelance — dashboard', TxnType.income);
  tx(-2, 'inc-freelance', 400, 'Freelance — logo', TxnType.income);
  app.savings.saveAll([
    SavingsGoal(id: 'demo-s1', name: 'Emergency fund', target: 3000, color: 4, deadline: d(240)),
    SavingsGoal(id: 'demo-s2', name: 'New laptop', target: 2500, color: 0, icon: 'laptop_coffee', deadline: d(150)),
    SavingsGoal(id: 'demo-s3', name: 'Investments', target: 5000, color: 3, icon: 'invest', isInvestment: true),
  ]);
  txns.add(Txn(id: 'demo-x${k++}', type: TxnType.saving, amount: 250, categoryId: 'cat-other', savingsId: 'demo-s1', date: d(-14), note: 'Monthly saving'));
  txns.add(Txn(id: 'demo-x${k++}', type: TxnType.saving, amount: 180, categoryId: 'cat-other', savingsId: 'demo-s2', date: d(-7)));
  txns.add(Txn(id: 'demo-x${k++}', type: TxnType.investment, amount: 300, categoryId: 'cat-other', savingsId: 'demo-s3', date: d(-20)));
  app.txns.saveAll(txns);
  final food = app.categories.byId('cat-food');
  if (food != null) app.categories.save(food..monthlyLimit = 300);
  app.recurring.save(RecurringRule(id: 'demo-r1', name: 'Phone plan', type: TxnType.expense, amount: 35, categoryId: 'cat-bills', day: 20, lastPosted: dayKey(d(-1))));

  // Training
  final types = ['wt-push', 'wt-pull', 'wt-legs', 'wt-cali', 'wt-run', 'wt-boxing'];
  var w = 0;
  for (var i = 1; i < 30; i++) {
    if (i % 2 == 0 || i % 7 == 0) continue;
    final start = d(-i, 18, 30);
    final mins = 45 + (i * 7) % 35;
    final rests = List<int>.generate(10 + i % 6, (j) => 60 + (j * 13) % 60);
    app.workouts.save(WorkoutSession(
      id: 'demo-w${w++}',
      typeId: types[i % types.length],
      start: start,
      end: start.add(Duration(minutes: mins)),
      rests: rests,
      restCount: rests.length,
      restSec: rests.fold(0, (a, b) => a + b),
      feel: 3 + i % 3,
    ));
  }
  app.prs.saveAll([
    PersonalRecord(id: 'demo-pr1', exercise: 'Pull-ups', value: 10, date: d(-28)),
    PersonalRecord(id: 'demo-pr2', exercise: 'Pull-ups', value: 12, date: d(-15)),
    PersonalRecord(id: 'demo-pr3', exercise: 'Pull-ups', value: 13, date: d(-3)),
    PersonalRecord(id: 'demo-pr4', exercise: 'Push-ups', value: 35, date: d(-10)),
    PersonalRecord(id: 'demo-pr5', exercise: '5 km run', value: 1620, unit: 's', lowerIsBetter: true, date: d(-20)),
    PersonalRecord(id: 'demo-pr6', exercise: '5 km run', value: 1555, unit: 's', lowerIsBetter: true, date: d(-6)),
  ]);

  // Prayers (last 20 days)
  for (var i = 1; i <= 20; i++) {
    final p = PrayerDay(day: dayKey(d(-i)));
    for (final s in Salah.values) {
      final r = (i * 3 + s.index * 5) % 11;
      p.marks[s] = r < 6 ? PrayerMark.onTime : r < 8 ? PrayerMark.jamaah : r < 10 ? PrayerMark.late : PrayerMark.missed;
    }
    app.store.put(Col.prayers, 'prayer-${p.day}', {...p.toJson(), 'demo': true});
  }

  // Sleep (last 14 nights)
  for (var i = 1; i <= 14; i++) {
    final bed = d(-i, 23, 10 + (i * 11) % 50);
    final wake = bed.add(Duration(minutes: 380 + (i * 23) % 120));
    app.sleep.save(SleepLog(id: 'demo-sl$i', bed: bed, wake: wake, quality: 2 + i % 4));
  }

  // Calendar events
  app.events.saveAll([
    CalEvent(id: 'demo-e1', title: 'Interview — Big Four', start: d(2, 10, 0), end: d(2, 11, 0), kind: EventKind.meeting, color: 3, area: Area.work),
    CalEvent(id: 'demo-e2', title: 'Deep work: You vs You', start: d(0, 20, 0), end: d(0, 22, 0), kind: EventKind.focus, color: 0),
    CalEvent(id: 'demo-e3', title: 'Football with friends', start: d(3, 18, 0), end: d(3, 20, 0), kind: EventKind.personal, color: 4),
    CalEvent(id: 'demo-e4', title: 'Family lunch', start: d(5, 13, 0), end: d(5, 15, 0), kind: EventKind.personal, color: 8),
  ]);
}
