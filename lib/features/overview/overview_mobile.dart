import '../../features/tutorial/tutorial_target.dart';
import '../../logic/hijri.dart';
import '../../ui/kit/kit.dart';
import 'overview_logic.dart';
import 'widgets/overview_cards.dart';
import 'widgets/overview_common.dart';
import '../rival/race_card.dart';

class OverviewMobileView extends StatelessWidget {
  const OverviewMobileView({super.key});

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.app;
    final now = DateTime.now();
    final lang = app.settings.lang;
    final hijri = HijriDate.fromGregorian(now);
    final xp = app.xp;
    final day = today();
    final tasks = tasksForDay(app.tasks.all, day);
    final shown = tasks.take(6).toList();

    final avatar = TutorialTarget(id: 'home.avatar', circle: true, child: Pressable(
      onTap: () => Nav.goTo(context, Section.settings),
      child: ProgressRing(
        value: xp.progress,
        size: 44,
        stroke: 3.5,
        center: Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: c.pillDone, shape: BoxShape.circle),
          child: Text(
            app.settings.name.isEmpty ? '?' : app.settings.name.characters.first.toUpperCase(),
            style: NzText.bodyStrong.copyWith(color: c.pillDoneText),
          ),
        ),
      ),
    ));

    final blocks = <Widget>[
      _Hero(),
      const TutorialTarget(id: 'home.chips', child: _StatChips()),
      Panel(
        title: t('common.today'),
        subtitle: t('overview.nOfN', {'a': tasks.where((x) => x.isDoneOn(day)).length, 'b': tasks.length}),
        trailing: Pressable(
          onTap: () => Nav.goTo(context, Section.tasks),
          child: Text(t('common.seeAll'), style: NzText.smallStrong.copyWith(color: c.accent)),
        ),
        child: shown.isEmpty
            ? Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Center(child: Text(t('overview.nothingToday'), style: NzText.small.copyWith(color: c.textMuted))),
              )
            : Column(children: [for (final x in shown) TaskRow(key: ValueKey(x.id), task: x)]),
      ),
      const HabitsTodayCard(),
      _BudgetMini(),
      const TrainingWeekCard(),
      const SleepCard(toggle: true),
    ];

    return MobileScroll(children: [
      MobileHeader(
        title: '${t(greetingKey(now))}, ${app.settings.name}',
        subtitle: '${longDate(now, lang)} · ${hijri.day} ${hijri.monthName}',
        actions: [avatar],
      ),
      for (var i = 0; i < blocks.length; i++)
        Padding(padding: const EdgeInsets.only(bottom: Nz.s3), child: FadeIn(index: i, child: blocks[i])),
    ]);
  }
}

/// Amber hero: day score ring + you vs your best version + left in budget.
class _Hero extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final score = lifeScore(today(), habits: app.habits.all.where((h) => !h.archived).toList(), tasks: app.tasks.all, prayerDay: app.prayerDay);
    final (from, to) = app.currentBudgetPeriod;
    final left = app.settings.monthlyBudget - sumTxns(app.txns.all, TxnType.expense, from, to);
    final inkMuted = Colors.black.withValues(alpha: 0.6);
    return Container(
      padding: const EdgeInsets.all(Nz.s4),
      decoration: BoxDecoration(gradient: NzColors.of(context).accentGradient, borderRadius: BorderRadius.circular(Nz.r4)),
      child: Column(children: [
        Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          TutorialTarget(
            id: 'home.score',
            circle: true,
            child: Pressable(
            onTap: () => Nav.goTo(context, Section.habits),
            child: ProgressRing(
              value: score / 100,
              size: 92,
              stroke: 9,
              color: Colors.black,
              center: Column(mainAxisSize: MainAxisSize.min, children: [
                AnimatedNumber(value: score, format: (v) => v.round().toString(), style: NzText.number(28).copyWith(color: Colors.black)),
                Text(t('overview.dayScore'), style: NzText.tiny.copyWith(color: inkMuted, fontSize: 10)),
              ]),
            ),
          ),
          ),
          const SizedBox(width: 20),
          const Expanded(child: TutorialTarget(id: 'home.race', child: RaceCard(onAccent: true))),
        ]),
        const SizedBox(height: 14),
        TutorialTarget(
          id: 'home.left',
          child: Pressable(
          onTap: () => Nav.goTo(context, Section.budget),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.82), borderRadius: BorderRadius.circular(Nz.r2)),
            child: Row(children: [
              Expanded(child: Text(t('overview.leftToSpend'), style: NzText.small.copyWith(color: Colors.white70))),
              AnimatedNumber(value: left, format: (v) => money(v, currency: app.settings.currency), style: NzText.number(20).copyWith(color: Colors.white)),
            ]),
          ),
        ),
        ),
      ]),
    );
  }
}

/// Horizontal quick stats, each navigates to its section.
class _StatChips extends StatelessWidget {
  const _StatChips();
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.app;
    final day = today();
    final tasks = tasksForDay(app.tasks.all, day);
    final (hd, hu) = habitsDay(app.habits.all.where((h) => !h.archived).toList(), day);
    final pd = app.prayerDay(day).prayedCount;
    final wk = workoutsThisWeek(app.workouts.all).length;
    final streak = perfectDayStreak(app.habits.all.where((h) => !h.archived).toList());
    final items = <(IconData, String, String, Section)>[
      (Icons.check_circle_outline_rounded, '${tasks.where((x) => x.isDoneOn(day)).length}/${tasks.length}', t('nav.tasks'), Section.tasks),
      (Icons.local_fire_department_rounded, '$hd/$hu', t('nav.habits'), Section.habits),
      (Icons.fitness_center_rounded, '$wk/4', t('nav.training'), Section.training),
      (Icons.bolt_rounded, '$streak', t('overview.streak'), Section.habits),
      (Icons.mosque_outlined, '$pd/5', t('nav.prayer'), Section.prayer),
    ];
    return SizedBox(
      height: 76,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final (icon, v, label, sec) = items[i];
          return Pressable(
            onTap: () => Nav.goTo(context, sec),
            child: Container(
              width: 104,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: c.panel, borderRadius: BorderRadius.circular(Nz.r3), border: Border.all(color: c.border)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Row(children: [
                  Icon(icon, size: 14, color: c.textMuted),
                  const SizedBox(width: 5),
                  Expanded(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: NzText.tiny.copyWith(color: c.textMuted))),
                ]),
                Text(v, style: NzText.number(22).copyWith(color: c.text)),
              ]),
            ),
          );
        },
      ),
    );
  }
}

/// Budget mini: spent vs monthly budget line.
class _BudgetMini extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.app;
    final (from, to) = app.currentBudgetPeriod;
    final spent = sumTxns(app.txns.all, TxnType.expense, from, to);
    final budget = app.settings.monthlyBudget;
    final cur = app.settings.currency;
    final ratio = budget <= 0 ? 0.0 : spent / budget;
    return Panel(
      onTap: () => Nav.goTo(context, Section.budget),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.account_balance_wallet_outlined, size: 16, color: c.textMuted),
          const SizedBox(width: 6),
          Expanded(child: Text(t('overview.budget'), style: NzText.smallStrong.copyWith(color: c.textMuted))),
          Text(pct(ratio), style: NzText.smallStrong.copyWith(color: ratio > 1 ? c.danger : c.text)),
        ]),
        const SizedBox(height: 10),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          AnimatedNumber(value: spent, format: (v) => money(v, currency: cur), style: NzText.number(24).copyWith(color: c.text)),
          const SizedBox(width: 6),
          Padding(
            padding: const EdgeInsets.only(bottom: 2),
            child: Text('/ ${money(budget, currency: cur)}', style: NzText.small.copyWith(color: c.textFaint)),
          ),
        ]),
        const SizedBox(height: 12),
        ProgressLine(value: ratio, height: 6, color: ratio > 1 ? c.danger : null),
      ]),
    );
  }
}
