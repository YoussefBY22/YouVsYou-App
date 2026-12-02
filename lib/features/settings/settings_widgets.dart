import '../../ui/kit/kit.dart';

enum SettingsCat { profile, appearance, security, work, prayer, notifications, sync, email, ai, data, tutorial, about }

extension SettingsCatInfo on SettingsCat {
  String get title => t('settings.cat.$name');
  String get subtitle => t('settings.cat.$name.sub');
  IconData get icon => switch (this) {
        SettingsCat.profile => Icons.person_outline_rounded,
        SettingsCat.appearance => Icons.palette_outlined,
        SettingsCat.security => Icons.lock_outline_rounded,
        SettingsCat.work => Icons.work_outline_rounded,
        SettingsCat.prayer => Icons.mosque_outlined,
        SettingsCat.notifications => Icons.notifications_none_rounded,
        SettingsCat.sync => Icons.cloud_sync_outlined,
        SettingsCat.email => Icons.alternate_email_rounded,
        SettingsCat.ai => Icons.auto_awesome_outlined,
        SettingsCat.data => Icons.storage_rounded,
        SettingsCat.tutorial => Icons.school_outlined,
        SettingsCat.about => Icons.info_outline_rounded,
      };
  Color get tint => switch (this) {
        SettingsCat.profile => Nz.palette[0],
        SettingsCat.appearance => Nz.palette[5],
        SettingsCat.security => Nz.palette[6],
        SettingsCat.work => Nz.palette[3],
        SettingsCat.prayer => Nz.palette[4],
        SettingsCat.notifications => Nz.palette[1],
        SettingsCat.sync => Nz.palette[7],
        SettingsCat.email => Nz.palette[8],
        SettingsCat.ai => Nz.palette[0],
        SettingsCat.data => Nz.palette[9],
        SettingsCat.tutorial => Nz.palette[1],
        SettingsCat.about => Nz.palette[2],
      };
}

/// Pill showing "HH:mm"; tap opens the time picker.
class TimeChip extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;
  const TimeChip({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final p = value.split(':');
    final init = TimeOfDay(hour: int.tryParse(p[0]) ?? 9, minute: p.length > 1 ? int.tryParse(p[1]) ?? 0 : 0);
    return Pressable(
      onTap: () async {
        final x = await pickTime(context, initial: init);
        if (x != null) onChanged('${two(x.hour)}:${two(x.minute)}');
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(color: c.panelAlt, borderRadius: BorderRadius.circular(Nz.rPill), border: Border.all(color: c.border)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.schedule_rounded, size: 15, color: c.textMuted),
          const SizedBox(width: 6),
          Text(value, style: NzText.number(15, w: FontWeight.w500).copyWith(color: c.text)),
        ]),
      ),
    );
  }
}

/// − value + control.
class MiniStepper extends StatelessWidget {
  final String label;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;
  final bool highlight;
  const MiniStepper({super.key, required this.label, this.onMinus, this.onPlus, this.highlight = false});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    return Row(mainAxisSize: MainAxisSize.min, children: [
      NzIconButton(icon: Icons.remove_rounded, size: 32, onTap: onMinus),
      SizedBox(
        width: 66,
        child: Text(label, textAlign: TextAlign.center, style: NzText.number(15, w: FontWeight.w500).copyWith(color: highlight ? c.accent : c.text)),
      ),
      NzIconButton(icon: Icons.add_rounded, size: 32, onTap: onPlus),
    ]);
  }
}

/// Label on the left, control on the right.
class SettingRow extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget trailing;
  const SettingRow({super.key, required this.title, required this.trailing, this.subtitle});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: NzText.bodyStrong.copyWith(color: c.text)),
            if (subtitle != null) Text(subtitle!, style: NzText.small.copyWith(color: c.textMuted)),
          ]),
        ),
        const SizedBox(width: 12),
        trailing,
      ]),
    );
  }
}

class SectionLabel extends StatelessWidget {
  final String text;
  const SectionLabel(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 6),
        child: Overline(text),
      );
}

/// Muted help box.
class HelpNote extends StatelessWidget {
  final String text;
  final IconData icon;
  const HelpNote(this.text, {super.key, this.icon = Icons.info_outline_rounded});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(color: c.panelAlt, borderRadius: BorderRadius.circular(Nz.r2), border: Border.all(color: c.border)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 16, color: c.textMuted),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: NzText.small.copyWith(color: c.textMuted))),
      ]),
    );
  }
}

/// Inline success / error line.
class ResultLine extends StatelessWidget {
  final String text;
  final bool ok;
  const ResultLine(this.text, {super.key, required this.ok});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final col = ok ? c.success : c.danger;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(ok ? Icons.check_circle_rounded : Icons.error_outline_rounded, size: 16, color: col),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: NzText.small.copyWith(color: col))),
      ]),
    );
  }
}
