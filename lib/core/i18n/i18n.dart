import 'strings/registry.dart';

/// Tiny i18n layer. English is the source language; French is optional.
/// Usage: `t('nav.tasks')`, `t('tasks.count', {'n': 3})` → replaces `{n}`.
class I18n {
  static String lang = 'en';
  static const supported = ['en', 'fr'];
  static final Map<String, Map<String, String>> _tables = _build();

  static Map<String, Map<String, String>> _build() {
    final out = <String, Map<String, String>>{'en': {}, 'fr': {}};
    for (final table in allStringTables) {
      for (final e in table.entries) {
        out.putIfAbsent(e.key, () => {}).addAll(e.value);
      }
    }
    return out;
  }

  static String tr(String key, [Map<String, Object?>? args]) {
    var s = _tables[lang]?[key] ?? _tables['en']?[key] ?? key;
    if (args != null) {
      args.forEach((k, v) => s = s.replaceAll('{$k}', '$v'));
    }
    return s;
  }

  static bool has(String key) => _tables['en']!.containsKey(key);
}

String t(String key, [Map<String, Object?>? args]) => I18n.tr(key, args);
