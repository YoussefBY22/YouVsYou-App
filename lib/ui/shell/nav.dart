import 'package:flutter/material.dart';

/// App sections (sidebar on desktop, tabs/menu on mobile).
enum Section { overview, rival, tasks, projects, calendar, habits, goals, training, prayer, budget, sleep, settings, work }

extension SectionInfo on Section {
  String get labelKey => 'nav.$name';
  IconData get icon => switch (this) {
        Section.overview => Icons.grid_view_rounded,
        Section.rival => Icons.compare_arrows_rounded,
        Section.tasks => Icons.check_box_outlined,
        Section.projects => Icons.folder_open_rounded,
        Section.calendar => Icons.calendar_today_rounded,
        Section.habits => Icons.local_fire_department_rounded,
        Section.goals => Icons.flag_outlined,
        Section.training => Icons.fitness_center_rounded,
        Section.prayer => Icons.mosque_outlined,
        Section.budget => Icons.account_balance_wallet_outlined,
        Section.sleep => Icons.bedtime_outlined,
        Section.settings => Icons.settings_outlined,
        Section.work => Icons.work_outline_rounded,
      };
}

/// Lets any screen switch section or open a detail page inside the content area.
class Nav extends InheritedWidget {
  final Section current;
  final void Function(Section) go;

  /// Navigator of the section currently on screen (null before first build).
  final NavigatorState? Function()? currentNavigator;
  const Nav({super.key, required this.current, required this.go, required super.child, this.currentNavigator});

  static Nav of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<Nav>()!;
  static void goTo(BuildContext context, Section s) => context.getInheritedWidgetOfExactType<Nav>()?.go(s);

  /// Push a detail page in the current section's navigator.
  static Future<T?> push<T>(BuildContext context, Widget page) {
    var nav = Navigator.of(context);
    // Called from outside a section (quick-add sheet, root dialog): use the current section's navigator
    // so the detail page keeps the shell chrome.
    if (identical(nav, Navigator.of(context, rootNavigator: true))) {
      final inner = context.getInheritedWidgetOfExactType<Nav>()?.currentNavigator?.call();
      if (inner != null) nav = inner;
    }
    return nav.push<T>(PageRouteBuilder<T>(
        transitionDuration: const Duration(milliseconds: 320),
        reverseTransitionDuration: const Duration(milliseconds: 240),
        pageBuilder: (_, __, ___) => page,
        transitionsBuilder: (_, a, __, child) {
          final curved = CurvedAnimation(parent: a, curve: Curves.easeOutCubic);
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(position: Tween(begin: const Offset(0.04, 0), end: Offset.zero).animate(curved), child: child),
          );
        },
      ));
  }

  @override
  bool updateShouldNotify(Nav old) => old.current != current;
}
