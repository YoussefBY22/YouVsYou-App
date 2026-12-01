import 'package:flutter/material.dart';

import '../../core/i18n/i18n.dart';
import '../../core/theme/tokens.dart';
import '../../logic/prayer_times.dart';

/// Shared mobile page header: greeting/title on the left, avatar (→ Account) on the right.
class MobileHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<Widget> actions;
  const MobileHeader({super.key, required this.title, this.subtitle, this.actions = const []});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 8, 0, 12),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (subtitle != null) Text(subtitle!, style: NzText.small.copyWith(color: c.textMuted)),
            Text(title, style: NzText.h1.copyWith(color: c.text)),
          ]),
        ),
        for (final a in actions) Padding(padding: const EdgeInsets.only(left: 8), child: a),
      ]),
    );
  }
}

String prayerName(PrayerSlot s) => t('prayer.${s.name}');

/// Brand mark: a solid "Y" facing its faded twin — you vs. the ideal you.
class BrandMark extends StatelessWidget {
  final double size;
  const BrandMark({super.key, this.size = 34});
  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final st = NzText.h3.copyWith(fontSize: size * 0.46, height: 1, color: const Color(0xFF1A1206), fontWeight: FontWeight.w800);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(gradient: c.accentGradient, borderRadius: BorderRadius.circular(size * 0.3)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Text('Y', style: st),
        Container(width: 1.4, height: size * 0.42, margin: EdgeInsets.symmetric(horizontal: size * 0.04), color: const Color(0x661A1206)),
        Text('Y', style: st.copyWith(color: const Color(0x661A1206))),
      ]),
    );
  }
}
