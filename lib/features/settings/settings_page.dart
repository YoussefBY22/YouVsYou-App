import '../../ui/kit/kit.dart';
import 'settings_sections.dart';
import 'settings_widgets.dart';

/// Entry point of the Settings ("Account") section. Mobile and desktop designs live in separate widgets.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});
  @override
  Widget build(BuildContext context) => Responsive(
        mobile: (_) => const SettingsMobileView(),
        desktop: (_) => const SettingsDesktopView(),
      );
}

// ───────────────────────────── Desktop ─────────────────────────────

class SettingsDesktopView extends StatefulWidget {
  const SettingsDesktopView({super.key});
  @override
  State<SettingsDesktopView> createState() => _SettingsDesktopViewState();
}

class _SettingsDesktopViewState extends State<SettingsDesktopView> {
  SettingsCat _cat = SettingsCat.profile;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = NzColors.of(context);
    return DesktopScroll(maxWidth: 1100, children: [
      PageTitle(title: t('nav.settings'), subtitle: t('settings.subtitle', {'name': app.settings.name})),
      const SizedBox(height: Nz.s5),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(
          width: 270,
          child: Panel(
            padding: const EdgeInsets.all(Nz.s2),
            child: Column(children: [
              for (final cat in SettingsCat.values)
                Pressable(
                  scale: 0.98,
                  onTap: () => setState(() => _cat = cat),
                  child: AnimatedContainer(
                    duration: Nz.fast,
                    curve: Nz.ease,
                    margin: const EdgeInsets.symmetric(vertical: 1),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                    decoration: BoxDecoration(
                      color: _cat == cat ? c.activeNav : Colors.transparent,
                      borderRadius: BorderRadius.circular(Nz.r3),
                    ),
                    child: Row(children: [
                      Icon(cat.icon, size: 18, color: _cat == cat ? c.activeNavText : c.textMuted),
                      const SizedBox(width: 12),
                      Expanded(child: Text(cat.title, style: NzText.bodyStrong.copyWith(color: _cat == cat ? c.activeNavText : c.text))),
                    ]),
                  ),
                ),
            ]),
          ),
        ),
        const SizedBox(width: Nz.s4),
        Expanded(
          child: Panel(
            padding: const EdgeInsets.all(Nz.s6),
            child: AnimatedSwitcher(
              duration: Nz.med,
              switchInCurve: Nz.ease,
              child: Column(
                key: ValueKey(_cat),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(_cat.title, style: NzText.h2.copyWith(color: c.text)),
                  const SizedBox(height: 2),
                  Text(_cat.subtitle, style: NzText.small.copyWith(color: c.textMuted)),
                  const SizedBox(height: Nz.s5),
                  buildSection(_cat),
                ],
              ),
            ),
          ),
        ),
      ]),
    ]);
  }
}

// ───────────────────────────── Mobile ─────────────────────────────

class SettingsMobileView extends StatelessWidget {
  const SettingsMobileView({super.key});

  static const _groups = [
    [SettingsCat.appearance, SettingsCat.security],
    [SettingsCat.work, SettingsCat.prayer, SettingsCat.notifications],
    [SettingsCat.sync, SettingsCat.email, SettingsCat.ai, SettingsCat.data],
    [SettingsCat.tutorial, SettingsCat.about],
  ];

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = NzColors.of(context);
    final xp = app.xp;
    return MobileScroll(children: [
      MobileHeader(title: t('nav.settings'), subtitle: t('settings.hello', {'name': app.settings.name})),
      FadeIn(
        child: Panel(
          onTap: () => Nav.push(context, const SettingsSubPage(SettingsCat.profile)),
          child: Row(children: [
            ProgressRing(value: xp.progress, size: 58, stroke: 5, center: Text('${xp.level}', style: NzText.number(18).copyWith(color: c.text))),
            const SizedBox(width: Nz.s4),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(app.settings.name.isEmpty ? t('settings.cat.profile') : app.settings.name, style: NzText.h2.copyWith(color: c.text)),
                Text('${t('common.level', {'n': xp.level})} · ${t('common.xp', {'n': xp.total})}', style: NzText.small.copyWith(color: c.textMuted)),
              ]),
            ),
            Icon(Icons.chevron_right_rounded, color: c.textFaint),
          ]),
        ),
      ),
      for (var g = 0; g < _groups.length; g++) ...[
        const SizedBox(height: Nz.s4),
        FadeIn(
          index: g + 1,
          child: Panel(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(children: [
              for (var i = 0; i < _groups[g].length; i++) ...[
                if (i > 0) Divider(height: 1, indent: 62, color: c.border),
                _CatRow(cat: _groups[g][i]),
              ],
            ]),
          ),
        ),
      ],
      const SizedBox(height: Nz.s5),
      NzButton(label: t('settings.lockNow'), icon: Icons.lock_rounded, kind: BtnKind.ghost, expand: true, onTap: app.lock),
    ]);
  }
}

class _CatRow extends StatelessWidget {
  final SettingsCat cat;
  const _CatRow({required this.cat});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    return Pressable(
      scale: 0.99,
      onTap: () => Nav.push(context, SettingsSubPage(cat)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(children: [
          IconTile(icon: cat.icon, color: cat.tint, size: 36),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(cat.title, style: NzText.bodyStrong.copyWith(color: c.text)),
              Text(cat.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: NzText.small.copyWith(color: c.textMuted)),
            ]),
          ),
          Icon(Icons.chevron_right_rounded, color: c.textFaint),
        ]),
      ),
    );
  }
}

/// One settings category as its own page on phones.
class SettingsSubPage extends StatelessWidget {
  final SettingsCat cat;
  const SettingsSubPage(this.cat, {super.key});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    return Scaffold(
      backgroundColor: c.canvas,
      body: SafeArea(
        child: MobileScroll(children: [
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 16),
            child: Row(children: [
              NzIconButton(icon: Icons.arrow_back_rounded, onTap: () => Navigator.of(context).maybePop()),
              const SizedBox(width: 12),
              Expanded(child: Text(cat.title, style: NzText.h1.copyWith(color: c.text))),
            ]),
          ),
          FadeIn(child: Panel(padding: const EdgeInsets.all(Nz.s4), child: buildSection(cat))),
        ]),
      ),
    );
  }
}
