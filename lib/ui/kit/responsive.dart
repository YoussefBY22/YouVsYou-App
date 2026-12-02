import 'package:flutter/material.dart';

import '../../state/app_state.dart';

/// Desktop layout when the window is wide enough (or forced in settings).
bool isDesktopLayout(BuildContext context) {
  final mode = AppScope.of(context).settings.layout;
  if (mode == 'desktop') return true;
  if (mode == 'mobile') return false;
  return MediaQuery.sizeOf(context).width >= 900;
}

/// Picks the platform-specific view. Mobile and desktop views are separate
/// widgets so each can be designed independently.
class Responsive extends StatelessWidget {
  final WidgetBuilder mobile;
  final WidgetBuilder desktop;
  const Responsive({super.key, required this.mobile, required this.desktop});

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        // fill the page: the default layout centres, which floated short pages mid-screen
        layoutBuilder: (current, previous) => Stack(fit: StackFit.expand, children: [...previous, if (current != null) current]),
        child: isDesktopLayout(context)
            ? KeyedSubtree(key: const ValueKey('d'), child: desktop(context))
            : KeyedSubtree(key: const ValueKey('m'), child: mobile(context)),
      );
}

/// Standard scroll body for mobile pages.
class MobileScroll extends StatelessWidget {
  final List<Widget> children;
  final EdgeInsets padding;
  final Future<void> Function()? onRefresh;
  const MobileScroll({super.key, required this.children, this.padding = const EdgeInsets.fromLTRB(16, 8, 16, 120), this.onRefresh});
  @override
  Widget build(BuildContext context) {
    // pages are short: building a bit past the screen lets the tutorial find (and scroll to) lower cards
    final list = ListView(padding: padding, cacheExtent: 1600, physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()), children: children);
    if (onRefresh == null) return list;
    return RefreshIndicator(onRefresh: onRefresh!, child: list);
  }
}

/// Standard scroll body for desktop pages (centered max width).
class DesktopScroll extends StatelessWidget {
  final List<Widget> children;
  final double maxWidth;
  const DesktopScroll({super.key, required this.children, this.maxWidth = 1400});
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
          ),
        ),
      );
}
