import '../../ui/kit/kit.dart';

const builtInPlaces = ['mosque', 'home', 'work', 'other'];

IconData placeIcon(String key) => switch (key) {
      'mosque' => Icons.mosque_rounded,
      'home' => Icons.home_rounded,
      'work' => Icons.work_rounded,
      'other' => Icons.more_horiz_rounded,
      _ => Icons.place_rounded,
    };

String placeLabel(String key) => builtInPlaces.contains(key) ? t('prayer.place.$key') : key;

/// Asks for a new custom place label and stores it in settings.prayerPlaces.
Future<void> addPrayerPlace(BuildContext context) async {
  final app = context.appRead;
  final ctrl = TextEditingController();
  void save(BuildContext ctx) {
    final v = ctrl.text.trim();
    if (v.isNotEmpty && !builtInPlaces.contains(v.toLowerCase()) && !app.settings.prayerPlaces.contains(v)) {
      app.updateSettings((s) => s.prayerPlaces = [...s.prayerPlaces, v]);
    }
    Navigator.of(ctx).pop();
  }

  await showNzSheet(
    context,
    title: t('prayer.place.add'),
    builder: (ctx) => Padding(
      padding: const EdgeInsets.fromLTRB(Nz.s5, Nz.s2, Nz.s5, Nz.s5),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        NzField(controller: ctrl, hint: t('prayer.place.hint'), autofocus: true, icon: Icons.place_rounded, onSubmit: (_) => save(ctx)),
        const SizedBox(height: Nz.s3),
        NzButton(label: t('common.add'), kind: BtnKind.primary, expand: true, onTap: () => save(ctx)),
      ]),
    ),
  );
  ctrl.dispose();
}

Future<void> removePrayerPlace(BuildContext context, String label) async {
  final app = context.appRead;
  final ok = await confirm(context, t('prayer.place.remove', {'name': label}), body: t('prayer.place.removeBody'), ok: t('common.delete'), danger: true);
  if (ok) app.updateSettings((s) => s.prayerPlaces = s.prayerPlaces.where((p) => p != label).toList());
}

/// Compact "where did I pray" chips for one prayer. Tap = set, tap again = clear, long-press custom = remove.
class PlaceChips extends StatelessWidget {
  final DateTime day;
  final Salah salah;
  final bool enabled;
  const PlaceChips({super.key, required this.day, required this.salah, required this.enabled});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final cur = app.prayerDay(day).place(salah);
    final custom = app.settings.prayerPlaces;
    final keys = [...builtInPlaces, ...custom];
    // a place that was deleted from settings but is still stored on this day stays visible
    if (cur != null && !keys.contains(cur)) keys.add(cur);
    return Wrap(spacing: 6, runSpacing: 6, children: [
      for (final k in keys)
        _PlaceChip(
          icon: placeIcon(k),
          label: placeLabel(k),
          selected: cur == k,
          enabled: enabled,
          onTap: () {
            app.setPrayerPlace(day, salah, cur == k ? null : k);
            app.platform.haptic();
          },
          onLongPress: custom.contains(k) ? () => removePrayerPlace(context, k) : null,
        ),
      _PlaceChip(icon: Icons.add_rounded, label: null, selected: false, enabled: true, onTap: () => addPrayerPlace(context)),
    ]);
  }
}

class _PlaceChip extends StatelessWidget {
  final IconData icon;
  final String? label;
  final bool selected, enabled;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  const _PlaceChip({required this.icon, required this.label, required this.selected, required this.enabled, required this.onTap, this.onLongPress});

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final fg = selected ? c.pillDoneText : c.textMuted;
    return Pressable(
      onTap: enabled ? onTap : null,
      onLongPress: enabled ? onLongPress : null,
      scale: 0.93,
      child: AnimatedOpacity(
        duration: Nz.fast,
        opacity: enabled ? 1 : 0.35,
        child: AnimatedContainer(
          duration: Nz.fast,
          curve: Nz.ease,
          padding: EdgeInsets.symmetric(horizontal: label == null ? 8 : 10, vertical: 6),
          decoration: BoxDecoration(
            color: selected ? c.pillDone : c.panel,
            borderRadius: BorderRadius.circular(Nz.rPill),
            border: Border.all(color: selected ? c.pillDone : c.border),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 14, color: fg),
            if (label != null) ...[
              const SizedBox(width: 5),
              Text(label!, style: NzText.tiny.copyWith(color: fg, fontWeight: FontWeight.w600)),
            ],
          ]),
        ),
      ),
    );
  }
}
