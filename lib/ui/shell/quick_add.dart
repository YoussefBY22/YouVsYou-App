import '../../features/budget/txn_editor.dart';
import '../../features/calendar/event_editor.dart';
import '../../features/goals/goal_editor.dart';
import '../../features/habits/habit_editor.dart';
import '../../features/projects/project_editor.dart';
import '../../features/projects/voice_capture.dart';
import '../../features/tasks/task_editor.dart';
import '../../features/training/workout_launcher.dart';
import '../kit/kit.dart';

/// Global "+ New" menu (FAB on mobile, top-bar button on desktop).
Future<void> showQuickAdd(BuildContext context) async {
  final app = context.appRead;
  final asleep = app.openSleep != null;
  final items = <(IconData, String, Color, Future<void> Function(BuildContext))>[
    (Icons.check_box_outlined, t('quick.task'), Nz.palette[0], (c) => showTaskEditor(c)),
    (Icons.remove_circle_outline_rounded, t('quick.expense'), Nz.palette[1], (c) => showTxnEditor(c)),
    (Icons.mic_none_rounded, t('quick.voice'), Nz.palette[5], (c) => showVoiceCapture(c)),
    (Icons.fitness_center_rounded, t('quick.workout'), Nz.palette[4], (c) => openWorkoutLauncher(c)),
    (Icons.event_outlined, t('quick.event'), Nz.palette[3], (c) => showEventEditor(c)),
    (Icons.add_circle_outline_rounded, t('quick.income'), Nz.palette[7], (c) => showTxnEditor(c, type: TxnType.income)),
    (Icons.folder_open_rounded, t('quick.project'), Nz.palette[2], (c) => showProjectEditor(c)),
    (Icons.local_fire_department_rounded, t('quick.habit'), Nz.palette[6], (c) => showHabitEditor(c)),
    (Icons.flag_outlined, t('quick.goal'), Nz.palette[8], (c) => showGoalEditor(c)),
    (
      asleep ? Icons.wb_sunny_outlined : Icons.bedtime_outlined,
      asleep ? t('quick.wake') : t('quick.sleep'),
      Nz.palette[9],
      (c) async {
        final a = c.appRead;
        asleep ? a.wakeUp() : a.goToBed();
      }
    ),
  ];
  final picked = await showNzSheet<Future<void> Function(BuildContext)>(
    context,
    title: t('quick.title'),
    builder: (ctx) {
      final c = NzColors.of(ctx);
      return LayoutBuilder(builder: (ctx, box) {
        final cols = box.maxWidth > 420 ? 5 : 4;
        return GridView.count(
          crossAxisCount: cols,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 0.86,
          children: [
            for (var i = 0; i < items.length; i++)
              FadeIn(
                index: i,
                child: Pressable(
                  onTap: () => Navigator.of(ctx).pop(items[i].$4),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Container(
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(color: items[i].$3.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(18)),
                      child: Icon(items[i].$1, color: items[i].$3, size: 24),
                    ),
                    const SizedBox(height: 6),
                    Text(items[i].$2, textAlign: TextAlign.center, maxLines: 2, style: NzText.tiny.copyWith(color: c.text)),
                  ]),
                ),
              ),
          ],
        );
      });
    },
  );
  if (picked != null && context.mounted) await picked(context);
}
