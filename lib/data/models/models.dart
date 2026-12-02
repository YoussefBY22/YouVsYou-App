/// Domain models. Each model maps to one "collection" in the local store and
/// in the Supabase `records` table (see supabase/schema.sql).
library;

import '../../core/utils/dates.dart';
import 'json.dart';

export 'json.dart';

/// Collection names (stable – used as keys locally and in Supabase).
class Col {
  static const tasks = 'tasks';
  static const projects = 'projects';
  static const habits = 'habits';
  static const goals = 'goals';
  static const txns = 'txns';
  static const categories = 'categories';
  static const recurring = 'recurring';
  static const savings = 'savings';
  static const workoutTypes = 'workout_types';
  static const workouts = 'workouts';
  static const records = 'prs';
  static const prayers = 'prayers';
  static const sleep = 'sleep';
  static const events = 'events';
  static const daylogs = 'daylogs';
  static const ideal = 'ideal';
  static const settings = 'settings';
  static const accounts = 'accounts';
  static const debts = 'debts';
  static const all = [tasks, projects, habits, goals, txns, categories, recurring, savings, workoutTypes, workouts, records, prayers, sleep, events, daylogs, ideal, settings, accounts, debts];
}

/// Work / life area — used for the 9-to-5 balance view.
enum Area { work, life }

// ───────────────────────────── Tasks ─────────────────────────────

enum TaskStatus { todo, doing, review, done, failed }

enum Recurrence { none, daily, weekdays, weekly }

class Task {
  final String id;
  String title;
  String notes;
  String? projectId;
  TaskStatus status;
  int priority; // 0 low, 1 normal, 2 high
  DateTime? due; // date (and time if hasTime)
  bool hasTime;
  int estimateMin;
  int spentMin;
  DateTime? doneAt;
  Recurrence recurrence;
  List<String> doneDays; // for recurring tasks: dayKeys completed
  Area area;
  double order;
  List<String> checklist; // subtasks: "0|text" or "1|text" (done flag)
  List<String> failedDays; // for recurring tasks: dayKeys failed
  List<String> dependsOn; // ids of tasks that must be done first
  final DateTime createdAt;

  Task({
    required this.id,
    required this.title,
    this.notes = '',
    this.projectId,
    this.status = TaskStatus.todo,
    this.priority = 1,
    this.due,
    this.hasTime = false,
    this.estimateMin = 0,
    this.spentMin = 0,
    this.doneAt,
    this.recurrence = Recurrence.none,
    List<String>? doneDays,
    this.area = Area.life,
    this.order = 0,
    List<String>? checklist,
    List<String>? failedDays,
    List<String>? dependsOn,
    DateTime? createdAt,
  })  : doneDays = doneDays ?? [],
        failedDays = failedDays ?? [],
        dependsOn = dependsOn ?? [],
        checklist = checklist ?? [],
        createdAt = createdAt ?? DateTime.now();

  bool get isRecurring => recurrence != Recurrence.none;

  /// Whether a recurring task applies to [day].
  bool occursOn(DateTime day) {
    switch (recurrence) {
      case Recurrence.none:
        return due != null && sameDay(due!, day);
      case Recurrence.daily:
        return !day.isBefore(dateOnly(createdAt));
      case Recurrence.weekdays:
        return day.weekday <= 5 && !day.isBefore(dateOnly(createdAt));
      case Recurrence.weekly:
        final anchor = due ?? createdAt;
        return day.weekday == anchor.weekday && !day.isBefore(dateOnly(createdAt));
    }
  }

  bool isDoneOn(DateTime day) => isRecurring ? doneDays.contains(dayKey(day)) : status == TaskStatus.done;
  bool get isDone => status == TaskStatus.done;
  bool isFailedOn(DateTime day) => isRecurring ? failedDays.contains(dayKey(day)) : status == TaskStatus.failed;
  bool get isFailed => status == TaskStatus.failed;

  /// Done or failed: nothing left to do.
  bool get isClosed => isDone || isFailed;
  bool get isOverdue => !isRecurring && !isClosed && due != null && dateOnly(due!).isBefore(today());

  int get checklistDone => checklist.where((c) => c.startsWith('1|')).length;

  factory Task.fromJson(Map<String, dynamic> j) => Task(
        id: j['id'],
        title: jStr(j['title']),
        notes: jStr(j['notes']),
        projectId: j['projectId'],
        status: jEnum(TaskStatus.values, j['status'], TaskStatus.todo),
        priority: jInt(j['priority'], 1),
        due: jDate(j['due']),
        hasTime: jBool(j['hasTime']),
        estimateMin: jInt(j['estimateMin']),
        spentMin: jInt(j['spentMin']),
        doneAt: jDate(j['doneAt']),
        recurrence: jEnum(Recurrence.values, j['recurrence'], Recurrence.none),
        doneDays: jStrList(j['doneDays']),
        area: jEnum(Area.values, j['area'], Area.life),
        order: jNum(j['order']),
        checklist: jStrList(j['checklist']),
        failedDays: jStrList(j['failedDays']),
        dependsOn: jStrList(j['dependsOn']),
        createdAt: jDate(j['createdAt']),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'notes': notes,
        'projectId': projectId,
        'status': status.name,
        'priority': priority,
        'due': jDateOut(due),
        'hasTime': hasTime,
        'estimateMin': estimateMin,
        'spentMin': spentMin,
        'doneAt': jDateOut(doneAt),
        'recurrence': recurrence.name,
        'doneDays': doneDays,
        'area': area.name,
        'order': order,
        'checklist': checklist,
        'failedDays': failedDays,
        'dependsOn': dependsOn,
        'createdAt': jDateOut(createdAt),
      };
}

// ──────────────────────────── Projects ────────────────────────────

enum ProjectKind { work, learning, fitness, faith, personal, side }

enum ProjectStatus { planning, active, review, paused, done }

class Milestone {
  final String id;
  String title;
  DateTime? date;
  bool done;
  Milestone({required this.id, required this.title, this.date, this.done = false});
  factory Milestone.fromJson(Map<String, dynamic> j) =>
      Milestone(id: j['id'], title: jStr(j['title']), date: jDate(j['date']), done: jBool(j['done']));
  Map<String, dynamic> toJson() => {'id': id, 'title': title, 'date': jDateOut(date), 'done': done};
}

class Project {
  final String id;
  String name;
  String subtitle; // client / context ("Personal", "Inceptum", …)
  String description;
  ProjectKind kind;
  ProjectStatus status;
  int color; // index in Nz.palette
  DateTime? start;
  DateTime? end;
  double budget; // optional money budget
  double? manualProgress; // 0..1 when the project is not task-driven
  List<Milestone> milestones;
  bool pinned;
  bool archived;
  Area area;
  final DateTime createdAt;

  Project({
    required this.id,
    required this.name,
    this.subtitle = '',
    this.description = '',
    this.kind = ProjectKind.personal,
    this.status = ProjectStatus.planning,
    this.color = 0,
    this.start,
    this.end,
    this.budget = 0,
    this.manualProgress,
    List<Milestone>? milestones,
    this.pinned = false,
    this.archived = false,
    this.area = Area.life,
    DateTime? createdAt,
  })  : milestones = milestones ?? [],
        createdAt = createdAt ?? DateTime.now();

  factory Project.fromJson(Map<String, dynamic> j) => Project(
        id: j['id'],
        name: jStr(j['name']),
        subtitle: jStr(j['subtitle']),
        description: jStr(j['description']),
        kind: jEnum(ProjectKind.values, j['kind'], ProjectKind.personal),
        status: jEnum(ProjectStatus.values, j['status'], ProjectStatus.planning),
        color: jInt(j['color']),
        start: jDate(j['start']),
        end: jDate(j['end']),
        budget: jNum(j['budget']),
        manualProgress: j['manualProgress'] == null ? null : jNum(j['manualProgress']),
        milestones: (j['milestones'] as List? ?? []).map((m) => Milestone.fromJson(jMap(m))).toList(),
        pinned: jBool(j['pinned']),
        archived: jBool(j['archived']),
        area: jEnum(Area.values, j['area'], Area.life),
        createdAt: jDate(j['createdAt']),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'subtitle': subtitle,
        'description': description,
        'kind': kind.name,
        'status': status.name,
        'color': color,
        'start': jDateOut(start),
        'end': jDateOut(end),
        'budget': budget,
        'manualProgress': manualProgress,
        'milestones': milestones.map((m) => m.toJson()).toList(),
        'pinned': pinned,
        'archived': archived,
        'area': area.name,
        'createdAt': jDateOut(createdAt),
      };
}

// ───────────────────────────── Habits ─────────────────────────────

enum HabitFreq { daily, weekdays, custom, timesPerWeek }

class Habit {
  final String id;
  String name;
  String icon; // key in NzIcons
  int color;
  HabitFreq freq;
  List<int> days; // for custom: 1..7 (Mon..Sun)
  int perWeek; // for timesPerWeek
  int target; // completions per day (e.g. 8 glasses)
  String unit;
  String? reminder; // "HH:mm"
  Area area;
  bool archived;
  double order;
  Map<String, int> log; // dayKey -> count
  final DateTime createdAt;

  Habit({
    required this.id,
    required this.name,
    this.icon = 'spark',
    this.color = 0,
    this.freq = HabitFreq.daily,
    List<int>? days,
    this.perWeek = 3,
    this.target = 1,
    this.unit = '',
    this.reminder,
    this.area = Area.life,
    this.archived = false,
    this.order = 0,
    Map<String, int>? log,
    DateTime? createdAt,
  })  : days = days ?? [1, 2, 3, 4, 5, 6, 7],
        log = log ?? {},
        createdAt = createdAt ?? DateTime.now();

  bool isDueOn(DateTime d) {
    if (dateOnly(d).isBefore(dateOnly(createdAt))) return false;
    switch (freq) {
      case HabitFreq.daily:
      case HabitFreq.timesPerWeek:
        return true;
      case HabitFreq.weekdays:
        return d.weekday <= 5;
      case HabitFreq.custom:
        return days.contains(d.weekday);
    }
  }

  int countOn(DateTime d) => log[dayKey(d)] ?? 0;
  bool doneOn(DateTime d) => countOn(d) >= target;

  factory Habit.fromJson(Map<String, dynamic> j) => Habit(
        id: j['id'],
        name: jStr(j['name']),
        icon: jStr(j['icon'], 'spark'),
        color: jInt(j['color']),
        freq: jEnum(HabitFreq.values, j['freq'], HabitFreq.daily),
        days: j['days'] == null ? null : jIntList(j['days']),
        perWeek: jInt(j['perWeek'], 3),
        target: jInt(j['target'], 1),
        unit: jStr(j['unit']),
        reminder: j['reminder'],
        area: jEnum(Area.values, j['area'], Area.life),
        archived: jBool(j['archived']),
        order: jNum(j['order']),
        log: jMap(j['log']).map((k, v) => MapEntry(k, (v as num).toInt())),
        createdAt: jDate(j['createdAt']),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'icon': icon,
        'color': color,
        'freq': freq.name,
        'days': days,
        'perWeek': perWeek,
        'target': target,
        'unit': unit,
        'reminder': reminder,
        'area': area.name,
        'archived': archived,
        'order': order,
        'log': log,
        'createdAt': jDateOut(createdAt),
      };
}

// ────────────────────────────── Goals ──────────────────────────────

enum GoalHorizon { month, quarter, year, life }

class Goal {
  final String id;
  String title;
  String why;
  String icon;
  int color;
  GoalHorizon horizon;
  double target; // numeric target (0 = binary goal)
  double current;
  String unit;
  DateTime? deadline;
  List<String> projectIds;
  List<String> habitIds;
  String? savingsId; // linked savings goal
  bool done;
  final DateTime createdAt;

  Goal({
    required this.id,
    required this.title,
    this.why = '',
    this.icon = 'target',
    this.color = 0,
    this.horizon = GoalHorizon.year,
    this.target = 0,
    this.current = 0,
    this.unit = '',
    this.deadline,
    List<String>? projectIds,
    List<String>? habitIds,
    this.savingsId,
    this.done = false,
    DateTime? createdAt,
  })  : projectIds = projectIds ?? [],
        habitIds = habitIds ?? [],
        createdAt = createdAt ?? DateTime.now();

  factory Goal.fromJson(Map<String, dynamic> j) => Goal(
        id: j['id'],
        title: jStr(j['title']),
        why: jStr(j['why']),
        icon: jStr(j['icon'], 'target'),
        color: jInt(j['color']),
        horizon: jEnum(GoalHorizon.values, j['horizon'], GoalHorizon.year),
        target: jNum(j['target']),
        current: jNum(j['current']),
        unit: jStr(j['unit']),
        deadline: jDate(j['deadline']),
        projectIds: jStrList(j['projectIds']),
        habitIds: jStrList(j['habitIds']),
        savingsId: j['savingsId'],
        done: jBool(j['done']),
        createdAt: jDate(j['createdAt']),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'why': why,
        'icon': icon,
        'color': color,
        'horizon': horizon.name,
        'target': target,
        'current': current,
        'unit': unit,
        'deadline': jDateOut(deadline),
        'projectIds': projectIds,
        'habitIds': habitIds,
        'savingsId': savingsId,
        'done': done,
        'createdAt': jDateOut(createdAt),
      };
}

// ───────────────────────────── Budget ─────────────────────────────

enum TxnType { expense, income, saving, investment }

class Txn {
  final String id;
  TxnType type;
  double amount; // always positive
  String categoryId;
  String note;
  DateTime date;
  String? savingsId; // for saving/investment contributions
  String? recurringId;
  String? accountId; // money account it was paid from / received into
  final DateTime createdAt;

  Txn({
    required this.id,
    required this.type,
    required this.amount,
    required this.categoryId,
    this.note = '',
    required this.date,
    this.savingsId,
    this.recurringId,
    this.accountId,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  factory Txn.fromJson(Map<String, dynamic> j) => Txn(
        id: j['id'],
        type: jEnum(TxnType.values, j['type'], TxnType.expense),
        amount: jNum(j['amount']),
        categoryId: jStr(j['categoryId']),
        note: jStr(j['note']),
        date: jDate(j['date']) ?? DateTime.now(),
        savingsId: j['savingsId'],
        recurringId: j['recurringId'],
        accountId: j['accountId'],
        createdAt: jDate(j['createdAt']),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'amount': amount,
        'categoryId': categoryId,
        'note': note,
        'date': jDateOut(date),
        'savingsId': savingsId,
        'recurringId': recurringId,
        'accountId': accountId,
        'createdAt': jDateOut(createdAt),
      };
}

class TxnCategory {
  final String id;
  String name;
  String icon;
  int color;
  TxnType kind; // expense or income
  double monthlyLimit; // 0 = none
  bool archived;
  double order;

  TxnCategory({
    required this.id,
    required this.name,
    this.icon = 'tag',
    this.color = 0,
    this.kind = TxnType.expense,
    this.monthlyLimit = 0,
    this.archived = false,
    this.order = 0,
  });

  factory TxnCategory.fromJson(Map<String, dynamic> j) => TxnCategory(
        id: j['id'],
        name: jStr(j['name']),
        icon: jStr(j['icon'], 'tag'),
        color: jInt(j['color']),
        kind: jEnum(TxnType.values, j['kind'], TxnType.expense),
        monthlyLimit: jNum(j['monthlyLimit']),
        archived: jBool(j['archived']),
        order: jNum(j['order']),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'icon': icon,
        'color': color,
        'kind': kind.name,
        'monthlyLimit': monthlyLimit,
        'archived': archived,
        'order': order,
      };
}

enum Period { weekly, monthly }

/// Recurring income/expense (salary, rent, subscriptions). Auto-posted.
class RecurringRule {
  final String id;
  String name;
  TxnType type;
  double amount;
  String categoryId;
  Period period;
  int day; // weekday (1..7) for weekly, day of month (1..28) for monthly
  bool active;
  String? lastPosted; // dayKey of last auto-post

  RecurringRule({
    required this.id,
    required this.name,
    this.type = TxnType.income,
    required this.amount,
    required this.categoryId,
    this.period = Period.monthly,
    this.day = 1,
    this.active = true,
    this.lastPosted,
  });

  factory RecurringRule.fromJson(Map<String, dynamic> j) => RecurringRule(
        id: j['id'],
        name: jStr(j['name']),
        type: jEnum(TxnType.values, j['type'], TxnType.income),
        amount: jNum(j['amount']),
        categoryId: jStr(j['categoryId']),
        period: jEnum(Period.values, j['period'], Period.monthly),
        day: jInt(j['day'], 1),
        active: jBool(j['active'], true),
        lastPosted: j['lastPosted'],
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'type': type.name,
        'amount': amount,
        'categoryId': categoryId,
        'period': period.name,
        'day': day,
        'active': active,
        'lastPosted': lastPosted,
      };

  /// Monthly-equivalent amount (weekly × 52/12).
  double get monthlyAmount => period == Period.monthly ? amount : amount * 52 / 12;
}

class SavingsGoal {
  final String id;
  String name;
  String icon;
  int color;
  double target;
  DateTime? deadline;
  bool isInvestment;
  bool archived;
  final DateTime createdAt;

  SavingsGoal({
    required this.id,
    required this.name,
    this.icon = 'piggy',
    this.color = 0,
    required this.target,
    this.deadline,
    this.isInvestment = false,
    this.archived = false,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  factory SavingsGoal.fromJson(Map<String, dynamic> j) => SavingsGoal(
        id: j['id'],
        name: jStr(j['name']),
        icon: jStr(j['icon'], 'piggy'),
        color: jInt(j['color']),
        target: jNum(j['target']),
        deadline: jDate(j['deadline']),
        isInvestment: jBool(j['isInvestment']),
        archived: jBool(j['archived']),
        createdAt: jDate(j['createdAt']),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'icon': icon,
        'color': color,
        'target': target,
        'deadline': jDateOut(deadline),
        'isInvestment': isInvestment,
        'archived': archived,
        'createdAt': jDateOut(createdAt),
      };
}

/// Where the money actually is: bank, cash, piggy bank, "never touch"…
/// Balance = manual moves + incomes/expenses booked on this account.
class MoneyAccount {
  final String id;
  String name;
  String icon;
  int color;
  bool locked; // "do not touch whatever happens"
  List<String> moves; // "<iso date>|<amount>|<note>" (deposits > 0, withdrawals < 0, corrections)
  bool archived;
  double order;
  final DateTime createdAt;

  MoneyAccount({
    required this.id,
    required this.name,
    this.icon = 'wallet',
    this.color = 0,
    this.locked = false,
    List<String>? moves,
    this.archived = false,
    this.order = 0,
    DateTime? createdAt,
  })  : moves = moves ?? [],
        createdAt = createdAt ?? DateTime.now();

  static String move(DateTime d, double amount, String note) => '${d.toIso8601String()}|$amount|${note.replaceAll('|', '/')}';
  static (DateTime, double, String) parseMove(String s) {
    final p = s.split('|');
    return (DateTime.tryParse(p[0]) ?? DateTime(2000), double.tryParse(p.length > 1 ? p[1] : '') ?? 0, p.length > 2 ? p.sublist(2).join('|') : '');
  }

  double get manualTotal => moves.fold(0.0, (s, m) => s + parseMove(m).$2);

  factory MoneyAccount.fromJson(Map<String, dynamic> j) => MoneyAccount(
        id: j['id'],
        name: jStr(j['name']),
        icon: jStr(j['icon'], 'wallet'),
        color: jInt(j['color']),
        locked: jBool(j['locked']),
        moves: jStrList(j['moves']),
        archived: jBool(j['archived']),
        order: jNum(j['order']),
        createdAt: jDate(j['createdAt']),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'icon': icon,
        'color': color,
        'locked': locked,
        'moves': moves,
        'archived': archived,
        'order': order,
        'createdAt': jDateOut(createdAt),
      };
}

/// Money I owe someone, or someone owes me.
class Debt {
  final String id;
  String person;
  double amount;
  bool iOwe;
  String note;
  DateTime? due;
  List<String> payments; // "<iso date>|<amount>"
  final DateTime createdAt;

  Debt({required this.id, required this.person, required this.amount, this.iOwe = true, this.note = '', this.due, List<String>? payments, DateTime? createdAt})
      : payments = payments ?? [],
        createdAt = createdAt ?? DateTime.now();

  double get paid => payments.fold(0.0, (s, p) => s + (double.tryParse(p.split('|').last) ?? 0));
  double get remaining => (amount - paid) < 0.005 ? 0 : amount - paid;
  bool get settled => remaining <= 0;

  factory Debt.fromJson(Map<String, dynamic> j) => Debt(
        id: j['id'],
        person: jStr(j['person']),
        amount: jNum(j['amount']),
        iOwe: jBool(j['iOwe'], true),
        note: jStr(j['note']),
        due: jDate(j['due']),
        payments: jStrList(j['payments']),
        createdAt: jDate(j['createdAt']),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'person': person,
        'amount': amount,
        'iOwe': iOwe,
        'note': note,
        'due': jDateOut(due),
        'payments': payments,
        'createdAt': jDateOut(createdAt),
      };
}

// ──────────────────────────── Training ────────────────────────────

class WorkoutType {
  final String id;
  String name;
  String icon;
  int color;
  bool archived;
  double order;
  WorkoutType({required this.id, required this.name, this.icon = 'dumbbell', this.color = 0, this.archived = false, this.order = 0});
  factory WorkoutType.fromJson(Map<String, dynamic> j) => WorkoutType(
        id: j['id'],
        name: jStr(j['name']),
        icon: jStr(j['icon'], 'dumbbell'),
        color: jInt(j['color']),
        archived: jBool(j['archived']),
        order: jNum(j['order']),
      );
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'icon': icon, 'color': color, 'archived': archived, 'order': order};
}

class WorkoutSession {
  final String id;
  String typeId;
  DateTime start;
  DateTime? end;
  int restSec; // total rest time
  int restCount; // number of rest periods (≈ sets)
  List<int> rests; // each rest duration in seconds
  int feel; // 1..5 (0 = not rated)
  String note;
  DateTime? restStartedAt; // non-null while a rest stopwatch is running (survives app restarts)
  int restTargetSec; // optional rest countdown target (0 = none)

  WorkoutSession({
    required this.id,
    required this.typeId,
    required this.start,
    this.end,
    this.restSec = 0,
    this.restCount = 0,
    List<int>? rests,
    this.feel = 0,
    this.note = '',
    this.restStartedAt,
    this.restTargetSec = 0,
  }) : rests = rests ?? [];

  Duration get duration => (end ?? DateTime.now()).difference(start);
  Duration get activeTime => duration - Duration(seconds: restSec);
  bool get isLive => end == null;

  factory WorkoutSession.fromJson(Map<String, dynamic> j) => WorkoutSession(
        id: j['id'],
        typeId: jStr(j['typeId']),
        start: jDate(j['start']) ?? DateTime.now(),
        end: jDate(j['end']),
        restSec: jInt(j['restSec']),
        restCount: jInt(j['restCount']),
        rests: jIntList(j['rests']),
        feel: jInt(j['feel']),
        note: jStr(j['note']),
        restStartedAt: jDate(j['restStartedAt']),
        restTargetSec: jInt(j['restTargetSec']),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'typeId': typeId,
        'start': jDateOut(start),
        'end': jDateOut(end),
        'restSec': restSec,
        'restCount': restCount,
        'rests': rests,
        'feel': feel,
        'note': note,
        'restStartedAt': jDateOut(restStartedAt),
        'restTargetSec': restTargetSec,
      };
}

/// A logged performance on an exercise (e.g. "Pull-ups 15 reps", "5k run 24:30").
class PersonalRecord {
  final String id;
  String exercise;
  double value;
  String unit; // reps, kg, s, km, min
  bool lowerIsBetter; // e.g. run time
  DateTime date;
  String? sessionId;

  PersonalRecord({
    required this.id,
    required this.exercise,
    required this.value,
    this.unit = 'reps',
    this.lowerIsBetter = false,
    required this.date,
    this.sessionId,
  });

  factory PersonalRecord.fromJson(Map<String, dynamic> j) => PersonalRecord(
        id: j['id'],
        exercise: jStr(j['exercise']),
        value: jNum(j['value']),
        unit: jStr(j['unit'], 'reps'),
        lowerIsBetter: jBool(j['lowerIsBetter']),
        date: jDate(j['date']) ?? DateTime.now(),
        sessionId: j['sessionId'],
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'exercise': exercise,
        'value': value,
        'unit': unit,
        'lowerIsBetter': lowerIsBetter,
        'date': jDateOut(date),
        'sessionId': sessionId,
      };
}

// ───────────────────────────── Prayer ─────────────────────────────

enum Salah { fajr, dhuhr, asr, maghrib, isha }

enum PrayerMark { none, onTime, late, missed, jamaah, qada }

/// Voluntary prayers that can be ticked each day (key, rak'ahs).
const nawafilKinds = <(String, int)>[
  ('fajrSunnah', 2),
  ('duha', 2),
  ('dhuhrBefore', 4),
  ('dhuhrAfter', 2),
  ('maghribAfter', 2),
  ('ishaAfter', 2),
  ('witr', 1),
  ('qiyam', 2),
];

/// One record per day. id = 'prayer-yyyy-MM-dd'.
class PrayerDay {
  final String id;
  final String day; // dayKey
  Map<Salah, PrayerMark> marks;
  /// Where each prayer was performed: 'mosque' | 'home' | 'work' | 'other' | any custom label.
  Map<Salah, String> places;
  /// When each prayer was actually prayed ("HH:mm"), recorded when it is marked.
  Map<Salah, String> times;
  /// Voluntary prayers done that day (keys of [nawafilKinds]).
  Set<String> nawafil;

  PrayerDay({required this.day, Map<Salah, PrayerMark>? marks, Map<Salah, String>? places, Map<Salah, String>? times, Set<String>? nawafil})
      : id = 'prayer-$day',
        marks = marks ?? {},
        places = places ?? {},
        times = times ?? {},
        nawafil = nawafil ?? {};

  String? place(Salah s) => places[s];
  int get mosqueCount => Salah.values.where((s) => prayed(s) && (places[s] == 'mosque' || mark(s) == PrayerMark.jamaah)).length;

  PrayerMark mark(Salah s) => marks[s] ?? PrayerMark.none;
  bool prayed(Salah s) => const {PrayerMark.onTime, PrayerMark.late, PrayerMark.jamaah, PrayerMark.qada}.contains(mark(s));
  int get prayedCount => Salah.values.where(prayed).length;
  int get onTimeCount => Salah.values.where((s) => mark(s) == PrayerMark.onTime || mark(s) == PrayerMark.jamaah).length;

  factory PrayerDay.fromJson(Map<String, dynamic> j) => PrayerDay(
        day: jStr(j['day']),
        marks: {
          for (final s in Salah.values)
            if (j[s.name] != null) s: jEnum(PrayerMark.values, j[s.name], PrayerMark.none),
        },
        places: {
          for (final s in Salah.values)
            if (j['${s.name}_at'] != null) s: j['${s.name}_at'] as String,
        },
        times: {
          for (final s in Salah.values)
            if (j['${s.name}_t'] != null) s: j['${s.name}_t'] as String,
        },
        nawafil: jStr(j['nawafil']).split(',').where((x) => x.isNotEmpty).toSet(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'day': day,
        for (final e in marks.entries) e.key.name: e.value.name,
        for (final e in places.entries) '${e.key.name}_at': e.value,
        for (final e in times.entries) '${e.key.name}_t': e.value,
        if (nawafil.isNotEmpty) 'nawafil': nawafil.join(','),
      };
}

// ────────────────────────────── Sleep ──────────────────────────────

class SleepLog {
  final String id;
  DateTime bed;
  DateTime? wake;
  int quality; // 1..5, 0 unrated
  String note;
  bool auto; // detected automatically (screen-off heuristic)

  SleepLog({required this.id, required this.bed, this.wake, this.quality = 0, this.note = '', this.auto = false});

  Duration get duration => (wake ?? DateTime.now()).difference(bed);
  bool get isOpen => wake == null;

  /// The calendar night this sleep belongs to (the day you woke up).
  DateTime get nightOf => dateOnly(wake ?? bed.add(const Duration(hours: 8)));

  factory SleepLog.fromJson(Map<String, dynamic> j) => SleepLog(
        id: j['id'],
        bed: jDate(j['bed']) ?? DateTime.now(),
        wake: jDate(j['wake']),
        quality: jInt(j['quality']),
        note: jStr(j['note']),
        auto: jBool(j['auto']),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'bed': jDateOut(bed),
        'wake': jDateOut(wake),
        'quality': quality,
        'note': note,
        'auto': auto,
      };
}

// ──────────────────────────── Calendar ────────────────────────────

enum EventKind { event, focus, meeting, personal, reminder }

class CalEvent {
  final String id;
  String title;
  DateTime start;
  DateTime end;
  bool allDay;
  EventKind kind;
  int color;
  String notes;
  Recurrence recurrence;
  int remindMin; // minutes before, -1 = none
  Area area;

  CalEvent({
    required this.id,
    required this.title,
    required this.start,
    required this.end,
    this.allDay = false,
    this.kind = EventKind.event,
    this.color = 3,
    this.notes = '',
    this.recurrence = Recurrence.none,
    this.remindMin = 10,
    this.area = Area.life,
  });

  bool occursOn(DateTime day) {
    final d = dateOnly(day);
    final s = dateOnly(start);
    if (d.isBefore(s)) return false;
    switch (recurrence) {
      case Recurrence.none:
        return !d.isAfter(dateOnly(end));
      case Recurrence.daily:
        return true;
      case Recurrence.weekdays:
        return d.weekday <= 5;
      case Recurrence.weekly:
        return d.weekday == start.weekday;
    }
  }

  /// Concrete start/end for an occurrence on [day].
  (DateTime, DateTime) occurrence(DateTime day) {
    if (recurrence == Recurrence.none) return (start, end);
    final s = DateTime(day.year, day.month, day.day, start.hour, start.minute);
    return (s, s.add(end.difference(start)));
  }

  factory CalEvent.fromJson(Map<String, dynamic> j) => CalEvent(
        id: j['id'],
        title: jStr(j['title']),
        start: jDate(j['start']) ?? DateTime.now(),
        end: jDate(j['end']) ?? DateTime.now(),
        allDay: jBool(j['allDay']),
        kind: jEnum(EventKind.values, j['kind'], EventKind.event),
        color: jInt(j['color'], 3),
        notes: jStr(j['notes']),
        recurrence: jEnum(Recurrence.values, j['recurrence'], Recurrence.none),
        remindMin: jInt(j['remindMin'], 10),
        area: jEnum(Area.values, j['area'], Area.life),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'start': jDateOut(start),
        'end': jDateOut(end),
        'allDay': allDay,
        'kind': kind.name,
        'color': color,
        'notes': notes,
        'recurrence': recurrence.name,
        'remindMin': remindMin,
        'area': area.name,
      };
}

// ─────────────────────────── Day log & Ideal self ───────────────────────────

/// Manual daily metrics that the app cannot measure itself
/// (social-media minutes, deep-work minutes, wake time, custom metrics…).
/// One record per day, id = 'daylog-yyyy-MM-dd'.
class DayLog {
  final String id;
  final String day;
  Map<String, double> values; // metric key -> value
  String note;

  DayLog({required this.day, Map<String, double>? values, this.note = ''})
      : id = 'daylog-$day',
        values = values ?? {};

  double? value(String key) => values[key];

  factory DayLog.fromJson(Map<String, dynamic> j) => DayLog(
        day: jStr(j['day']),
        values: jMap(j['values']).map((k, v) => MapEntry(k, (v as num).toDouble())),
        note: jStr(j['note']),
      );

  Map<String, dynamic> toJson() => {'id': id, 'day': day, 'values': values, 'note': note};
}

/// One standard of the "ideal self" (e.g. "5 prayers at the mosque",
/// "≤ 10 min social media", "wake at 05:00"). [metric] is either a built-in
/// key computed from app data (see features/rival/rival_metrics.dart) or
/// 'custom:<id>' read from the DayLog.
class IdealStandard {
  final String id;
  String title;
  String metric;
  double target;
  String unit;
  bool lowerIsBetter;
  bool enabled;
  String icon;
  double order;

  IdealStandard({
    required this.id,
    required this.title,
    required this.metric,
    required this.target,
    this.unit = '',
    this.lowerIsBetter = false,
    this.enabled = true,
    this.icon = 'target',
    this.order = 0,
  });

  bool get isCustom => metric.startsWith('custom:');

  factory IdealStandard.fromJson(Map<String, dynamic> j) => IdealStandard(
        id: j['id'],
        title: jStr(j['title']),
        metric: jStr(j['metric']),
        target: jNum(j['target']),
        unit: jStr(j['unit']),
        lowerIsBetter: jBool(j['lowerIsBetter']),
        enabled: jBool(j['enabled'], true),
        icon: jStr(j['icon'], 'target'),
        order: jNum(j['order']),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'metric': metric,
        'target': target,
        'unit': unit,
        'lowerIsBetter': lowerIsBetter,
        'enabled': enabled,
        'icon': icon,
        'order': order,
      };
}
