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
