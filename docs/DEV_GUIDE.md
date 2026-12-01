# You vs You — developer guide (read before touching a feature)

Flutter app (Android phone + Windows desktop) for one user. Local-first JSON store, synced to Supabase.
English UI by default, French optional. Dark theme first, light theme supported.

## Layout of the code
```
lib/
  app/app.dart                 MaterialApp, theme, lock gate
  core/theme/tokens.dart       NzColors (use NzColors.of(context)), Nz (spacing/radius/durations/palette), NzText (type scale)
  core/theme/icons.dart        NzIcons.of('key') – string-keyed icons stored in data
  core/i18n/                   t('key', {'n': 3}); one strings file per feature in core/i18n/strings/<feature>_strings.dart
  core/utils/                  dates.dart (dayKey, today(), shortDate, longDate, relativeDay, clock, fmtDuration, hm…), format.dart (money, pct)
  data/models/models.dart      ALL domain models (Task, Project, Habit, Goal, Txn, TxnCategory, RecurringRule, SavingsGoal,
                               WorkoutType, WorkoutSession, PersonalRecord, PrayerDay, SleepLog, CalEvent) + Col names
  data/models/settings.dart    AppSettings (synced) and LocalSecrets (device-only)
  logic/                       pure Dart: prayer_times.dart, hijri.dart, stats.dart (streaks, budget sums, XP, progress…)
  state/app_state.dart         AppState: repos + mutation helpers. Access with context.app (rebuilds) / context.appRead (callbacks)
  ui/kit/kit.dart              ONE import for screens: material + tokens + i18n + utils + models + stats + state + all kit widgets
  ui/shell/                    desktop sidebar/topbar, mobile bottom bar, quick add (+), search
  features/<feature>/          <feature>_page.dart (XPage → XMobileView / XDesktopView) + editors/widgets of that feature
  platform_impl/               plugin code (notifications, widgets, speech, secure storage). Not analyzable in the cloud.
```

## Rules
1. Screens import only `package:nizam/ui/kit/kit.dart` style relative import: `import '../../ui/kit/kit.dart';` (+ files in their own feature folder, + `logic/…` if needed).
2. **Never import a plugin package** in features. Need a native capability? Use `context.appRead.platform` (PlatformServices).
3. Each page has two independent views: `XMobileView` (phone, vertical, thumb-friendly, MobileScroll + MobileHeader) and
   `XDesktopView` (wide, multi-column grid of Panels, DesktopScroll + PageTitle). Keep them in separate files when large:
   `features/x/x_mobile.dart`, `features/x/x_desktop.dart`, shared widgets in `features/x/widgets/…`.
4. Data: read `app.tasks.all`, `app.habits.byId(id)`… Mutate: modify the object then `app.tasks.save(obj)` (or helpers like
   `app.toggleTask`, `app.checkHabit`, `app.addTxn`, `app.markPrayer`). Every save persists + syncs + rebuilds automatically.
   New ids: `newId()`. Never keep your own copy of data in widget state beyond form editing.
5. Strings: every user-visible string goes through `t('feature.key')`. Add EN **and** FR in your feature's strings file.
   Keys are prefixed with the feature name. Shared keys (nav.*, common.*, quick.*, prayer.<slot>) live in core_strings.dart (do not edit).
6. Design language (from the reference shots — do NOT invent another style):
   - near-black canvas, graphite `Panel`s with 1px border, radius 20; white "done" pills, bronze "moving" pills, graphite "waiting" pills;
     amber→orange gradient (`c.accentGradient`) ONLY for the one key metric per screen (hero card / primary button / highlight bar).
   - Typography: NzText.h1 page title + NzText.small muted subtitle ("7 jobs in post, 3 due this week"). Numbers: NzText.number(size).
   - Components to reuse: Panel, PanelHeader, PageTitle, MobileHeader, Pressable, NzButton, NzIconButton, StatusChip, MetaItem,
     IconTile, AvatarStack, EmptyState, AnimatedNumber, Overline, FadeIn (staggered entrance – pass index),
     PillBar/PillSeg, ProgressLine, ProgressRing, Donut, BarChart, LineChart, HeatGrid, GanttTimeline/GanttRow,
     SlidingTabs (pill or underline), ChoiceRow, NzField, FieldRow, SwitchRow, NumberPad,
     showNzSheet (bottom sheet on phone / dialog on desktop), confirm(), pickDate(), pickTime(), toast().
   - Little text, lots of glanceable numbers, rings and bars. One tap to do the common action. Smooth animations (kit widgets already animate).
   - Colors from data: `paletteColor(index)`.
7. Navigation: `Nav.goTo(context, Section.budget)` switches section; `Nav.push(context, DetailPage())` opens a detail page inside the section.
8. Check your work: `/opt/sdk/check.sh features/<yourfeature>` (dart analyze of the whole app, filtered). It must say no errors/warnings for your files.
   It takes ~20-40 s; don't run it after every tiny edit. Do not edit files outside your assigned folders except your strings file;
   if you need something in core/kit, write it inside your feature folder instead.
9. Flutter ≥3.29 APIs: use `color.withValues(alpha: x)` (not withOpacity), `WidgetStateProperty`. `Category` model is named `TxnCategory`.
