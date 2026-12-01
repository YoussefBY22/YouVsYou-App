import '../../ui/kit/kit.dart';
import 'live_session_page.dart';
import 'session_sheets.dart';

/// Pick a workout type and start a live session (or open the live one).
Future<void> openWorkoutLauncher(BuildContext context) async {
  final app = context.appRead;
  final live = app.liveWorkout;
  if (live != null) {
    await Nav.push(context, LiveSessionPage(sessionId: live.id));
    return;
  }
  final picked = await showNzSheet<String>(context, title: t('training.startTitle'), builder: (_) => const _TypeGrid());
  if (picked == null || !context.mounted) return;
  final s = app.startWorkout(picked);
  await Nav.push(context, LiveSessionPage(sessionId: s.id));
}

class _TypeGrid extends StatelessWidget {
  const _TypeGrid();
  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = NzColors.of(context);
    final types = app.workoutTypes.all.where((x) => !x.archived).toList()..sort((a, b) => a.order.compareTo(b.order));
    return GridView.count(
      crossAxisCount: MediaQuery.sizeOf(context).width > 520 ? 4 : 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 0.95,
      children: [
        for (var i = 0; i < types.length; i++)
          FadeIn(
            index: i,
            child: Pressable(
              onTap: () => Navigator.of(context).pop(types[i].id),
              child: Container(
                decoration: BoxDecoration(color: c.panelAlt, borderRadius: BorderRadius.circular(Nz.r3), border: Border.all(color: c.border)),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  IconTile(iconKey: types[i].icon, color: paletteColor(types[i].color), size: 46),
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Text(types[i].name, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: NzText.smallStrong.copyWith(color: c.text)),
                  ),
                ]),
              ),
            ),
          ),
        Pressable(
          onTap: () => showTypeEditor(context),
          child: Container(
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(Nz.r3), border: Border.all(color: c.border)),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.add_rounded, color: c.textMuted, size: 26),
              const SizedBox(height: 8),
              Text(t('training.customType'), textAlign: TextAlign.center, style: NzText.small.copyWith(color: c.textMuted)),
            ]),
          ),
        ),
      ],
    );
  }
}
