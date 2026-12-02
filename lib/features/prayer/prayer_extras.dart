import '../../ui/kit/kit.dart';

/// Voluntary prayers of the day: one tap each.
class NawafilCard extends StatelessWidget {
  const NawafilCard({super.key});
  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = NzColors.of(context);
    final day = today();
    final pd = app.prayerDay(day);
    final rakaat = nawafilKinds.where((k) => pd.nawafil.contains(k.$1)).fold(0, (s, k) => s + k.$2);
    var week = 0;
    for (var i = 0; i < 7; i++) {
      week += app.prayerDay(addDays(day, -i)).nawafil.length;
    }
    return Panel(
      title: t('prayer.nawafil'),
      subtitle: t('prayer.nawafilSub', {'n': pd.nawafil.length, 'r': rakaat, 'w': week}),
      child: Wrap(spacing: 8, runSpacing: 8, children: [
        for (final k in nawafilKinds)
          Pressable(
            onTap: () => app.toggleNafl(day, k.$1),
            child: AnimatedContainer(
              duration: Nz.fast,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: pd.nawafil.contains(k.$1) ? c.success.withValues(alpha: 0.18) : c.panelAlt,
                borderRadius: BorderRadius.circular(Nz.rPill),
                border: Border.all(color: pd.nawafil.contains(k.$1) ? c.success : c.border),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                if (pd.nawafil.contains(k.$1)) ...[Icon(Icons.check_rounded, size: 14, color: c.success), const SizedBox(width: 4)],
                Text(t('prayer.nafl.${k.$1}'), style: NzText.smallStrong.copyWith(color: c.text)),
                Text('  ${k.$2}', style: NzText.tiny.copyWith(color: c.textFaint)),
              ]),
            ),
          ),
      ]),
    );
  }
}

/// Optional link to the user's mosque on Mawaqit (exact local times, announcements).
class MawaqitCard extends StatelessWidget {
  const MawaqitCard({super.key});
  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = NzColors.of(context);
    final url = app.settings.mawaqitUrl;
    return Panel(
      title: t('prayer.mawaqit'),
      subtitle: url.isEmpty ? t('prayer.mawaqitHint') : url.replaceFirst(RegExp(r'^https?://(www\.)?'), ''),
      child: Wrap(spacing: 8, runSpacing: 8, children: [
        if (url.isNotEmpty) NzButton(label: t('prayer.mawaqitOpen'), icon: Icons.open_in_new_rounded, small: true, onTap: () => app.platform.openUrl(url)),
        NzButton(
          label: url.isEmpty ? t('prayer.mawaqitAdd') : t('common.edit'),
          icon: url.isEmpty ? Icons.link_rounded : Icons.edit_outlined,
          small: true,
          kind: BtnKind.ghost,
          onTap: () => _edit(context, url),
        ),
        if (url.isEmpty) Text(t('prayer.mawaqitOptional'), style: NzText.tiny.copyWith(color: c.textFaint)),
      ]),
    );
  }

  void _edit(BuildContext context, String url) {
    final ctrl = TextEditingController(text: url);
    showNzSheet(context, title: t('prayer.mawaqit'), builder: (ctx) {
      return Padding(padding: const EdgeInsets.fromLTRB(Nz.s5, Nz.s2, Nz.s5, Nz.s5), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(t('prayer.mawaqitHelp'), style: NzText.small.copyWith(color: NzColors.of(ctx).textMuted)),
        const SizedBox(height: Nz.s3),
        NzField(controller: ctrl, hint: 'https://mawaqit.net/fr/…', keyboard: TextInputType.url, icon: Icons.link_rounded),
        const SizedBox(height: Nz.s4),
        Row(children: [
          if (url.isNotEmpty)
            NzButton(
              label: t('common.delete'),
              kind: BtnKind.ghost,
              onTap: () {
                ctx.appRead.updateSettings((x) => x.mawaqitUrl = '');
                Navigator.pop(ctx);
              },
            ),
          const Spacer(),
          NzButton(
            label: t('common.save'),
            onTap: () {
              var v = ctrl.text.trim();
              if (v.isNotEmpty && !v.startsWith('http')) v = 'https://$v';
              ctx.appRead.updateSettings((x) => x.mawaqitUrl = v);
              Navigator.pop(ctx);
            },
          ),
        ]),
      ]));
    });
  }
}
