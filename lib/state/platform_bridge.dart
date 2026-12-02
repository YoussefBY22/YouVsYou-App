import 'dart:async';

import '../core/i18n/i18n.dart';
import '../core/platform/platform_services.dart';
import '../core/utils/dates.dart';
import '../core/utils/format.dart';
import '../data/models/models.dart';
import '../logic/prayer_times.dart';
import '../logic/stats.dart';
import 'app_state.dart';

/// Turns app data into OS-level things: scheduled notifications, Android home
/// widgets, widget/notification actions and the daily email digest.
class PlatformBridge {
  final PlatformServices platform;
  AppState? _app;
  StreamSubscription<String>? _sub;
  Timer? _minute;
  String _lastSignature = '';

  /// Optional email sender (wired to EmailJS by the settings feature).
  static Future<void> Function(AppState app, String subject, String message)? emailSender;

  PlatformBridge(this.platform);

  void attach(AppState app) {
    _app = app;
    app.onDataChanged.add(refresh);
    _sub = platform.actions.listen(_onAction);
    platform.initNotifications();
    _minute = Timer.periodic(const Duration(minutes: 5), (_) {
      if (_app != null && _app!.ready) {
        _updateWidgets(_app!);
        _maybeEmailDigest(_app!);
      }
    });
  }

  void dispose() {
    _sub?.cancel();
    _minute?.cancel();
  }

  void _onAction(String a) {
    final app = _app;
    if (app == null) return;
    switch (a) {
      case 'action:sleep':
        app.openSleep == null ? app.goToBed() : app.wakeUp();
      case 'action:wake':
        app.wakeUp();
    }
  }

  void refresh(AppState app) {
    _updateWidgets(app);
    final notes = buildSchedule(app, DateTime.now());
    final sig = notes.map((n) => '${n.id}@${n.at.millisecondsSinceEpoch}').join(',');
    if (sig != _lastSignature) {
      _lastSignature = sig;
      platform.schedule(notes);
    }
    _maybeEmailDigest(app);
  }

  // ───────────────────────── notifications ─────────────────────────

  static int _id(String key) => key.hashCode & 0x7fffffff;

  static List<ScheduledNote> buildSchedule(AppState app, DateTime now) {
    final s = app.settings;
    final out = <ScheduledNote>[];
    final calc = app.prayerCalc;

    for (var d = 0; d < 3; d++) {
      final day = dateOnly(now).add(Duration(days: d));
      final times = calc.compute(day);
      final tomorrow = calc.compute(day.add(const Duration(days: 1)));
      final pd = app.prayerDay(day);
      if (s.prayerNotify) {
        for (final slot in PrayerTimes.obligatory) {
          final salah = Salah.values[PrayerTimes.obligatory.indexOf(slot)];
          final name = (slot == PrayerSlot.dhuhr && day.weekday == DateTime.friday) ? t('prayer.jumuah') : t('prayer.${slot.name}');
          out.add(ScheduledNote(
            id: _id('p-${dayKey(day)}-${slot.name}'),
            title: name,
            body: '${hm(times[slot])} — ${I18n.lang == 'fr' ? "c'est l'heure de la prière" : 'it is time to pray'}',
            at: times[slot],
            channel: 'prayer',
          ));
          // reminder before the window closes, only if not yet marked
          if (s.prayerPreNotifyMin > 0 && !pd.prayed(salah)) {
            final end = times.windowEnd(slot, tomorrow);
            out.add(ScheduledNote(
              id: _id('pe-${dayKey(day)}-${slot.name}'),
              title: I18n.lang == 'fr' ? '$name se termine bientôt' : '$name ends soon',
              body: I18n.lang == 'fr' ? 'Encore ${s.prayerPreNotifyMin} min' : '${s.prayerPreNotifyMin} min left',
              at: end.subtract(Duration(minutes: s.prayerPreNotifyMin)),
              channel: 'prayer',
            ));
          }
        }
      }

      // timed tasks
      for (final task in app.tasks.all) {
        if (!task.hasTime || task.due == null) continue;
        if (!task.occursOn(day) || task.isDoneOn(day)) continue;
        final at = DateTime(day.year, day.month, day.day, task.due!.hour, task.due!.minute);
        out.add(ScheduledNote(id: _id('t-${task.id}-${dayKey(day)}'), title: task.title, body: hm(at), at: at.subtract(const Duration(minutes: 5)), channel: 'tasks'));
      }

      // events
      for (final e in app.events.all) {
        if (e.remindMin < 0 || e.allDay || !e.occursOn(day)) continue;
        final (start, _) = e.occurrence(day);
        if (!sameDay(start, day)) continue;
        out.add(ScheduledNote(
          id: _id('e-${e.id}-${dayKey(day)}'),
          title: e.title,
          body: '${hm(start)}${e.remindMin > 0 ? ' · ${e.remindMin} min' : ''}',
          at: start.subtract(Duration(minutes: e.remindMin)),
          channel: 'tasks',
        ));
      }

      // habits with reminder
      for (final h in app.habits.all) {
        final r = h.reminder;
        if (h.archived || r == null || !h.isDueOn(day) || h.doneOn(day)) continue;
        final p = r.split(':');
        if (p.length != 2) continue;
        final at = DateTime(day.year, day.month, day.day, int.tryParse(p[0]) ?? 9, int.tryParse(p[1]) ?? 0);
        out.add(ScheduledNote(id: _id('h-${h.id}-${dayKey(day)}'), title: h.name, body: I18n.lang == 'fr' ? 'Garde ta série 🔥' : 'Keep your streak going', at: at, channel: 'habits'));
      }

      // morning digest & evening review
      if (s.dailyDigest) {
        final at = _at(day, s.digestTime);
        out.add(ScheduledNote(id: _id('dg-${dayKey(day)}'), title: I18n.lang == 'fr' ? 'Ton plan du jour' : 'Your plan for today', body: digestLine(app, day), at: at, channel: 'digest'));
      }
      if (s.eveningReview) {
        final at = _at(day, s.eveningTime);
        out.add(ScheduledNote(
          id: _id('ev-${dayKey(day)}'),
          title: I18n.lang == 'fr' ? 'Bilan du soir' : 'Evening review',
          body: I18n.lang == 'fr' ? 'Coche tes habitudes et note tes dépenses.' : 'Check your habits and log today’s spending.',
          at: at,
          channel: 'digest',
        ));
      }
      // bedtime nudge
      out.add(ScheduledNote(
        id: _id('bed-${dayKey(day)}'),
        title: I18n.lang == 'fr' ? 'Heure de dormir' : 'Bedtime',
        body: I18n.lang == 'fr' ? 'Appuie sur « Je vais dormir » pour suivre ton sommeil.' : 'Tap “Going to sleep” to track your night.',
        at: _at(day, s.sleepGoal),
        channel: 'digest',
      ));
    }
    return out.where((n) => n.at.isAfter(now)).toList();
  }

  static DateTime _at(DateTime day, String hhmm) {
    final p = hhmm.split(':');
    return DateTime(day.year, day.month, day.day, int.tryParse(p.first) ?? 8, p.length > 1 ? int.tryParse(p[1]) ?? 0 : 0);
  }

  /// "5 tasks · 2 events · Fajr 05:41 · 4 habits"
  static String digestLine(AppState app, DateTime day) {
    final tasks = tasksForDay(app.tasks.all, day).where((x) => !x.isDoneOn(day)).length;
    final events = app.events.all.where((e) => e.occursOn(day)).length;
    final (_, due) = habitsDay(app.habits.all, day);
    final fr = I18n.lang == 'fr';
    return [
      fr ? '$tasks tâches' : '$tasks tasks',
      if (events > 0) fr ? '$events événements' : '$events events',
      fr ? '$due habitudes' : '$due habits',
    ].join(' · ');
  }

  // ───────────────────────── widgets ─────────────────────────

  static WidgetPayload buildWidgetPayload(AppState app, DateTime now) {
    final day = dateOnly(now);
    final list = tasksForDay(app.tasks.all, day);
    final (slot, at) = app.prayerCalc.next(now);
    final times = app.prayerCalc.compute(day);
    final pd = app.prayerDay(day);
    final (hd, ht) = habitsDay(app.habits.all, day);
    final (pStart, pEnd) = app.currentBudgetPeriod;
    final spentPeriod = sumTxns(app.txns.all, TxnType.expense, pStart, pEnd);
    return WidgetPayload(
      todayTasks: [
        for (final x in list)
          {
            'id': x.id,
            'title': x.title,
            'done': x.isDoneOn(day),
            'time': x.hasTime && x.due != null ? hm(x.due!) : '',
            'project': app.projects.byId(x.projectId)?.name ?? '',
            'high': x.priority >= 2,
          },
      ],
      nextPrayerName: t('prayer.${slot.name}'),
      nextPrayerAt: at,
      prayerTimes: [
        for (final s in PrayerTimes.obligatory)
          {'name': t('prayer.${s.name}'), 'time': hm(times[s]), 'done': pd.prayed(Salah.values[PrayerTimes.obligatory.indexOf(s)])},
      ],
      habitsDone: hd,
      habitsTotal: ht,
      tasksDone: list.where((x) => x.isDoneOn(day)).length,
      tasksTotal: list.length,
      spentToday: sumTxns(app.txns.all, TxnType.expense, day, day),
      leftThisMonth: app.settings.monthlyBudget - spentPeriod,
      currency: app.settings.currency,
      streak: perfectDayStreak(app.habits.all),
      projects: [
        for (final p in (app.projects.all.where((p) => !p.archived && p.status != ProjectStatus.done).toList()
              ..sort((a, b) => projectProgress(b, app.tasks.all).compareTo(projectProgress(a, app.tasks.all))))
            .take(4))
          {
            'name': p.name,
            'pct': (projectProgress(p, app.tasks.all) * 100).round(),
            'next': (app.tasks.all.where((x) => x.projectId == p.id && !x.isClosed && app.blockersOf(x).isEmpty).toList()
                      ..sort((a, b) => (a.due ?? DateTime(9999)).compareTo(b.due ?? DateTime(9999))))
                    .firstOrNull
                    ?.title ??
                '',
          },
      ],
    );
  }

  void _updateWidgets(AppState app) {
    try {
      platform.updateWidgets(buildWidgetPayload(app, DateTime.now()));
    } catch (_) {}
  }

  // ───────────────────────── email digest ─────────────────────────

  Future<void> _maybeEmailDigest(AppState app) async {
    final s = app.settings;
    final send = emailSender;
    if (!s.emailDigest || send == null || !app.secrets.emailReady || s.email.isEmpty) return;
    final now = DateTime.now();
    if (now.isBefore(_at(now, s.digestTime))) return;
    final key = 'digest_sent_${dayKey(now)}';
    if (await platform.secureRead('digest_last') == key) return;
    await platform.secureWrite('digest_last', key);
    try {
      await send(app, I18n.lang == 'fr' ? 'You vs You — ton plan du ${shortDate(now, 'fr')}' : 'You vs You — your plan for ${shortDate(now, 'en')}', emailBody(app, now));
    } catch (_) {
      await platform.secureWrite('digest_last', '');
    }
  }

  /// Plain-text daily email: tasks, events, prayers, habits, budget.
  static String emailBody(AppState app, DateTime now) {
    final day = dateOnly(now);
    final b = StringBuffer();
    final times = app.prayerCalc.compute(day);
    b.writeln(longDate(now, I18n.lang));
    b.writeln();
    b.writeln('TASKS');
    for (final x in tasksForDay(app.tasks.all, day)) {
      b.writeln('${x.isDoneOn(day) ? '[x]' : '[ ]'} ${x.hasTime && x.due != null ? '${hm(x.due!)} ' : ''}${x.title}${x.priority >= 2 ? ' (!)' : ''}');
    }
    final ev = app.events.all.where((e) => e.occursOn(day)).toList();
    if (ev.isNotEmpty) {
      b.writeln();
      b.writeln('EVENTS');
      for (final e in ev) {
        final (s, en) = e.occurrence(day);
        b.writeln('${e.allDay ? 'all day' : '${hm(s)}–${hm(en)}'}  ${e.title}');
      }
    }
    b.writeln();
    b.writeln('PRAYER');
    b.writeln(PrayerTimes.obligatory.map((s) => '${t('prayer.${s.name}')} ${hm(times[s])}').join('  ·  '));
    b.writeln();
    b.writeln('HABITS');
    for (final h in app.habits.all.where((h) => !h.archived && h.isDueOn(day))) {
      b.writeln('- ${h.name} (${habitStreak(h)}-day streak)');
    }
    final (ps, pe) = app.currentBudgetPeriod;
    final spent = sumTxns(app.txns.all, TxnType.expense, ps, pe);
    b.writeln();
    b.writeln('BUDGET: ${money(app.settings.monthlyBudget - spent, currency: app.settings.currency)} left this month');
    return b.toString();
  }
}
