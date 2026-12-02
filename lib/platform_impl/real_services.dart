import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:home_widget/home_widget.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'package:url_launcher/url_launcher.dart';

import '../core/platform/platform_services.dart';

/// Plugin-backed implementation of [PlatformServices] (Android + Windows).
class RealPlatformServices extends PlatformServices {
  final _secure = const FlutterSecureStorage();
  final _notes = FlutterLocalNotificationsPlugin();
  final _speech = SpeechToText();
  final _actions = StreamController<String>.broadcast();
  Directory? _dir;
  bool _notifReady = false;

  // speech session state
  bool _listening = false;
  String _committed = '';
  String _partial = ''; // words heard since the last final result
  String _locale = 'en_US';
  void Function(String, bool)? _onResult;

  @override
  bool get isMobile => Platform.isAndroid || Platform.isIOS;

  Future<Directory> _appDir() async {
    if (_dir != null) return _dir!;
    final base = await getApplicationSupportDirectory();
    final d = Directory('${base.path}${Platform.pathSeparator}nizam');
    if (!await d.exists()) await d.create(recursive: true);
    return _dir = d;
  }

  // ───────────── files ─────────────
  @override
  Future<String?> readText(String name) async {
    final f = File('${(await _appDir()).path}${Platform.pathSeparator}$name');
    if (!await f.exists()) return null;
    return f.readAsString();
  }

  // Writes are queued: two overlapping saves used to share the same .tmp file,
  // so the second rename failed with "No such file" (data not saved).
  Future<void> _writeQueue = Future.value();

  @override
  Future<void> writeText(String name, String content) {
    final run = _writeQueue.catchError((_) {}).then((_) async {
      final dir = await _appDir();
      final f = File('${dir.path}${Platform.pathSeparator}$name');
      final tmp = File('${f.path}.tmp');
      await tmp.writeAsString(content, flush: true);
      await tmp.rename(f.path); // atomic replace → no half-written database
    });
    _writeQueue = run;
    return run;
  }

  // ───────────── secure storage ─────────────
  @override
  Future<String?> secureRead(String key) async {
    try {
      return await _secure.read(key: key);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> secureWrite(String key, String value) async {
    try {
      await _secure.write(key: key, value: value);
    } catch (e) {
      debugPrint('secureWrite failed: $e');
    }
  }

  // ───────────── notifications ─────────────
  static const _channels = {
    'prayer': ('Prayer times', 'Adhan time and end-of-window reminders'),
    'tasks': ('Tasks & events', 'Due tasks and upcoming events'),
    'habits': ('Habits', 'Habit reminders'),
    'training': ('Training', 'Rest timer and workout'),
    'digest': ('Daily digest', 'Morning plan and evening review'),
  };

  @override
  Future<void> initNotifications() async {
    if (_notifReady) return;
    try {
      tzdata.initializeTimeZones();
      tz.setLocalLocation(tz.getLocation('Africa/Tunis'));
    } catch (_) {}
    try {
      await _notes.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          windows: WindowsInitializationSettings(
            appName: 'You vs You',
            appUserModelId: 'Nizam.LifeOS.App',
            guid: '6b2f2b0e-8a0c-4f5e-9d61-2f0c1a7d9b21',
          ),
          linux: LinuxInitializationSettings(defaultActionName: 'Open'),
        ),
        onDidReceiveNotificationResponse: (r) {
          final p = r.payload;
          if (p != null && p.isNotEmpty) _actions.add(p);
        },
      );
      final android = _notes.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      await android?.requestNotificationsPermission();
      // Opens the system "Alarms & reminders" page: ask once only, the
      // scheduler falls back to inexact alarms when it is not granted.
      if (android != null && await android.canScheduleExactNotifications() != true && await secureRead('exact_alarm_asked') != '1') {
        await secureWrite('exact_alarm_asked', '1');
        await android.requestExactAlarmsPermission();
      }
      final launch = await _notes.getNotificationAppLaunchDetails();
      final p = launch?.notificationResponse?.payload;
      if (launch?.didNotificationLaunchApp == true && p != null) {
        Future.delayed(const Duration(milliseconds: 800), () => _actions.add(p));
      }
      _notifReady = true;
    } catch (e) {
      debugPrint('notifications init failed: $e');
    }
    _initWidgetClicks();
  }

  NotificationDetails _details(String channel) {
    final (name, desc) = _channels[channel] ?? ('General', '');
    return NotificationDetails(
      android: AndroidNotificationDetails(
        'nizam_$channel',
        name,
        channelDescription: desc,
        importance: channel == 'prayer' ? Importance.max : Importance.high,
        priority: Priority.high,
        category: channel == 'prayer' ? AndroidNotificationCategory.reminder : null,
      ),
      windows: const WindowsNotificationDetails(),
    );
  }

  @override
  Future<void> schedule(List<ScheduledNote> notes) async {
    if (!_notifReady) await initNotifications();
    if (!_notifReady) return;
    try {
      await _notes.cancelAllPendingNotifications();
    } catch (_) {
      try {
        await _notes.cancelAll();
      } catch (_) {}
    }
    final now = DateTime.now();
    // Android allows ~500 pending alarms; keep the nearest 60.
    final upcoming = notes.where((n) => n.at.isAfter(now)).toList()..sort((a, b) => a.at.compareTo(b.at));
    for (final n in upcoming.take(60)) {
      final when = tz.TZDateTime.from(n.at, tz.local);
      try {
        await _notes.zonedSchedule(
          id: n.id,
          scheduledDate: when,
          notificationDetails: _details(n.channel),
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          title: n.title,
          body: n.body,
          payload: 'open:${_sectionFor(n.channel)}',
        );
      } catch (_) {
        try {
          await _notes.zonedSchedule(
            id: n.id,
            scheduledDate: when,
            notificationDetails: _details(n.channel),
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            title: n.title,
            body: n.body,
            payload: 'open:${_sectionFor(n.channel)}',
          );
        } catch (e) {
          debugPrint('schedule failed: $e');
          break; // platform without scheduling support (e.g. some desktops)
        }
      }
    }
  }

  String _sectionFor(String channel) => switch (channel) {
        'prayer' => 'prayer',
        'habits' => 'habits',
        'training' => 'training',
        'digest' => 'overview',
        _ => 'tasks',
      };

  @override
  Future<void> showNow(String title, String body, {String channel = 'tasks'}) async {
    if (!_notifReady) await initNotifications();
    try {
      await _notes.show(
        id: DateTime.now().millisecondsSinceEpoch ~/ 1000 % 100000,
        title: title,
        body: body,
        notificationDetails: _details(channel),
        payload: 'open:${_sectionFor(channel)}',
      );
    } catch (_) {}
  }

  // ───────────── home widgets (Android) ─────────────
  static const _widgetProviders = [
    'com.seif.nizam.widgets.TodayTasksWidget',
    'com.seif.nizam.widgets.NextPrayerWidget',
    'com.seif.nizam.widgets.DayRingWidget',
    'com.seif.nizam.widgets.BudgetWidget',
    'com.seif.nizam.widgets.PrayerDayWidget',
  ];

  bool _widgetClicksReady = false;
  void _initWidgetClicks() {
    if (!Platform.isAndroid || _widgetClicksReady) return;
    _widgetClicksReady = true;
    // nizam://open/tasks → 'open:tasks', nizam://action/sleep → 'action:sleep'
    String decode(Uri u) => '${u.host}:${u.pathSegments.isEmpty ? '' : u.pathSegments.first}';
    HomeWidget.initiallyLaunchedFromHomeWidget().then((u) {
      if (u != null) Future.delayed(const Duration(milliseconds: 800), () => _actions.add(decode(u)));
    }).catchError((_) {});
    HomeWidget.widgetClicked.listen((u) {
      if (u != null) _actions.add(decode(u));
    }, onError: (_) {});
  }

  @override
  Future<void> updateWidgets(WidgetPayload p) async {
    if (!Platform.isAndroid) return;
    try {
      await HomeWidget.saveWidgetData<String>('tasks_json', jsonEncode(p.todayTasks.take(8).toList()));
      await HomeWidget.saveWidgetData<int>('tasks_done', p.tasksDone);
      await HomeWidget.saveWidgetData<int>('tasks_total', p.tasksTotal);
      await HomeWidget.saveWidgetData<String>('prayer_name', p.nextPrayerName);
      await HomeWidget.saveWidgetData<String>('prayer_at_ms', '${p.nextPrayerAt?.millisecondsSinceEpoch ?? 0}');
      await HomeWidget.saveWidgetData<String>('prayer_times_json', jsonEncode(p.prayerTimes));
      await HomeWidget.saveWidgetData<int>('habits_done', p.habitsDone);
      await HomeWidget.saveWidgetData<int>('habits_total', p.habitsTotal);
      await HomeWidget.saveWidgetData<String>('spent_today', p.spentToday.toStringAsFixed(1));
      await HomeWidget.saveWidgetData<String>('left_month', p.leftThisMonth.toStringAsFixed(0));
      await HomeWidget.saveWidgetData<String>('currency', p.currency == 'TND' ? 'DT' : p.currency);
      await HomeWidget.saveWidgetData<int>('streak', p.streak);
      await HomeWidget.saveWidgetData<String>('updated', DateTime.now().toIso8601String());
      for (final q in _widgetProviders) {
        await HomeWidget.updateWidget(qualifiedAndroidName: q);
      }
    } catch (e) {
      debugPrint('widget update failed: $e');
    }
  }

  @override
  Stream<String> get actions => _actions.stream;

  // ───────────── speech ─────────────
  @override
  Future<bool> speechAvailable() async {
    try {
      return await _speech.initialize(onStatus: _onStatus, onError: (_) {});
    } catch (_) {
      return false;
    }
  }

  void _onStatus(String status) {
    // The recognizer stops on silence; restart until the user presses stop.
    if ((status == 'done' || status == 'notListening') && _listening) {
      Future.delayed(const Duration(milliseconds: 250), () {
        if (_listening && !_speech.isListening) _listen();
      });
    }
  }

  /// Keeps what was heard before a pause, even when the recognizer stopped without a final result.
  void _commitPartial() {
    if (_partial.isNotEmpty) _committed = '$_committed $_partial'.trim();
    _partial = '';
  }

  void _listen() {
    _commitPartial();
    _speech.listen(
      onResult: (r) {
        if (r.finalResult) {
          _committed = '$_committed ${r.recognizedWords}'.trim();
          _partial = '';
          _onResult?.call(_committed, false);
        } else {
          _partial = r.recognizedWords;
          _onResult?.call('$_committed $_partial'.trim(), false);
        }
      },
      listenOptions: SpeechListenOptions(
        partialResults: true,
        listenMode: ListenMode.dictation,
        autoPunctuation: true,
        localeId: _locale,
        pauseFor: const Duration(seconds: 6),
        listenFor: const Duration(minutes: 10),
      ),
    );
  }

  @override
  Future<void> startListening({required void Function(String text, bool isFinal) onResult, String locale = 'en_US'}) async {
    if (!await speechAvailable()) throw StateError('Speech recognition unavailable');
    _committed = '';
    _partial = '';
    _locale = await _bestLocale(locale);
    _onResult = onResult;
    _listening = true;
    _listen();
  }

  /// The device's own id for the wanted language (e.g. 'fr-FR' vs 'fr_FR'), so French is really used.
  Future<String> _bestLocale(String wanted) async {
    try {
      final all = await _speech.locales();
      final norm = wanted.replaceAll('-', '_').toLowerCase();
      for (final l in all) {
        if (l.localeId.replaceAll('-', '_').toLowerCase() == norm) return l.localeId;
      }
      final lang = norm.split('_').first;
      for (final l in all) {
        if (l.localeId.toLowerCase().startsWith(lang)) return l.localeId;
      }
    } catch (_) {}
    return wanted;
  }

  @override
  Future<void> stopListening() async {
    _listening = false;
    await _speech.stop();
    await Future.delayed(const Duration(milliseconds: 300));
    _commitPartial();
    _onResult?.call(_committed.trim(), true);
    _onResult = null;
  }

  // ───────────── export / links ─────────────
  @override
  Future<String?> exportFile(String fileName, String content) async {
    try {
      Directory dir;
      if (Platform.isAndroid || Platform.isIOS) {
        dir = await getTemporaryDirectory();
      } else {
        dir = await getDownloadsDirectory() ?? await getApplicationDocumentsDirectory();
      }
      final f = File('${dir.path}${Platform.pathSeparator}$fileName');
      await f.writeAsString(content);
      if (Platform.isAndroid || Platform.isIOS) {
        await SharePlus.instance.share(ShareParams(files: [XFile(f.path)], subject: fileName, text: 'You vs You export'));
      }
      return f.path;
    } catch (e) {
      debugPrint('export failed: $e');
      return null;
    }
  }

  @override
  Future<void> openUrl(String url) async {
    try {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  @override
  Future<void> haptic() async {
    try {
      await HapticFeedback.lightImpact();
    } catch (_) {}
  }
}
