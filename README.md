# Nizam — Life OS personnel

Application Flutter **mobile (Android) + desktop (Windows)**, un seul code, deux designs séparés.
Tâches, projets (slate + timeline), habitudes (grille mensuelle + XP), objectifs, calendrier unifié,
entraînement (chrono de repos), prière (horaires Tunisie hors-ligne + suivi), budget (TND), sommeil,
widgets Android, notifications, plan vocal → tâches, sync Supabase, export JSON / e-mail.

## Démarrage (sur ton PC)

Prérequis : **Flutter stable récent (≥ 3.44)** — `flutter upgrade`, Android Studio (SDK Android), Visual Studio 2022 « Desktop C++ » pour Windows, Python 3.

```bash
cd nizam
python scripts/setup_platforms.py     # génère android/ et windows/, installe les widgets, patch manifest/gradle, pub get
flutter run -d windows                # version desktop
flutter run -d <ton-telephone>        # version mobile (débogage USB activé)
```

Code PIN par défaut : **0000** (à changer dans *Account › Security*).
Au premier lancement, des **données de démo** sont chargées pour voir les dashboards remplis → *Account › Data › Remove demo data*.

Lancer sans plugins (aperçu rapide, données en mémoire) : `flutter run -t lib/main_preview.dart -d windows`.

### Build de release
```bash
flutter build apk --release           # build/app/outputs/flutter-apk/app-release.apk → installer sur le téléphone
flutter build windows --release       # build/windows/x64/runner/Release/ → copier le dossier, lancer nizam.exe
```

## Sync Supabase (mêmes données sur téléphone et PC)
1. Crée un projet gratuit sur supabase.com.
2. *SQL editor* → colle et exécute `supabase/schema.sql` (table unique `records` + RLS : seul ton utilisateur voit ses lignes).
3. *Authentication › Users › Add user* : ton e-mail + mot de passe (désactive les inscriptions publiques : *Authentication › Sign In / Providers › Allow new users to sign up* = off).
4. Dans l'app : *Account › Sync* → URL du projet, clé `anon`, e-mail, mot de passe → Save → Sync now. Faire pareil sur l'autre appareil.

Fonctionnement : tout est d'abord enregistré en local (fichier JSON dans le dossier privé de l'app), puis poussé/tiré toutes les 2 min et à chaque modification. Conflit → la modification la plus récente gagne. Hors-ligne OK.

## Plan vocal (IA)
*Projects › Plan with voice* ou bouton **+** → Voice plan. La dictée utilise la reconnaissance vocale du téléphone (gratuite). L'organisation « intelligente » (nettoyage, ordre, durées, échéancier) :
- **Recommandé** : Edge Function Supabase (la clé API reste sur le serveur)
  ```bash
  npm i -g supabase && supabase login && supabase link --project-ref <ref>
  supabase secrets set ANTHROPIC_API_KEY=sk-ant-...      # ou OPENAI_API_KEY=...
  supabase functions deploy voice-plan
  ```
- ou *Account › AI* → Direct API key ; ou Off → organisateur local hors-ligne (heuristique).

## E-mails (EmailJS)
Crée un service + un template sur emailjs.com avec les variables `{{to_email}}`, `{{subject}}`, `{{message}}` → *Account › Email*. Sert au digest du matin et à l'envoi de la sauvegarde JSON.

## Widgets Android (appui long sur l'écran d'accueil › Widgets › Nizam)
| Widget | Taille | Contenu |
|---|---|---|
| Today | 4×2 | tâches du jour + progression |
| Next prayer | 2×2 | prochaine prière + compte à rebours live |
| Prayer times | 4×1 | 5 horaires du jour, prières faites cochées |
| Day ring | 2×2 | anneau habitudes + tâches, série 🔥 |
| Budget | 4×1 | reste du mois, dépensé aujourd'hui, « + Spend », bouton sommeil ☾ |

## Architecture
Voir `docs/DEV_GUIDE.md`. En bref : `lib/features/<module>/` contient pour chaque écran une vue **mobile** et une vue **desktop** indépendantes ; la logique pure est dans `lib/logic/`, les données dans `lib/data/`, l'état global dans `lib/state/app_state.dart`, tout ce qui touche aux plugins natifs dans `lib/platform_impl/`.

Tests logiques : `dart run test/logic_test.dart`.
