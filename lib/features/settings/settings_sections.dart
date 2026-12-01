import 'package:flutter/services.dart';

import '../../data/models/settings.dart';
import '../../data/sync/sync_engine.dart';
import '../../logic/prayer_times.dart';
import '../prayer/place_chips.dart';
import '../../ui/kit/kit.dart';
import 'emailjs.dart';
import 'settings_widgets.dart';

Widget buildSection(SettingsCat cat) => switch (cat) {
      SettingsCat.profile => const ProfileSection(),
      SettingsCat.appearance => const AppearanceSection(),
      SettingsCat.security => const SecuritySection(),
      SettingsCat.work => const WorkSection(),
      SettingsCat.prayer => const PrayerSection(),
      SettingsCat.notifications => const NotificationsSection(),
      SettingsCat.sync => const SyncSection(),
      SettingsCat.email => const EmailSection(),
      SettingsCat.ai => const AiSection(),
      SettingsCat.data => const DataSection(),
      SettingsCat.about => const AboutSection(),
    };

// ───────────────────────────── Profile ─────────────────────────────

class ProfileSection extends StatefulWidget {
  const ProfileSection({super.key});
  @override
  State<ProfileSection> createState() => _ProfileSectionState();
}

class _ProfileSectionState extends State<ProfileSection> {
  late final _name = TextEditingController(text: context.appRead.settings.name);
  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = NzColors.of(context);
    final xp = app.xp;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      FieldRow(label: t('settings.name'), child: NzField(controller: _name, icon: Icons.person_outline_rounded, onChanged: (v) => app.updateSettings((s) => s.name = v.trim()))),
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.all(Nz.s4),
        decoration: BoxDecoration(color: c.panelAlt, borderRadius: BorderRadius.circular(Nz.r3), border: Border.all(color: c.border)),
        child: Row(children: [
          ProgressRing(value: xp.progress, size: 76, stroke: 7, center: Text('${xp.level}', style: NzText.number(24).copyWith(color: c.text))),
          const SizedBox(width: Nz.s4),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t('common.level', {'n': xp.level}), style: NzText.h2.copyWith(color: c.text)),
              const SizedBox(height: 4),
              Text(t('settings.xpTotal', {'n': xp.total}), style: NzText.small.copyWith(color: c.textMuted)),
              const SizedBox(height: 10),
              ProgressLine(value: xp.progress, height: 8),
              const SizedBox(height: 4),
              Text('${xp.intoLevel} / ${xp.levelSize} XP', style: NzText.tiny.copyWith(color: c.textFaint)),
            ]),
          ),
        ]),
      ),
      SwitchRow(title: t('settings.showXp'), subtitle: t('settings.showXpSub'), value: app.settings.showXp, onChanged: (v) => app.updateSettings((s) => s.showXp = v)),
    ]);
  }
}

// ──────────────────────────── Appearance ────────────────────────────

class AppearanceSection extends StatelessWidget {
  const AppearanceSection({super.key});
  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final s = app.settings;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      FieldRow(
        label: t('settings.theme'),
        child: ChoiceRow<String>(values: const ['dark', 'light', 'system'], selected: s.theme, label: (v) => t('settings.theme.$v'), onSelect: (v) => app.updateSettings((x) => x.theme = v)),
      ),
      FieldRow(
        label: t('settings.layout'),
        hint: t('settings.layoutHint'),
        child: ChoiceRow<String>(values: const ['auto', 'mobile', 'desktop'], selected: s.layout, label: (v) => t('settings.layout.$v'), onSelect: (v) => app.updateSettings((x) => x.layout = v)),
      ),
      FieldRow(
        label: t('settings.language'),
        child: ChoiceRow<String>(values: const ['en', 'fr'], selected: s.lang, label: (v) => v == 'en' ? 'English' : 'Français', onSelect: (v) => app.updateSettings((x) => x.lang = v)),
      ),
    ]);
  }
}

// ───────────────────────────── Security ─────────────────────────────

class SecuritySection extends StatefulWidget {
  const SecuritySection({super.key});
  @override
  State<SecuritySection> createState() => _SecuritySectionState();
}

class _SecuritySectionState extends State<SecuritySection> {
  final _old = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();
  String? _msg;
  bool _ok = false;

  @override
  void dispose() {
    _old.dispose();
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _change() {
    final app = context.appRead;
    final fmt = RegExp(r'^\d{4}$');
    String? err;
    if (!fmt.hasMatch(_new.text)) {
      err = t('settings.pinFormat');
    } else if (_new.text != _confirm.text) {
      err = t('settings.pinMismatch');
    } else if (!app.changePin(_old.text, _new.text)) {
      err = t('settings.pinWrong');
    }
    setState(() {
      _ok = err == null;
      _msg = err ?? t('settings.pinChanged');
      if (_ok) {
        _old.clear();
        _new.clear();
        _confirm.clear();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final digits = [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(4)];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Overline(t('settings.changePin')),
      const SizedBox(height: 8),
      NzField(controller: _old, hint: t('settings.pinOld'), obscure: true, keyboard: TextInputType.number, formatters: digits, icon: Icons.lock_outline_rounded),
      const SizedBox(height: 8),
      NzField(controller: _new, hint: t('settings.pinNew'), obscure: true, keyboard: TextInputType.number, formatters: digits, icon: Icons.password_rounded),
      const SizedBox(height: 8),
      NzField(controller: _confirm, hint: t('settings.pinConfirm'), obscure: true, keyboard: TextInputType.number, formatters: digits, icon: Icons.check_rounded, onSubmit: (_) => _change()),
      const SizedBox(height: 12),
      Align(alignment: Alignment.centerLeft, child: NzButton(label: t('settings.changePin'), onTap: _change)),
      if (_msg != null) ResultLine(_msg!, ok: _ok),
      SectionLabel(t('settings.autoLockTitle')),
      FieldRow(
        label: t('settings.autoLock'),
        hint: t('settings.autoLockHint'),
        child: ChoiceRow<int>(
          values: const [0, 1, 2, 5, 15],
          selected: app.settings.autoLockMin,
          label: (m) => m == 0 ? t('settings.immediately') : '$m ${t('common.min')}',
          onSelect: (m) => app.updateSettings((s) => s.autoLockMin = m),
        ),
      ),
      const SizedBox(height: 12),
      Align(alignment: Alignment.centerLeft, child: NzButton(label: t('settings.lockNow'), icon: Icons.lock_rounded, kind: BtnKind.solid, onTap: app.lock)),
    ]);
  }
}

// ──────────────────────────── Work & routine ────────────────────────────

class WorkSection extends StatelessWidget {
  const WorkSection({super.key});
  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final s = app.settings;
    final lang = s.lang;
    final h = s.sleepTargetMin / 60;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SwitchRow(title: t('settings.workToggle'), subtitle: t('settings.workToggleSub'), value: s.workEnabled, onChanged: (v) => app.updateSettings((x) => x.workEnabled = v)),
      AnimatedSize(
        duration: Nz.med,
        curve: Nz.ease,
        alignment: Alignment.topCenter,
        child: !s.workEnabled
            ? const SizedBox(width: double.infinity)
            : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                SettingRow(title: t('settings.workStart'), trailing: TimeChip(value: s.workStart, onChanged: (v) => app.updateSettings((x) => x.workStart = v))),
                SettingRow(title: t('settings.workEnd'), trailing: TimeChip(value: s.workEnd, onChanged: (v) => app.updateSettings((x) => x.workEnd = v))),
                FieldRow(
                  label: t('settings.workDays'),
                  child: Wrap(spacing: 6, runSpacing: 6, children: [
                    for (var d = 1; d <= 7; d++)
                      Pressable(
                        onTap: () => app.updateSettings((x) {
                          final l = [...x.workDays];
                          l.contains(d) ? l.remove(d) : l.add(d);
                          l.sort();
                          x.workDays = l;
                        }),
                        child: AnimatedContainer(
                          duration: Nz.fast,
                          width: 46,
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: s.workDays.contains(d) ? NzColors.of(context).pillDone : NzColors.of(context).panelAlt,
                            borderRadius: BorderRadius.circular(Nz.rPill),
                            border: Border.all(color: s.workDays.contains(d) ? Colors.transparent : NzColors.of(context).border),
                          ),
                          child: Text(weekdayName(d, lang, short: true), style: NzText.smallStrong.copyWith(color: s.workDays.contains(d) ? NzColors.of(context).pillDoneText : NzColors.of(context).text)),
                        ),
                      ),
                  ]),
                ),
              ]),
      ),
      SectionLabel(t('settings.sleepGroup')),
      SettingRow(
        title: t('settings.sleepTarget'),
        trailing: MiniStepper(
          label: '${h.toStringAsFixed(h == h.roundToDouble() ? 0 : 1)} ${t('common.h')}',
          onMinus: s.sleepTargetMin > 300 ? () => app.updateSettings((x) => x.sleepTargetMin -= 30) : null,
          onPlus: s.sleepTargetMin < 720 ? () => app.updateSettings((x) => x.sleepTargetMin += 30) : null,
        ),
      ),
      SettingRow(title: t('settings.bedtimeGoal'), trailing: TimeChip(value: s.sleepGoal, onChanged: (v) => app.updateSettings((x) => x.sleepGoal = v))),
    ]);
  }
}

// ─────────────────────────────── Prayer ───────────────────────────────

class PrayerSection extends StatelessWidget {
  const PrayerSection({super.key});
  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final s = app.settings;
    final c = NzColors.of(context);
    final times = app.prayerCalc.compute(today());
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      FieldRow(
        label: t('settings.city'),
        hint: t('settings.cityHint'),
        child: ChoiceRow<String>(
          values: tunisiaCities.keys.toList(),
          selected: s.city,
          label: (k) => tunisiaCities[k]!.$1,
          onSelect: (k) => app.updateSettings((x) {
            final city = tunisiaCities[k]!;
            x.city = k;
            x.lat = city.$2;
            x.lng = city.$3;
          }),
        ),
      ),
      SectionLabel(t('settings.adjust')),
      for (var i = 0; i < PrayerSlot.values.length; i++)
        SettingRow(
          title: prayerName(PrayerSlot.values[i]),
          subtitle: hm(times[PrayerSlot.values[i]]),
          trailing: MiniStepper(
            label: s.prayerOffsets[i] == 0 ? '0' : '${s.prayerOffsets[i] > 0 ? '+' : ''}${s.prayerOffsets[i]} ${t('common.min')}',
            highlight: s.prayerOffsets[i] != 0,
            onMinus: s.prayerOffsets[i] > -5 ? () => _set(app, i, s.prayerOffsets[i] - 1) : null,
            onPlus: s.prayerOffsets[i] < 5 ? () => _set(app, i, s.prayerOffsets[i] + 1) : null,
          ),
        ),
      Divider(height: 24, color: c.border),
      SectionLabel(t('settings.prayerPlaces')),
      Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Text(t('settings.prayerPlacesHint'), style: NzText.small.copyWith(color: c.textMuted)),
      ),
      for (final p in s.prayerPlaces)
        SettingRow(
          title: p,
          trailing: NzIconButton(
            icon: Icons.delete_outline_rounded,
            size: 32,
            onTap: () => app.updateSettings((x) => x.prayerPlaces = x.prayerPlaces.where((e) => e != p).toList()),
          ),
        ),
      Align(
        alignment: Alignment.centerLeft,
        child: NzButton(label: t('prayer.place.add'), kind: BtnKind.ghost, small: true, icon: Icons.add_rounded, onTap: () => addPrayerPlace(context)),
      ),
      Divider(height: 24, color: c.border),
      SwitchRow(title: t('settings.prayerNotify'), subtitle: t('settings.prayerNotifySub'), value: s.prayerNotify, onChanged: (v) => app.updateSettings((x) => x.prayerNotify = v)),
      FieldRow(
        label: t('settings.preNotify'),
        hint: t('settings.preNotifyHint'),
        child: ChoiceRow<int>(
          values: const [0, 5, 10, 15, 20, 30, 45],
          selected: s.prayerPreNotifyMin,
          label: (m) => m == 0 ? t('common.none') : '$m ${t('common.min')}',
          onSelect: (m) => app.updateSettings((x) => x.prayerPreNotifyMin = m),
        ),
      ),
    ]);
  }

  void _set(AppState app, int i, int v) => app.updateSettings((x) {
        final l = [...x.prayerOffsets];
        while (l.length < 6) {
          l.add(0);
        }
        l[i] = v;
        x.prayerOffsets = l;
      });
}

// ───────────────────────────── Notifications ─────────────────────────────

class NotificationsSection extends StatefulWidget {
  const NotificationsSection({super.key});
  @override
  State<NotificationsSection> createState() => _NotificationsSectionState();
}

class _NotificationsSectionState extends State<NotificationsSection> {
  late final _email = TextEditingController(text: context.appRead.settings.email);
  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final s = app.settings;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SwitchRow(title: t('settings.dailyDigest'), subtitle: t('settings.dailyDigestSub'), value: s.dailyDigest, onChanged: (v) => app.updateSettings((x) => x.dailyDigest = v)),
      if (s.dailyDigest) SettingRow(title: t('settings.digestTime'), trailing: TimeChip(value: s.digestTime, onChanged: (v) => app.updateSettings((x) => x.digestTime = v))),
      const Divider(height: 20),
      SwitchRow(title: t('settings.eveningReview'), subtitle: t('settings.eveningReviewSub'), value: s.eveningReview, onChanged: (v) => app.updateSettings((x) => x.eveningReview = v)),
      if (s.eveningReview) SettingRow(title: t('settings.eveningTime'), trailing: TimeChip(value: s.eveningTime, onChanged: (v) => app.updateSettings((x) => x.eveningTime = v))),
      const Divider(height: 20),
      SwitchRow(title: t('settings.emailDigest'), subtitle: t('settings.emailDigestSub'), value: s.emailDigest, onChanged: (v) => app.updateSettings((x) => x.emailDigest = v)),
      FieldRow(
        label: t('settings.recipient'),
        child: NzField(controller: _email, hint: 'you@example.com', keyboard: TextInputType.emailAddress, icon: Icons.mail_outline_rounded, onChanged: (v) => app.updateSettings((x) => x.email = v.trim())),
      ),
      if (s.emailDigest && !app.secrets.emailReady) HelpNote(t('settings.emailNeedsSetup'), icon: Icons.warning_amber_rounded),
    ]);
  }
}

// ───────────────────────────────── Sync ─────────────────────────────────

class SyncSection extends StatefulWidget {
  const SyncSection({super.key});
  @override
  State<SyncSection> createState() => _SyncSectionState();
}

class _SyncSectionState extends State<SyncSection> {
  late final _SyncFields _s = _SyncFields(context.appRead);
  bool _busy = false;

  @override
  void dispose() {
    _s.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final app = context.appRead;
    app.secrets
      ..supabaseUrl = _s.url.text.trim()
      ..supabaseAnonKey = _s.key.text.trim()
      ..supabaseEmail = _s.email.text.trim()
      ..supabasePassword = _s.password.text;
    await app.saveSecrets();
  }

  Future<void> _sync() async {
    setState(() => _busy = true);
    await _save();
    if (!mounted) return;
    await context.appRead.sync.syncNow();
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = NzColors.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      HelpNote(t('settings.syncHelp'), icon: Icons.cloud_outlined),
      FieldRow(label: t('settings.supabaseUrl'), child: NzField(controller: _s.url, hint: 'https://xxxx.supabase.co', keyboard: TextInputType.url, icon: Icons.link_rounded)),
      FieldRow(label: t('settings.anonKey'), child: NzField(controller: _s.key, obscure: true, icon: Icons.key_rounded)),
      FieldRow(label: t('settings.syncEmail'), child: NzField(controller: _s.email, keyboard: TextInputType.emailAddress, icon: Icons.person_outline_rounded)),
      FieldRow(label: t('settings.syncPassword'), child: NzField(controller: _s.password, obscure: true, icon: Icons.lock_outline_rounded)),
      const SizedBox(height: 10),
      Wrap(spacing: 8, runSpacing: 8, children: [
        NzButton(
          label: t('common.save'),
          kind: BtnKind.solid,
          onTap: () async {
            await _save();
            if (context.mounted) toast(context, t('common.saved'));
          },
        ),
        NzButton(label: _busy ? t('settings.syncing') : t('settings.syncNow'), icon: Icons.sync_rounded, onTap: _busy ? null : _sync),
      ]),
      const SizedBox(height: 14),
      StreamBuilder<SyncState>(
        stream: app.sync.status,
        initialData: app.sync.state,
        builder: (context, snap) {
          final st = app.sync.state;
          final (label, col) = switch (st) {
            SyncState.off => (t('settings.sync.off'), c.textFaint),
            SyncState.idle => (t('settings.sync.idle'), c.success),
            SyncState.syncing => (t('settings.sync.syncing'), c.accent),
            SyncState.error => (t('settings.sync.error'), c.danger),
          };
          final last = app.sync.lastSync;
          return Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: c.panelAlt, borderRadius: BorderRadius.circular(Nz.r2), border: Border.all(color: c.border)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(width: 8, height: 8, decoration: BoxDecoration(color: col, shape: BoxShape.circle)),
                const SizedBox(width: 8),
                Text(label, style: NzText.bodyStrong.copyWith(color: c.text)),
                const SizedBox(width: 8),
                Expanded(child: Text(last == null ? t('settings.neverSynced') : t('settings.lastSync', {'t': '${relativeDay(last, app.settings.lang)} ${hm(last)}'}), maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.end, style: NzText.tiny.copyWith(color: c.textFaint))),
              ]),
              if (app.sync.lastError != null) ...[
                const SizedBox(height: 6),
                Text(app.sync.lastError!, style: NzText.small.copyWith(color: c.danger)),
              ],
            ]),
          );
        },
      ),
    ]);
  }
}

/// Controllers pre-filled from the stored secrets.
class _SyncFields {
  final TextEditingController url, key, email, password;
  _SyncFields(AppState app)
      : url = TextEditingController(text: app.secrets.supabaseUrl),
        key = TextEditingController(text: app.secrets.supabaseAnonKey),
        email = TextEditingController(text: app.secrets.supabaseEmail),
        password = TextEditingController(text: app.secrets.supabasePassword);
  void dispose() {
    url.dispose();
    key.dispose();
    email.dispose();
    password.dispose();
  }
}

// ───────────────────────────────── Email ─────────────────────────────────

class EmailSection extends StatefulWidget {
  const EmailSection({super.key});
  @override
  State<EmailSection> createState() => _EmailSectionState();
}

class _EmailSectionState extends State<EmailSection> {
  late final _service = TextEditingController(text: context.appRead.secrets.emailjsService);
  late final _template = TextEditingController(text: context.appRead.secrets.emailjsTemplate);
  late final _public = TextEditingController(text: context.appRead.secrets.emailjsPublicKey);
  late final _private = TextEditingController(text: context.appRead.secrets.emailjsPrivateKey);
  bool _busy = false;
  String? _msg;
  bool _ok = false;

  @override
  void dispose() {
    _service.dispose();
    _template.dispose();
    _public.dispose();
    _private.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final app = context.appRead;
    app.secrets
      ..emailjsService = _service.text.trim()
      ..emailjsTemplate = _template.text.trim()
      ..emailjsPublicKey = _public.text.trim()
      ..emailjsPrivateKey = _private.text.trim();
    await app.saveSecrets();
  }

  Future<void> _test() async {
    final app = context.appRead;
    setState(() {
      _busy = true;
      _msg = null;
    });
    await _save();
    try {
      await EmailJs.send(app, subject: 'You vs You — test', message: t('settings.testBody'));
      _ok = true;
      _msg = t('settings.testSent', {'to': app.settings.email});
    } catch (e) {
      _ok = false;
      _msg = '$e'.replaceFirst('Exception: ', '');
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      HelpNote(t('settings.emailjsHelp'), icon: Icons.alternate_email_rounded),
      FieldRow(label: t('settings.serviceId'), child: NzField(controller: _service, hint: 'service_xxxxxxx')),
      FieldRow(label: t('settings.templateId'), child: NzField(controller: _template, hint: 'template_xxxxxxx')),
      FieldRow(label: t('settings.publicKey'), child: NzField(controller: _public, obscure: true)),
      FieldRow(label: t('settings.privateKey'), hint: t('settings.privateKeyHint'), child: NzField(controller: _private, obscure: true)),
      const SizedBox(height: 10),
      Wrap(spacing: 8, runSpacing: 8, children: [
        NzButton(
          label: t('common.save'),
          kind: BtnKind.solid,
          onTap: () async {
            await _save();
            if (mounted) toast(context, t('common.saved'));
          },
        ),
        NzButton(label: _busy ? t('settings.sending') : t('settings.sendTest'), icon: Icons.send_rounded, onTap: _busy ? null : _test),
      ]),
      if (_msg != null) ResultLine(_msg!, ok: _ok),
    ]);
  }
}

// ──────────────────────────────── AI assistant ────────────────────────────────

class AiSection extends StatefulWidget {
  const AiSection({super.key});
  @override
  State<AiSection> createState() => _AiSectionState();
}

class _AiSectionState extends State<AiSection> {
  late final _key = TextEditingController(text: context.appRead.secrets.aiKey);
  late final _model = TextEditingController(text: context.appRead.secrets.aiModel);

  @override
  void dispose() {
    _key.dispose();
    _model.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final app = context.appRead;
    app.secrets
      ..aiKey = _key.text.trim()
      ..aiModel = _model.text.trim();
    await app.saveSecrets();
  }

  void _set(void Function(LocalSecrets s) f) {
    final app = context.appRead;
    f(app.secrets);
    app.saveSecrets();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final sec = app.secrets;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      FieldRow(
        label: t('settings.aiMode'),
        child: ChoiceRow<String>(values: const ['edge', 'direct', 'off'], selected: sec.aiMode, label: (m) => t('settings.ai.$m'), onSelect: (m) => _set((s) => s.aiMode = m)),
      ),
      HelpNote(t(sec.aiMode == 'edge' ? 'settings.ai.edgeHelp' : sec.aiMode == 'direct' ? 'settings.ai.directHelp' : 'settings.ai.offHelp'), icon: Icons.auto_awesome_outlined),
      if (sec.aiMode != 'off')
        FieldRow(
          label: t('settings.aiProvider'),
          child: ChoiceRow<String>(values: const ['anthropic', 'openai'], selected: sec.aiProvider, label: (m) => m == 'anthropic' ? 'Anthropic' : 'OpenAI', onSelect: (m) => _set((s) => s.aiProvider = m)),
        ),
      if (sec.aiMode == 'direct') FieldRow(label: t('settings.aiKey'), child: NzField(controller: _key, obscure: true, icon: Icons.key_rounded)),
      if (sec.aiMode != 'off') FieldRow(label: t('settings.aiModel'), hint: t('settings.aiModelHint'), child: NzField(controller: _model, hint: sec.aiProvider == 'anthropic' ? 'claude-…' : 'gpt-…')),
      const SizedBox(height: 10),
      Align(
        alignment: Alignment.centerLeft,
        child: NzButton(
          label: t('common.save'),
          kind: BtnKind.solid,
          onTap: () async {
            await _save();
            if (context.mounted) toast(context, t('common.saved'));
          },
        ),
      ),
    ]);
  }
}

// ─────────────────────────────────── Data ───────────────────────────────────

class DataSection extends StatefulWidget {
  const DataSection({super.key});
  @override
  State<DataSection> createState() => _DataSectionState();
}

class _DataSectionState extends State<DataSection> {
  final _import = TextEditingController();
  bool _importing = false;
  bool _emailing = false;
  String? _msg;
  bool _ok = false;

  @override
  void dispose() {
    _import.dispose();
    super.dispose();
  }

  String get _stamp => dayKey(DateTime.now());

  Future<void> _export() async {
    final app = context.appRead;
    final path = await app.platform.exportFile('nizam-backup-$_stamp.json', app.exportJson());
    if (!mounted) return;
    toast(context, path == null ? t('settings.exportFail') : t('settings.exported', {'path': path}));
  }

  Future<void> _emailBackup() async {
    final app = context.appRead;
    setState(() {
      _emailing = true;
      _msg = null;
    });
    try {
      final json = app.exportJson();
      final small = json.length < 45 * 1024;
      final body = small
          ? json
          : '${t('settings.backupSummary')}\n\n'
              'tasks: ${app.tasks.length}\nprojects: ${app.projects.length}\nhabits: ${app.habits.length}\ngoals: ${app.goals.length}\n'
              'transactions: ${app.txns.length}\nworkouts: ${app.workouts.length}\nprayer days: ${app.prayers.length}\n'
              'sleep logs: ${app.sleep.length}\nevents: ${app.events.length}\n\nsize: ${(json.length / 1024).round()} KB';
      await EmailJs.send(app, subject: 'You vs You backup $_stamp', message: body);
      _ok = true;
      _msg = small ? t('settings.backupEmailed') : t('settings.backupSummaryEmailed');
    } catch (e) {
      _ok = false;
      _msg = '$e'.replaceFirst('Exception: ', '');
    }
    if (mounted) setState(() => _emailing = false);
  }

  void _doImport() {
    final app = context.appRead;
    final raw = _import.text.trim();
    if (raw.isEmpty) return;
    setState(() => _importing = true);
    try {
      final n = app.importJson(raw);
      _ok = true;
      _msg = t('settings.imported', {'n': n});
      _import.clear();
    } catch (e) {
      _ok = false;
      _msg = t('settings.importFail');
    }
    setState(() => _importing = false);
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = NzColors.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Wrap(spacing: 8, runSpacing: 8, children: [
        NzButton(label: t('settings.exportJson'), icon: Icons.download_rounded, kind: BtnKind.solid, onTap: _export),
        NzButton(label: _emailing ? t('settings.sending') : t('settings.emailBackup'), icon: Icons.forward_to_inbox_rounded, kind: BtnKind.ghost, onTap: _emailing ? null : _emailBackup),
      ]),
      SectionLabel(t('settings.importTitle')),
      NzField(controller: _import, maxLines: 8, hint: t('settings.importHint')),
      const SizedBox(height: 10),
      Align(alignment: Alignment.centerLeft, child: NzButton(label: t('settings.importJson'), icon: Icons.upload_rounded, onTap: _importing ? null : _doImport)),
      if (_msg != null) ResultLine(_msg!, ok: _ok),
      SectionLabel(t('settings.demo')),
      Wrap(spacing: 8, runSpacing: 8, children: [
        if (app.hasDemoData)
          NzButton(
            label: t('settings.removeDemo'),
            icon: Icons.cleaning_services_outlined,
            kind: BtnKind.ghost,
            onTap: () async {
              final ok = await confirm(context, t('settings.removeDemo'), body: t('settings.removeDemoBody'), ok: t('common.delete'), danger: true);
              if (ok) app.removeDemoData();
            },
          ),
        NzButton(
          label: t('settings.loadDemo'),
          icon: Icons.science_outlined,
          kind: BtnKind.ghost,
          onTap: () {
            app.loadDemoData();
            toast(context, t('settings.demoLoaded'));
          },
        ),
      ]),
      SectionLabel(t('settings.danger')),
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: c.danger.withValues(alpha: 0.06), borderRadius: BorderRadius.circular(Nz.r2), border: Border.all(color: c.danger.withValues(alpha: 0.3))),
        child: Row(children: [
          Expanded(child: Text(t('settings.eraseBody'), style: NzText.small.copyWith(color: c.textMuted))),
          const SizedBox(width: 12),
          NzButton(
            label: t('settings.erase'),
            icon: Icons.delete_forever_rounded,
            kind: BtnKind.danger,
            small: true,
            onTap: () async {
              final first = await confirm(context, t('settings.erase'), body: t('settings.erase1'), ok: t('settings.continue'), danger: true);
              if (!first || !context.mounted) return;
              final second = await confirm(context, t('settings.erase2Title'), body: t('settings.erase2'), ok: t('settings.eraseYes'), danger: true);
              if (!second || !context.mounted) return;
              app.store.wipe();
              app.saveSettings(); // keep PIN and preferences
              toast(context, t('settings.erased'));
            },
          ),
        ]),
      ),
    ]);
  }
}

// ───────────────────────────────── About ─────────────────────────────────

class AboutSection extends StatelessWidget {
  const AboutSection({super.key});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    Widget block(String title, String body) => Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: NzText.h3.copyWith(color: c.text)),
            const SizedBox(height: 4),
            Text(body, style: NzText.body.copyWith(color: c.textMuted)),
          ]),
        );
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        const BrandMark(size: 56),
        const SizedBox(width: 14),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(t('app.name'), style: NzText.h1.copyWith(color: c.text)),
          Text(t('settings.version', {'v': '1.0.0'}), style: NzText.small.copyWith(color: c.textMuted)),
        ]),
      ]),
      const SizedBox(height: 20),
      block(t('settings.howSync'), t('settings.howSyncBody')),
      block(t('settings.howPrayer'), t('settings.howPrayerBody')),
      block(t('settings.credits'), t('settings.creditsBody')),
    ]);
  }
}
