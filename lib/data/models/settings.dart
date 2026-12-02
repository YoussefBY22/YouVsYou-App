import 'json.dart';

/// User preferences synced across devices (record id = 'settings').
/// Secrets (Supabase password, API keys) are NOT here — see [LocalSecrets].
class AppSettings {
  String theme; // 'dark' | 'light' | 'system'
  String lang; // 'en' | 'fr'
  String layout; // 'auto' | 'mobile' | 'desktop'
  String pinHash;
  String pinSalt;
  int autoLockMin; // 0 = lock on every resume
  String currency;
  String name;
  double monthlyBudget;
  int monthStartDay; // salary day: budget month starts on this day (1..28)

  // Work (Work section)
  String workStatus; // '' (not set) | 'unemployed' | 'employed' | 'student' | 'freelance'
  List<String> commitments; // 'id|title|1,3,5|HH:mm|HH:mm'
  bool workEnabled; // fixed hours below are used (calendar, ideal day)
  String workStart; // HH:mm
  String workEnd;
  List<int> workDays;

  // Prayer
  String city; // key in TunisiaCities
  double lat;
  double lng;
  List<int> prayerOffsets; // minutes, [fajr, sunrise, dhuhr, asr, maghrib, isha]
  bool prayerNotify;
  String mawaqitUrl; // optional link to the user's mosque on mawaqit.net
  int prayerPreNotifyMin; // reminder before end of prayer window
  int qadaBalance; // missed prayers still to make up

  // Notifications / reminders
  bool dailyDigest;
  String digestTime;
  bool eveningReview;
  String eveningTime;
  bool emailDigest;
  String email;

  // Sleep
  String sleepGoal; // target bedtime HH:mm
  int sleepTargetMin;

  // Gamification
  bool showXp;
  int bonusXp; // XP that does not come from data (tutorial rewards)

  // Tutorial
  bool tutorialPrompted; // the welcome offer was shown once
  List<String> tutorialDone; // finished modules (+ 'all' when the whole tour was done)

  // You vs You
  String idealWake; // HH:mm the ideal self wakes up
  List<String> prayerPlaces; // custom place labels added by the user
  String idealFocus; // what the ideal self's deep-work serves: e.g. 'career', 'business'

  AppSettings({
    this.theme = 'dark',
    this.lang = 'en',
    this.layout = 'auto',
    this.pinHash = '',
    this.pinSalt = '',
    this.autoLockMin = 2,
    this.currency = 'TND',
    this.name = 'Seif',
    this.monthlyBudget = 1200,
    this.monthStartDay = 1,
    this.workStatus = '',
    List<String>? commitments,
    this.workEnabled = false,
    this.workStart = '09:00',
    this.workEnd = '17:00',
    List<int>? workDays,
    this.city = 'tunis',
    this.lat = 36.8065,
    this.lng = 10.1815,
    List<int>? prayerOffsets,
    this.prayerNotify = false,
    this.mawaqitUrl = '',
    this.prayerPreNotifyMin = 20,
    this.qadaBalance = 0,
    this.dailyDigest = true,
    this.digestTime = '07:30',
    this.eveningReview = true,
    this.eveningTime = '21:30',
    this.emailDigest = false,
    this.email = '',
    this.sleepGoal = '23:30',
    this.sleepTargetMin = 450,
    this.showXp = true,
    this.bonusXp = 0,
    this.tutorialPrompted = false,
    List<String>? tutorialDone,
    this.idealWake = '05:00',
    List<String>? prayerPlaces,
    this.idealFocus = 'business',
  })  : workDays = workDays ?? [1, 2, 3, 4, 5],
        prayerOffsets = prayerOffsets ?? [0, 0, 0, 0, 0, 0],
        prayerPlaces = prayerPlaces ?? [],
        commitments = commitments ?? [],
        tutorialDone = tutorialDone ?? [];

  factory AppSettings.fromJson(Map<String, dynamic> j) => AppSettings(
        theme: jStr(j['theme'], 'dark'),
        lang: jStr(j['lang'], 'en'),
        layout: jStr(j['layout'], 'auto'),
        pinHash: jStr(j['pinHash']),
        pinSalt: jStr(j['pinSalt']),
        autoLockMin: jInt(j['autoLockMin'], 2),
        currency: jStr(j['currency'], 'TND'),
        name: jStr(j['name'], 'Seif'),
        monthlyBudget: jNum(j['monthlyBudget'], 1200),
        monthStartDay: jInt(j['monthStartDay'], 1),
        workStatus: jStr(j['workStatus']),
        commitments: j['commitments'] == null ? null : jStrList(j['commitments']),
        workEnabled: j['workStatus'] == null ? false : jBool(j['workEnabled']),
        workStart: jStr(j['workStart'], '09:00'),
        workEnd: jStr(j['workEnd'], '17:00'),
        workDays: j['workDays'] == null ? null : jIntList(j['workDays']),
        city: jStr(j['city'], 'tunis'),
        lat: jNum(j['lat'], 36.8065),
        lng: jNum(j['lng'], 10.1815),
        prayerOffsets: j['prayerOffsets'] == null ? null : jIntList(j['prayerOffsets']),
        // settings saved before the Work section existed: prayer reminders become opt-in
        prayerNotify: j['workStatus'] == null ? false : jBool(j['prayerNotify']),
        mawaqitUrl: jStr(j['mawaqitUrl']),
        prayerPreNotifyMin: jInt(j['prayerPreNotifyMin'], 20),
        qadaBalance: jInt(j['qadaBalance']),
        dailyDigest: jBool(j['dailyDigest'], true),
        digestTime: jStr(j['digestTime'], '07:30'),
        eveningReview: jBool(j['eveningReview'], true),
        eveningTime: jStr(j['eveningTime'], '21:30'),
        emailDigest: jBool(j['emailDigest']),
        email: jStr(j['email']),
        sleepGoal: jStr(j['sleepGoal'], '23:30'),
        sleepTargetMin: jInt(j['sleepTargetMin'], 450),
        showXp: jBool(j['showXp'], true),
        bonusXp: jInt(j['bonusXp']),
        tutorialPrompted: jBool(j['tutorialPrompted']),
        tutorialDone: j['tutorialDone'] == null ? null : jStrList(j['tutorialDone']),
        idealWake: jStr(j['idealWake'], '05:00'),
        prayerPlaces: j['prayerPlaces'] == null ? null : jStrList(j['prayerPlaces']),
        idealFocus: jStr(j['idealFocus'], 'business'),
      );

  Map<String, dynamic> toJson() => {
        'id': 'settings',
        'theme': theme,
        'lang': lang,
        'layout': layout,
        'pinHash': pinHash,
        'pinSalt': pinSalt,
        'autoLockMin': autoLockMin,
        'currency': currency,
        'name': name,
        'monthlyBudget': monthlyBudget,
        'monthStartDay': monthStartDay,
        'workStatus': workStatus,
        'commitments': commitments,
        'workEnabled': workEnabled,
        'workStart': workStart,
        'workEnd': workEnd,
        'workDays': workDays,
        'city': city,
        'lat': lat,
        'lng': lng,
        'prayerOffsets': prayerOffsets,
        'prayerNotify': prayerNotify,
        'mawaqitUrl': mawaqitUrl,
        'prayerPreNotifyMin': prayerPreNotifyMin,
        'qadaBalance': qadaBalance,
        'dailyDigest': dailyDigest,
        'digestTime': digestTime,
        'eveningReview': eveningReview,
        'eveningTime': eveningTime,
        'emailDigest': emailDigest,
        'email': email,
        'sleepGoal': sleepGoal,
        'sleepTargetMin': sleepTargetMin,
        'showXp': showXp,
        'bonusXp': bonusXp,
        'tutorialPrompted': tutorialPrompted,
        'tutorialDone': tutorialDone,
        'idealWake': idealWake,
        'prayerPlaces': prayerPlaces,
        'idealFocus': idealFocus,
      };
}

/// Device-local secrets, kept in secure storage (Keystore / DPAPI), never synced.
class LocalSecrets {
  String supabaseUrl;
  String supabaseAnonKey;
  String supabaseEmail;
  String supabasePassword;
  String refreshToken;
  String emailjsService;
  String emailjsTemplate;
  String emailjsPublicKey;
  String emailjsPrivateKey;
  String aiMode; // 'edge' (Supabase function) | 'direct' | 'off'
  String aiProvider; // 'anthropic' | 'openai'
  String aiKey;
  String aiModel;

  LocalSecrets({
    this.supabaseUrl = '',
    this.supabaseAnonKey = '',
    this.supabaseEmail = '',
    this.supabasePassword = '',
    this.refreshToken = '',
    this.emailjsService = '',
    this.emailjsTemplate = '',
    this.emailjsPublicKey = '',
    this.emailjsPrivateKey = '',
    this.aiMode = 'edge',
    this.aiProvider = 'anthropic',
    this.aiKey = '',
    this.aiModel = '',
  });

  bool get supabaseReady => supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty && supabaseEmail.isNotEmpty;
  bool get emailReady => emailjsService.isNotEmpty && emailjsTemplate.isNotEmpty && emailjsPublicKey.isNotEmpty;

  factory LocalSecrets.fromJson(Map<String, dynamic> j) => LocalSecrets(
        supabaseUrl: jStr(j['supabaseUrl']),
        supabaseAnonKey: jStr(j['supabaseAnonKey']),
        supabaseEmail: jStr(j['supabaseEmail']),
        supabasePassword: jStr(j['supabasePassword']),
        refreshToken: jStr(j['refreshToken']),
        emailjsService: jStr(j['emailjsService']),
        emailjsTemplate: jStr(j['emailjsTemplate']),
        emailjsPublicKey: jStr(j['emailjsPublicKey']),
        emailjsPrivateKey: jStr(j['emailjsPrivateKey']),
        aiMode: jStr(j['aiMode'], 'edge'),
        aiProvider: jStr(j['aiProvider'], 'anthropic'),
        aiKey: jStr(j['aiKey']),
        aiModel: jStr(j['aiModel']),
      );

  Map<String, dynamic> toJson() => {
        'supabaseUrl': supabaseUrl,
        'supabaseAnonKey': supabaseAnonKey,
        'supabaseEmail': supabaseEmail,
        'supabasePassword': supabasePassword,
        'refreshToken': refreshToken,
        'emailjsService': emailjsService,
        'emailjsTemplate': emailjsTemplate,
        'emailjsPublicKey': emailjsPublicKey,
        'emailjsPrivateKey': emailjsPrivateKey,
        'aiMode': aiMode,
        'aiProvider': aiProvider,
        'aiKey': aiKey,
        'aiModel': aiModel,
      };
}
