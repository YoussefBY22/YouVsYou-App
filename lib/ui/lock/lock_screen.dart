import 'package:flutter/services.dart';

import '../kit/kit.dart';

/// PIN pad shown at launch and after the auto-lock delay.
class LockScreen extends StatefulWidget {
  const LockScreen({super.key});
  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> with SingleTickerProviderStateMixin {
  String _pin = '';
  bool _error = false;
  late final AnimationController _shake = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));
  final _focus = FocusNode();

  @override
  void dispose() {
    _shake.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _key(String k) {
    setState(() {
      _error = false;
      if (k == 'del') {
        if (_pin.isNotEmpty) _pin = _pin.substring(0, _pin.length - 1);
      } else if (_pin.length < 4) {
        _pin += k;
      }
    });
    if (_pin.length == 4) {
      Future.delayed(const Duration(milliseconds: 120), () {
        if (!mounted) return;
        if (!context.appRead.unlock(_pin)) {
          HapticFeedback.heavyImpact();
          _shake.forward(from: 0);
          setState(() {
            _error = true;
            _pin = '';
          });
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = NzColors.of(context);
    final app = context.app;
    final h = DateTime.now().hour;
    final greet = h < 12 ? t('greet.morning') : (h < 18 ? t('greet.afternoon') : t('greet.evening'));
    return Scaffold(
      backgroundColor: c.canvas,
      body: KeyboardListener(
        focusNode: _focus,
        autofocus: true,
        onKeyEvent: (e) {
          if (e is! KeyDownEvent) return;
          final ch = e.character;
          if (ch != null && RegExp(r'^\d$').hasMatch(ch)) _key(ch);
          if (e.logicalKey == LogicalKeyboardKey.backspace) _key('del');
        },
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 340),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  FadeIn(
                    child: Container(
                      width: 64,
                      height: 64,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(gradient: c.accentGradient, borderRadius: BorderRadius.circular(20)),
                      child: Text('N', style: NzText.display.copyWith(color: Colors.black)),
                    ),
                  ),
                  const SizedBox(height: 20),
                  FadeIn(index: 1, child: Text('$greet, ${app.settings.name}', style: NzText.h2.copyWith(color: c.text))),
                  const SizedBox(height: 4),
                  FadeIn(
                    index: 2,
                    child: AnimatedSwitcher(
                      duration: Nz.fast,
                      child: Text(
                        _error ? t('lock.wrong') : t('lock.subtitle'),
                        key: ValueKey(_error),
                        style: NzText.small.copyWith(color: _error ? c.danger : c.textMuted),
                      ),
                    ),
                  ),
                  const SizedBox(height: 26),
                  AnimatedBuilder(
                    animation: _shake,
                    builder: (_, child) {
                      final v = _shake.value;
                      final dx = v == 0 ? 0.0 : 10 * (1 - v) * (((v * 8).floor().isEven) ? 1 : -1);
                      return Transform.translate(offset: Offset(dx, 0), child: child);
                    },
                    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      for (var i = 0; i < 4; i++)
                        AnimatedContainer(
                          duration: Nz.fast,
                          curve: Nz.ease,
                          margin: const EdgeInsets.symmetric(horizontal: 9),
                          width: i < _pin.length ? 16 : 14,
                          height: i < _pin.length ? 16 : 14,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _error ? c.danger : (i < _pin.length ? c.accent : Colors.transparent),
                            border: Border.all(color: _error ? c.danger : (i < _pin.length ? c.accent : c.textFaint), width: 1.6),
                          ),
                        ),
                    ]),
                  ),
                  const SizedBox(height: 34),
                  NumberPad(onKey: (k) => k == '.' ? null : _key(k)),
                  const SizedBox(height: 18),
                  if (app.settings.pinHash.isNotEmpty && app.tasks.all.isNotEmpty && app.hasDemoData)
                    Text(t('lock.hint'), textAlign: TextAlign.center, style: NzText.tiny.copyWith(color: c.textFaint)),
                ]),
              ),
            ),
            ),
          ),
        ),
      ),
    );
  }
}
