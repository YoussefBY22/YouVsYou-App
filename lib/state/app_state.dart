import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';

import '../core/i18n/i18n.dart';
import '../core/platform/platform_services.dart';
import '../core/utils/dates.dart';
import '../core/utils/ids.dart';
import '../core/utils/sha256.dart';
import '../data/models/models.dart';
import '../data/models/settings.dart';
import '../data/store/local_store.dart';
import '../data/sync/sync_engine.dart';
import '../logic/prayer_times.dart';
import '../logic/stats.dart';
import 'repo.dart';
import 'seed.dart';

export 'repo.dart';

/// Single source of truth for the whole app. Screens read repos and call
/// mutation helpers; every change persists locally, then syncs to Supabase.
class AppState extends ChangeNotifier with WidgetsBindingObserver {
  final PlatformServices platform;
  late final LocalStore store;
  late final SyncEngine sync;

  late final Repo<Task> tasks;
  late final Repo<Project> projects;
  late final Repo<Habit> habits;
  late final Repo<Goal> goals;
  late final Repo<Txn> txns;
  late final Repo<TxnCategory> categories;
  late final Repo<RecurringRule> recurring;
  late final Repo<SavingsGoal> savings;
  late final Repo<WorkoutType> workoutTypes;
  late final Repo<WorkoutSession> workouts;
  late final Repo<PersonalRecord> prs;
  late final Repo<PrayerDay> prayers;
  late final Repo<SleepLog> sleep;
  late final Repo<CalEvent> events;
  late final Repo<DayLog> daylogs;
  late final Repo<IdealStandard> ideal;
  late final Repo<MoneyAccount> accounts;
  late final Repo<Debt> debts;

  AppSettings settings = AppSettings();
  LocalSecrets secrets = LocalSecrets();
  bool ready = false;
  bool locked = true;
  DateTime? _pausedAt;
  StreamSubscription<String>? _changesSub;
  Timer? _notifyDebounce;
  Timer? _platformDebounce;
  Timer? _ticker;

  /// Hooks the platform layer (notifications/widgets) registers; see platform_bridge.dart.
  final List<void Function(AppState)> onDataChanged = [];

  AppState(this.platform) {
    store = LocalStore(platform.readText, platform.writeText);
    sync = SyncEngine(store);
    tasks = Repo(store, Col.tasks, fromJson: Task.fromJson, toJson: (e) => e.toJson(), idOf: (e) => e.id);
    projects = Repo(store, Col.projects, fromJson: Project.fromJson, toJson: (e) => e.toJson(), idOf: (e) => e.id);
    habits = Repo(store, Col.habits, fromJson: Habit.fromJson, toJson: (e) => e.toJson(), idOf: (e) => e.id);
    goals = Repo(store, Col.goals, fromJson: Goal.fromJson, toJson: (e) => e.toJson(), idOf: (e) => e.id);
    txns = Repo(store, Col.txns, fromJson: Txn.fromJson, toJson: (e) => e.toJson(), idOf: (e) => e.id);
    categories = Repo(store, Col.categories, fromJson: TxnCategory.fromJson, toJson: (e) => e.toJson(), idOf: (e) => e.id);
    recurring = Repo(store, Col.recurring, fromJson: RecurringRule.fromJson, toJson: (e) => e.toJson(), idOf: (e) => e.id);
    savings = Repo(store, Col.savings, fromJson: SavingsGoal.fromJson, toJson: (e) => e.toJson(), idOf: (e) => e.id);
    workoutTypes = Repo(store, Col.workoutTypes, fromJson: WorkoutType.fromJson, toJson: (e) => e.toJson(), idOf: (e) => e.id);
    workouts = Repo(store, Col.workouts, fromJson: WorkoutSession.fromJson, toJson: (e) => e.toJson(), idOf: (e) => e.id);
    prs = Repo(store, Col.records, fromJson: PersonalRecord.fromJson, toJson: (e) => e.toJson(), idOf: (e) => e.id);
    prayers = Repo(store, Col.prayers, fromJson: PrayerDay.fromJson, toJson: (e) => e.toJson(), idOf: (e) => e.id);
    sleep = Repo(store, Col.sleep, fromJson: SleepLog.fromJson, toJson: (e) => e.toJson(), idOf: (e) => e.id);
    events = Repo(store, Col.events, fromJson: CalEvent.fromJson, toJson: (e) => e.toJson(), idOf: (e) => e.id);
    daylogs = Repo(store, Col.daylogs, fromJson: DayLog.fromJson, toJson: (e) => e.toJson(), idOf: (e) => e.id);
    ideal = Repo(store, Col.ideal, fromJson: IdealStandard.fromJson, toJson: (e) => e.toJson(), idOf: (e) => e.id);
    accounts = Repo(store, Col.accounts, fromJson: MoneyAccount.fromJson, toJson: (e) => e.toJson(), idOf: (e) => e.id);
    debts = Repo(store, Col.debts, fromJson: Debt.fromJson, toJson: (e) => e.toJson(), idOf: (e) => e.id);
  }

  // ───────────────────────── lifecycle ─────────────────────────

  Future<void> init() async {
    await store.load();
    final s = store.get(Col.settings, 'settings');
    if (s != null) settings = AppSettings.fromJson(s);
    final sec = await platform.secureRead('secrets');
    if (sec != null && sec.isNotEmpty) {
      try {
        secrets = LocalSecrets.fromJson(jsonDecode(sec) as Map<String, dynamic>);
      } catch (_) {}
    }
    if (settings.pinHash.isEmpty) {
      settings.pinSalt = randomSalt();
      settings.pinHash = Sha256.hashPin('0000', settings.pinSalt);
      saveSettings();
    }
    if (categories.isEmpty && workoutTypes.isEmpty) seedDefaults(this);
    I18n.lang = settings.lang;
    _changesSub = store.changes.listen((c) {
      if (c == Col.settings) {
        final s = store.get(Col.settings, 'settings');
        if (s != null) settings = AppSettings.fromJson(s);
        I18n.lang = settings.lang;
      }
      sync.poke();
      _scheduleNotify();
    });
    _configureSync();
    postDueRecurring();
    WidgetsBinding.instance.addObserver(this);
    _ticker = Timer.periodic(const Duration(minutes: 1), (_) => _onMinute());
    ready = true;
    notifyListeners();
    unawaited(sync.syncNow());
    _schedulePlatform();
  }

  void _onMinute() {
    // keeps "next prayer" countdowns, timers and day rollovers fresh
    notifyListeners();
  }

  void _scheduleNotify() {
    _notifyDebounce?.cancel();
    _notifyDebounce = Timer(const Duration(milliseconds: 16), () {
      notifyListeners();
      _schedulePlatform();
    });
  }

  void _schedulePlatform() {
    _platformDebounce?.cancel();
    _platformDebounce = Timer(const Duration(seconds: 2), () {
      for (final f in onDataChanged) {
        try {
          f(this);
        } catch (_) {}
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.paused || s == AppLifecycleState.hidden) {
      _pausedAt ??= DateTime.now();
      store.flush();
      sync.syncNow();
    } else if (s == AppLifecycleState.resumed) {
      final p = _pausedAt;
      _pausedAt = null;
      if (p != null && DateTime.now().difference(p).inMinutes >= settings.autoLockMin) {
        locked = true;
      }
      postDueRecurring();
      sync.syncNow();
      notifyListeners();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _changesSub?.cancel();
    _ticker?.cancel();
    sync.dispose();
    super.dispose();
  }

  // ───────────────────────── lock / settings ─────────────────────────

  bool unlock(String pin) {
    final ok = Sha256.hashPin(pin, settings.pinSalt) == settings.pinHash;
    if (ok) {
      locked = false;
      notifyListeners();
    }
    return ok;
  }

  void lock() {
    locked = true;
    notifyListeners();
  }

  bool changePin(String oldPin, String newPin) {
    if (Sha256.hashPin(oldPin, settings.pinSalt) != settings.pinHash) return false;
    settings.pinSalt = randomSalt();
    settings.pinHash = Sha256.hashPin(newPin, settings.pinSalt);
    saveSettings();
    return true;
  }

  void saveSettings() => store.put(Col.settings, 'settings', settings.toJson());

  void updateSettings(void Function(AppSettings s) f) {
    f(settings);
    I18n.lang = settings.lang;
    saveSettings();
  }

  Future<void> saveSecrets() async {
    await platform.secureWrite('secrets', jsonEncode(secrets.toJson()));
    _configureSync();
    notifyListeners();
  }

  void _configureSync() {
    sync.onToken = (tok) {
      if (tok != secrets.refreshToken) {
        secrets.refreshToken = tok;
        platform.secureWrite('secrets', jsonEncode(secrets.toJson()));
      }
    };
    sync.configure(
      url: secrets.supabaseUrl,
      anonKey: secrets.supabaseAnonKey,
      email: secrets.supabaseEmail,
      password: secrets.supabasePassword,
      refreshToken: secrets.refreshToken,
    );
  }

  // ───────────────────────── prayer ─────────────────────────

  PrayerCalculator get prayerCalc => PrayerCalculator(lat: settings.lat, lng: settings.lng, offsets: settings.prayerOffsets);

  PrayerDay prayerDay(DateTime d) => prayers.byId('prayer-${dayKey(d)}') ?? PrayerDay(day: dayKey(d));

  void markPrayer(DateTime d, Salah s, PrayerMark m) {
    final p = prayerDay(d);
    final before = p.mark(s);
    if (m == PrayerMark.none) {
      p.marks.remove(s);
      p.times.remove(s);
    } else {
      p.marks[s] = m;
      final now = DateTime.now();
      if (p.prayed(s) && _inWindow(d, s, now) && !p.times.containsKey(s)) p.times[s] = hm(now);
      if (!p.prayed(s)) p.times.remove(s);
    }
    // qada balance: a "missed" adds a debt; making it up later reduces it
    if (m == PrayerMark.missed && before != PrayerMark.missed) settings.qadaBalance++;
    if (before == PrayerMark.missed && m != PrayerMark.missed && settings.qadaBalance > 0) settings.qadaBalance--;
    saveSettings();
    prayers.save(p);
  }

  /// One-tap "where did I pray" (mosque/home/work/other/custom). Also marks the
  /// prayer as prayed (jamaah for mosque, on time otherwise) if not yet marked.
  void setPrayerPlace(DateTime d, Salah s, String? place) {
    final p = prayerDay(d);
    if (place == null) {
      p.places.remove(s);
    } else {
      p.places[s] = place;
      if (!p.prayed(s)) p.marks[s] = place == 'mosque' ? PrayerMark.jamaah : PrayerMark.onTime;
      final now = DateTime.now();
      if (_inWindow(d, s, now) && !p.times.containsKey(s)) p.times[s] = hm(now);
    }
    prayers.save(p);
  }

  /// True while [now] is inside the window of prayer [s] of day [d] (so "now" is when it was prayed).
  bool _inWindow(DateTime d, Salah s, DateTime now) {
    if (!sameDay(d, now)) return false;
    final times = prayerCalc.compute(d);
    final slot = PrayerSlot.values.byName(s.name);
    if (now.isBefore(times[slot])) return false;
    final next = switch (s) {
      Salah.fajr => PrayerSlot.sunrise,
      Salah.dhuhr => PrayerSlot.asr,
      Salah.asr => PrayerSlot.maghrib,
      Salah.maghrib => PrayerSlot.isha,
      Salah.isha => null,
    };
    return next == null || now.isBefore(times[next]);
  }

  /// Change the time a prayer was prayed ("HH:mm"), or forget it (null).
  void setPrayerTime(DateTime d, Salah s, String? time) {
    final p = prayerDay(d);
    time == null ? p.times.remove(s) : p.times[s] = time;
    prayers.save(p);
  }

  void toggleNafl(DateTime d, String key) {
    final p = prayerDay(d);
    p.nawafil.contains(key) ? p.nawafil.remove(key) : p.nawafil.add(key);
    prayers.save(p);
  }

  // ───────────────────────── day log ─────────────────────────

  DayLog dayLog(DateTime d) => daylogs.byId('daylog-${dayKey(d)}') ?? DayLog(day: dayKey(d));

  void setDayValue(DateTime d, String key, double? v) {
    final l = dayLog(d);
    v == null ? l.values.remove(key) : l.values[key] = v;
    daylogs.save(l);
  }

  // ───────────────────────── tasks ─────────────────────────

  Task addTask(String title, {String? projectId, DateTime? due, bool hasTime = false, int priority = 1, Recurrence recurrence = Recurrence.none, Area area = Area.life, int estimateMin = 0, TaskStatus status = TaskStatus.todo, String notes = ''}) {
    final t = Task(
      id: newId(),
      title: title.trim(),
      projectId: projectId,
      due: due,
      hasTime: hasTime,
      priority: priority,
      recurrence: recurrence,
      area: area,
      estimateMin: estimateMin,
      status: status,
      notes: notes,
      order: DateTime.now().millisecondsSinceEpoch.toDouble(),
    );
    tasks.save(t);
    return t;
  }

  /// Tasks that must be done before [t] and are not done yet.
  List<Task> blockersOf(Task t) => [
        for (final id in t.dependsOn)
          if (tasks.byId(id) case final d? when !d.isDone && !d.isRecurring) d
      ];

  /// Toggles completion. For recurring tasks, toggles today's (or [day]'s) occurrence.
  /// Returns false when the task is still waiting for another one.
  bool toggleTask(Task t, {DateTime? day}) {
    final d = day ?? today();
    if (!t.isDoneOn(d) && blockersOf(t).isNotEmpty) return false;
    if (t.isRecurring) {
      final k = dayKey(d);
      t.failedDays.remove(k);
      t.doneDays.contains(k) ? t.doneDays.remove(k) : t.doneDays.add(k);
    } else if (t.isDone) {
      t.status = TaskStatus.todo;
      t.doneAt = null;
    } else {
      t.status = TaskStatus.done;
      t.doneAt = DateTime.now();
    }
    tasks.save(t);
    platform.haptic();
    return true;
  }

  /// Marks (or unmarks) a task as failed.
  void toggleFailed(Task t, {DateTime? day}) {
    if (t.isRecurring) {
      final k = dayKey(day ?? today());
      t.doneDays.remove(k);
      t.failedDays.contains(k) ? t.failedDays.remove(k) : t.failedDays.add(k);
    } else {
      t.status = t.isFailed ? TaskStatus.todo : TaskStatus.failed;
      t.doneAt = t.isFailed ? DateTime.now() : null; // date it was closed
    }
    tasks.save(t);
    platform.haptic();
  }

  void setTaskStatus(Task t, TaskStatus s) {
    t.status = s;
    t.doneAt = s == TaskStatus.done || s == TaskStatus.failed ? DateTime.now() : null;
    tasks.save(t);
  }

  void deleteTask(String id) => tasks.remove(id);

  List<Task> todayTasks() => tasksForDay(tasks.all, today());

  // ───────────────────────── habits ─────────────────────────

  void checkHabit(Habit h, {DateTime? day, int? setTo}) {
    final k = dayKey(day ?? today());
    final cur = h.log[k] ?? 0;
    final next = setTo ?? (cur >= h.target ? 0 : cur + 1);
    if (next <= 0) {
      h.log.remove(k);
    } else {
      h.log[k] = next;
    }
    habits.save(h);
    platform.haptic();
  }

  // ───────────────────────── budget ─────────────────────────

  Txn addTxn(TxnType type, double amount, String categoryId, {String note = '', DateTime? date, String? savingsId, String? recurringId, String? accountId}) {
    final t = Txn(id: newId(), type: type, amount: amount, categoryId: categoryId, note: note, date: date ?? DateTime.now(), savingsId: savingsId, recurringId: recurringId, accountId: accountId);
    txns.save(t);
    return t;
  }

  /// Posts salary / rent / subscriptions whose date has come.
  void postDueRecurring() {
    for (final (rule, day) in dueRecurring(recurring.all, DateTime.now())) {
      addTxn(rule.type, rule.amount, rule.categoryId, note: rule.name, date: DateTime(day.year, day.month, day.day, 9), recurringId: rule.id);
      rule.lastPosted = dayKey(day);
      recurring.save(rule);
    }
  }

  (DateTime, DateTime) get currentBudgetPeriod => budgetPeriod(today(), settings.monthStartDay);

  TxnCategory? categoryOf(String id) => categories.byId(id);

  /// Current balance of a money account.
  double accountBalance(MoneyAccount a) {
    var s = a.manualTotal;
    for (final x in txns.all) {
      if (x.accountId != a.id) continue;
      if (x.type == TxnType.income) s += x.amount;
      if (x.type == TxnType.expense) s -= x.amount;
    }
    return s;
  }

  List<MoneyAccount> get activeAccounts => accounts.all.where((x) => !x.archived).toList()..sort((a, b) => a.order.compareTo(b.order));

  /// Account a new transaction goes to by default: the last one used, else the first that may be touched.
  String? defaultAccountId() {
    final ids = {for (final a in activeAccounts) a.id};
    if (ids.isEmpty) return null;
    final used = txns.all.where((x) => x.accountId != null && ids.contains(x.accountId)).toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    if (used.isNotEmpty) return used.first.accountId;
    return activeAccounts.firstWhere((a) => !a.locked, orElse: () => activeAccounts.first).id;
  }

  // ───────────────────────── training ─────────────────────────

  WorkoutSession? get liveWorkout {
    for (final w in workouts.all) {
      if (w.isLive) return w;
    }
    return null;
  }

  WorkoutSession startWorkout(String typeId) {
    final w = WorkoutSession(id: newId(), typeId: typeId, start: DateTime.now());
    workouts.save(w);
    return w;
  }

  void finishWorkout(WorkoutSession w, {int feel = 0, String note = ''}) {
    w
      ..end = DateTime.now()
      ..feel = feel
      ..note = note;
    workouts.save(w);
  }

  // ───────────────────────── sleep ─────────────────────────

  SleepLog? get openSleep {
    for (final s in sleep.all) {
      if (s.isOpen) return s;
    }
    return null;
  }

  void goToBed() {
    if (openSleep != null) return;
    sleep.save(SleepLog(id: newId(), bed: DateTime.now()));
  }

  void wakeUp({int quality = 0}) {
    final s = openSleep;
    if (s == null) return;
    s
      ..wake = DateTime.now()
      ..quality = quality;
    sleep.save(s);
  }

  // ───────────────────────── gamification ─────────────────────────

  XpBreakdown get xp => computeXp(
        habits: habits.all,
        tasks: tasks.all,
        prayers: prayers.all,
        workouts: workouts.all,
        sleep: sleep.all,
        sleepTargetMin: settings.sleepTargetMin,
        bonus: settings.bonusXp,
      );

  // ───────────────────────── data management ─────────────────────────

  String exportJson() => const JsonEncoder.withIndent('  ').convert(store.exportAll());

  int importJson(String raw) {
    final n = store.importAll(jsonDecode(raw) as Map<String, dynamic>);
    final s = store.get(Col.settings, 'settings');
    if (s != null) settings = AppSettings.fromJson(s);
    notifyListeners();
    return n;
  }

  void removeDemoData() {
    for (final c in Col.all) {
      for (final m in store.list(c)) {
        final id = '${m['id']}';
        if (id.startsWith('demo-') || m['demo'] == true) store.delete(c, id);
      }
    }
  }

  void loadDemoData() => seedDemo(this);

  bool get hasDemoData => tasks.all.any((t) => t.id.startsWith('demo-')) || projects.all.any((p) => p.id.startsWith('demo-'));
}

/// Makes [AppState] available to the widget tree.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child}) : super(notifier: state);

  static AppState of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  /// Read without subscribing to rebuilds (for callbacks).
  static AppState read(BuildContext context) => context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}

extension AppContext on BuildContext {
  AppState get app => AppScope.of(this);
  AppState get appRead => AppScope.read(this);
}
