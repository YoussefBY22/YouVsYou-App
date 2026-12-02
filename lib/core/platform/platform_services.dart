/// Abstraction over everything that needs a native plugin.
/// Real implementation: lib/platform_impl/real_services.dart (uses plugins).
/// Stub implementation: [MemoryPlatformServices] (tests / analysis).
library;

import 'dart:async';

class ScheduledNote {
  final int id;
  final String title;
  final String body;
  final DateTime at;
  final String channel; // 'prayer' | 'tasks' | 'habits' | 'training' | 'digest'
  const ScheduledNote({required this.id, required this.title, required this.body, required this.at, required this.channel});
}

/// Data pushed to the Android home-screen widgets (see android_overlay/).
class WidgetPayload {
  final List<Map<String, Object?>> todayTasks; // {title, done, time, project}
  final String nextPrayerName;
  final DateTime? nextPrayerAt;
  final List<Map<String, Object?>> prayerTimes; // {name, time, done}
  final int habitsDone;
  final int habitsTotal;
  final int tasksDone;
  final int tasksTotal;
  final double spentToday;
  final double leftThisMonth;
  final String currency;
  final int streak;
  final List<Map<String, Object?>> projects; // {name, pct, next}
  const WidgetPayload({
    required this.todayTasks,
    required this.nextPrayerName,
    required this.nextPrayerAt,
    required this.prayerTimes,
    required this.habitsDone,
    required this.habitsTotal,
    required this.tasksDone,
    required this.tasksTotal,
    required this.spentToday,
    required this.leftThisMonth,
    required this.currency,
    required this.streak,
    this.projects = const [],
  });
}

abstract class PlatformServices {
  bool get isMobile;
  bool get isDesktop => !isMobile;

  // Files (app private directory)
  Future<String?> readText(String name);
  Future<void> writeText(String name, String content);

  // Secure key/value (Keystore / Keychain / DPAPI)
  Future<String?> secureRead(String key);
  Future<void> secureWrite(String key, String value);

  // Notifications
  Future<void> initNotifications();
  Future<void> schedule(List<ScheduledNote> notes); // replaces all previously scheduled
  Future<void> showNow(String title, String body, {String channel = 'tasks'});

  // Home widgets (Android)
  Future<void> updateWidgets(WidgetPayload payload);

  /// Stream of actions coming from widgets / notifications, e.g. 'task:toggle:<id>', 'open:prayer'.
  Stream<String> get actions;

  // Speech to text (on-device recognizer)
  Future<bool> speechAvailable();
  Future<void> startListening({required void Function(String text, bool isFinal) onResult, String locale = 'en_US'});
  Future<void> stopListening();

  // Share / export
  Future<String?> exportFile(String fileName, String content); // returns saved path or null
  Future<void> openUrl(String url);
  Future<void> haptic();
}

/// In-memory implementation used by tests and as a safe fallback.
class MemoryPlatformServices extends PlatformServices {
  final Map<String, String> files = {};
  final Map<String, String> secure = {};
  final List<ScheduledNote> scheduled = [];
  final _actions = StreamController<String>.broadcast();
  @override
  final bool isMobile;
  MemoryPlatformServices({this.isMobile = false});

  @override
  Future<String?> readText(String name) async => files[name];
  @override
  Future<void> writeText(String name, String content) async => files[name] = content;
  @override
  Future<String?> secureRead(String key) async => secure[key];
  @override
  Future<void> secureWrite(String key, String value) async => secure[key] = value;
  @override
  Future<void> initNotifications() async {}
  @override
  Future<void> schedule(List<ScheduledNote> notes) async => scheduled
    ..clear()
    ..addAll(notes);
  @override
  Future<void> showNow(String title, String body, {String channel = 'tasks'}) async {}
  @override
  Future<void> updateWidgets(WidgetPayload payload) async {}
  @override
  Stream<String> get actions => _actions.stream;
  @override
  Future<bool> speechAvailable() async => false;
  @override
  Future<void> startListening({required void Function(String text, bool isFinal) onResult, String locale = 'en_US'}) async {}
  @override
  Future<void> stopListening() async {}
  @override
  Future<String?> exportFile(String fileName, String content) async {
    files[fileName] = content;
    return fileName;
  }

  @override
  Future<void> openUrl(String url) async {}
  @override
  Future<void> haptic() async {}
}
