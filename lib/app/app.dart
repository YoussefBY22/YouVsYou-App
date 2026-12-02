import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/platform/platform_services.dart';
import '../core/theme/theme.dart';
import '../core/theme/tokens.dart';
import '../state/app_state.dart';
import '../ui/lock/lock_screen.dart';
import '../ui/shell/search.dart';
import '../ui/shell/shell.dart';
import '../features/tutorial/tutorial_overlay.dart';

/// Boots the app with a given platform implementation.
Future<void> bootstrap(PlatformServices platform, {void Function(AppState)? attach}) async {
  WidgetsFlutterBinding.ensureInitialized();
  final state = AppState(platform);
  attach?.call(state);
  runApp(NizamApp(state: state));
  await state.init();
}

class NizamApp extends StatelessWidget {
  final AppState state;
  const NizamApp({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: state,
      child: Builder(builder: (context) {
        final app = AppScope.of(context);
        final mode = switch (app.settings.theme) {
          'light' => ThemeMode.light,
          'system' => ThemeMode.system,
          _ => ThemeMode.dark,
        };
        return MaterialApp(
          title: 'You vs You',
          debugShowCheckedModeBanner: false,
          themeMode: mode,
          theme: buildTheme(NzColors.light),
          darkTheme: buildTheme(NzColors.dark),
          themeAnimationDuration: const Duration(milliseconds: 350),
          shortcuts: {
            ...WidgetsApp.defaultShortcuts,
            const SingleActivator(LogicalKeyboardKey.keyK, control: true): const _SearchIntent(),
            const SingleActivator(LogicalKeyboardKey.keyK, meta: true): const _SearchIntent(),
          },
          home: const _Root(),
          // the tutorial is drawn above every route, sheet and dialog
          builder: (context, child) => Stack(children: [child ?? const SizedBox(), const Positioned.fill(child: TutorialOverlay())]),
        );
      }),
    );
  }
}

class _SearchIntent extends Intent {
  const _SearchIntent();
}

class _Root extends StatelessWidget {
  const _Root();
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = NzColors.of(context);
    if (!app.ready) {
      return Scaffold(backgroundColor: c.canvas, body: Center(child: CircularProgressIndicator(color: c.accent, strokeWidth: 2)));
    }
    return Actions(
      actions: {
        _SearchIntent: CallbackAction<_SearchIntent>(onInvoke: (_) {
          if (!app.locked) showGlobalSearch(context);
          return null;
        }),
      },
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 380),
        switchInCurve: Curves.easeOutCubic,
        transitionBuilder: (child, a) => FadeTransition(
          opacity: a,
          child: ScaleTransition(scale: Tween(begin: 0.98, end: 1.0).animate(a), child: child),
        ),
        child: app.locked ? const LockScreen(key: ValueKey('lock')) : const AppShell(key: ValueKey('shell')),
      ),
    );
  }
}
