#!/usr/bin/env python3
"""
One-time platform setup for You vs You (run from the project root):

    python scripts/setup_platforms.py

1. Generates the android/, windows/ and web/ folders with `flutter create` (if missing).
2. Copies the home-screen widgets and launcher icons (android_overlay/) into android/,
   and the favicons / app icon (web_overlay/, windows_overlay/) into web/ and windows/.
3. Patches AndroidManifest.xml (permissions, widget receivers, notification
   receivers, widget-launch intent filter, speech recognizer query, app label).
4. Patches android/app/build.gradle(.kts): minSdk 24 + core library desugaring
   (required by flutter_local_notifications).
5. Sets the Windows window title to "You vs You".
6. Runs `flutter pub get`.
Safe to run several times (every patch checks whether it was already applied).
"""
import os
import re
import shutil
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ANDROID = os.path.join(ROOT, "android")
WINDOWS = os.path.join(ROOT, "windows")
WEB = os.path.join(ROOT, "web")
SHELL = os.name == "nt"
try:
    sys.stdout.reconfigure(encoding="utf-8")  # the ✓ marks on a Windows console
except Exception:
    pass


def run(cmd):
    print("›", cmd)
    r = subprocess.run(cmd, shell=True, cwd=ROOT)
    if r.returncode != 0:
        sys.exit(f"Command failed: {cmd}")


def read(p):
    with open(p, encoding="utf-8") as f:
        return f.read()


def write(p, s):
    with open(p, "w", encoding="utf-8", newline="\n") as f:
        f.write(s)


# 1 ─ platform folders
missing = [p for p, d in (("android", ANDROID), ("windows", WINDOWS), ("web", WEB)) if not os.path.isdir(d)]
if missing:
    sample_test = os.path.join(ROOT, "test", "widget_test.dart")
    had_sample_test = os.path.exists(sample_test)
    try:
        run(f"flutter create --org com.seif --project-name nizam --platforms {','.join(missing)} .")
    finally:
        # flutter create adds a counter-app test that does not compile here
        if not had_sample_test and os.path.exists(sample_test):
            os.remove(sample_test)

# 2 ─ widget sources
src = os.path.join(ROOT, "android_overlay")
for base, _, files in os.walk(src):
    rel = os.path.relpath(base, src)
    dst_dir = os.path.join(ANDROID, rel)
    os.makedirs(dst_dir, exist_ok=True)
    for f in files:
        shutil.copy2(os.path.join(base, f), os.path.join(dst_dir, f))
print("✓ widgets copied")

# 2b ─ app icons and favicons (built by scripts/make_brand.py)
for name, dst in (("web_overlay", WEB), ("windows_overlay", WINDOWS)):
    src = os.path.join(ROOT, name)
    if not os.path.isdir(src) or not os.path.isdir(dst):
        continue
    for base, _, files in os.walk(src):
        dst_dir = os.path.join(dst, os.path.relpath(base, src))
        os.makedirs(dst_dir, exist_ok=True)
        for f in files:
            shutil.copy2(os.path.join(base, f), os.path.join(dst_dir, f))
web_manifest = os.path.join(WEB, "manifest.json")
if os.path.exists(web_manifest):
    w = read(web_manifest).replace("#0175C2", "#000000")
    w = re.sub(r'"name": "[^"]*"', '"name": "You vs You"', w, count=1)
    w = re.sub(r'"short_name": "[^"]*"', '"short_name": "You vs You"', w, count=1)
    write(web_manifest, w)
web_index = os.path.join(WEB, "index.html")
if os.path.exists(web_index):
    w = read(web_index)
    w = re.sub(r"<title>[^<]*</title>", "<title>You vs You</title>", w)
    w = re.sub(r'(apple-mobile-web-app-title" content=")[^"]*"', r'\1You vs You"', w)
    write(web_index, w)
print("✓ icons copied")

# 3 ─ manifest
manifest_path = os.path.join(ANDROID, "app", "src", "main", "AndroidManifest.xml")
m = read(manifest_path)

perms = [
    "android.permission.INTERNET",
    "android.permission.POST_NOTIFICATIONS",
    "android.permission.SCHEDULE_EXACT_ALARM",
    "android.permission.RECEIVE_BOOT_COMPLETED",
    "android.permission.VIBRATE",
    "android.permission.RECORD_AUDIO",
    "android.permission.WAKE_LOCK",
]
for p in perms:
    if p not in m:
        m = m.replace("<application", f'<uses-permission android:name="{p}" />\n    <application', 1)

if "android.speech.RecognitionService" not in m:
    m = m.replace(
        "<application",
        '<queries>\n        <intent><action android:name="android.speech.RecognitionService" /></intent>\n    </queries>\n    <application',
        1,
    )

m = re.sub(r'android:label="[^"]*"', 'android:label="You vs You"', m, count=1)

launch = "es.antonborri.home_widget.action.LAUNCH"
if launch not in m:
    # add an intent-filter inside MainActivity
    m = re.sub(
        r'(<activity[^>]*android:name="\.MainActivity"[^>]*>)',
        r'\1\n            <intent-filter>\n                <action android:name="' + launch + r'" />\n            </intent-filter>',
        m,
        count=1,
        flags=re.S,
    )

widgets = [
    ("TodayTasksWidget", "widget_today_tasks_info"),
    ("ProjectsWidget", "widget_projects_info"),
    ("DayRingWidget", "widget_day_ring_info"),
    ("BudgetWidget", "widget_budget_info"),
]
# widgets that no longer exist (prayer widgets were removed)
for gone in ("NextPrayerWidget", "PrayerDayWidget"):
    m = re.sub(r'\s*<receiver android:name="\.widgets\.' + gone + r'".*?</receiver>', "", m, flags=re.S)
for f in ("layout/widget_next_prayer.xml", "layout/widget_prayer_day.xml", "xml/widget_next_prayer_info.xml", "xml/widget_prayer_day_info.xml"):
    old = os.path.join(ANDROID, "app", "src", "main", "res", f)
    if os.path.exists(old):
        os.remove(old)
receivers = ""
for cls, res in widgets:
    if f".widgets.{cls}" not in m:
        receivers += f"""
        <receiver android:name=".widgets.{cls}" android:exported="false">
            <intent-filter><action android:name="android.appwidget.action.APPWIDGET_UPDATE" /></intent-filter>
            <meta-data android:name="android.appwidget.provider" android:resource="@xml/{res}" />
        </receiver>"""
if "ScheduledNotificationReceiver" not in m:
    receivers += """
        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ActionBroadcastReceiver" />
        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver" />
        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">
            <intent-filter>
                <action android:name="android.intent.action.BOOT_COMPLETED"/>
                <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>
                <action android:name="android.intent.action.QUICKBOOT_POWERON" />
                <action android:name="com.htc.intent.action.QUICKBOOT_POWERON"/>
            </intent-filter>
        </receiver>"""
if receivers:
    m = m.replace("</application>", receivers + "\n    </application>", 1)
write(manifest_path, m)
print("✓ AndroidManifest.xml patched")

# 4 ─ gradle
kts = os.path.join(ANDROID, "app", "build.gradle.kts")
groovy = os.path.join(ANDROID, "app", "build.gradle")
if os.path.exists(kts):
    g = read(kts)
    g = re.sub(r"minSdk\s*=\s*[^\n]+", "minSdk = 24", g)
    if "isCoreLibraryDesugaringEnabled" not in g:
        g = re.sub(r"compileOptions\s*\{", "compileOptions {\n        isCoreLibraryDesugaringEnabled = true", g, count=1)
    if "desugar_jdk_libs" not in g:
        if re.search(r"\ndependencies\s*\{", g):
            g = re.sub(r"\ndependencies\s*\{", '\ndependencies {\n    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")', g, count=1)
        else:
            g += '\ndependencies {\n    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")\n}\n'
    write(kts, g)
elif os.path.exists(groovy):
    g = read(groovy)
    g = re.sub(r"minSdk(Version)?\s*=?\s*[^\n]+", "minSdkVersion 24", g)
    if "coreLibraryDesugaringEnabled" not in g:
        g = re.sub(r"compileOptions\s*\{", "compileOptions {\n        coreLibraryDesugaringEnabled true", g, count=1)
    if "desugar_jdk_libs" not in g:
        if re.search(r"\ndependencies\s*\{", g):
            g = re.sub(r"\ndependencies\s*\{", "\ndependencies {\n    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.1.5'", g, count=1)
        else:
            g += "\ndependencies {\n    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.1.5'\n}\n"
    write(groovy, g)
print("✓ gradle patched (minSdk 24, desugaring)")

# 5 ─ windows title
main_cpp = os.path.join(WINDOWS, "runner", "main.cpp")
if os.path.exists(main_cpp):
    c = read(main_cpp)
    c = c.replace('L"nizam"', 'L"You vs You"')
    c = c.replace("Win32Window::Size size(1280, 720);", "Win32Window::Size size(1440, 900);")
    write(main_cpp, c)
    print("✓ Windows window title")

# 6 ─ packages
run("flutter pub get")
print("\nDone. Next: `flutter run -d windows` or plug your phone and `flutter run -d <device>`.")
