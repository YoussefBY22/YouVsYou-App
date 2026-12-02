# Plan de travail — Tutoriel interactif dans l'application

Document de préparation (pas de code encore). Objectif : quand on démarre le tutoriel, on enchaîne sans allers-retours.
Rédigé le 02/12/2026 à partir de la lecture du code (shell, barre du haut, recherche, bouton +, compte, réglages, XP).

---

## 0. Réponses rapides

**Le C++ de Visual Studio, c'est pour quoi ?**
Uniquement pour compiler la **version Windows** (une vraie application `.exe`). Flutter la génère avec les outils C++ de Microsoft.
- **Web** : aucun C++ nécessaire, ça tourne dans le navigateur.
- **Android** : aucun C++ nécessaire (déjà compilé et installé sur le Redmi).
- L'app est donc **les trois** : Android, Windows (bureau) et web. Windows et web partagent la **même mise en page « grand écran »** ; le téléphone a sa mise en page « mobile ». Le tutoriel doit donc fonctionner dans **deux mises en page** (mobile, grand écran), pas dans trois.

**Page vierge sur la version web (à traiter en premier demain)**
Ton serveur renvoyait bien tous les fichiers (200). Hypothèse la plus probable : le moteur de rendu Flutter web (CanvasKit) est téléchargé **depuis un CDN Google** par défaut ; si ton navigateur ou ton réseau le bloque, la page reste blanche. Piste de correction : compiler avec `flutter build web -t lib/main_preview.dart --release --no-web-resources-cdn` (moteur embarqué dans `build/web/canvaskit/`). À confirmer avec la console du navigateur (F12 › Console). Le tutoriel doit pouvoir se tester sur le web, donc on règle ça d'abord.

---

## 1. Ce que dit le code aujourd'hui (et qui compte pour le tutoriel)

| Sujet | Constat |
|---|---|
| Navigation | 12 sections : `overview, rival (You vs You), tasks, projects, calendar, habits, goals, training, prayer, budget, sleep, settings (Compte)`. Définies dans `lib/ui/shell/nav.dart`. |
| Grand écran | Barre latérale (`_Sidebar`) + barre du haut (`_TopBar`) + carte « live » en bas à gauche. Fichier `lib/ui/shell/shell.dart`. |
| Mobile | Barre du bas : Accueil, Tâches, **+**, Budget, Menu. Le **Menu** ouvre une feuille avec les 9 autres sections (dont Compte). |
| Pages | Chaque section a une vue **mobile** et une vue **desktop** séparées (`x_mobile.dart` / `x_desktop.dart`). Les éléments à surligner ne sont donc **pas les mêmes** selon la mise en page. |
| Repères d'interface | **Aucun** `GlobalKey` ni système de repères existant pour surligner un élément. À créer. |
| Réglages | `AppSettings` (`lib/data/models/settings.dart`) est **synchronisé** entre appareils. Bon endroit pour « tutoriel déjà vu » et « modules terminés ». |
| Compte | `SettingsCat` (profil, apparence, sécurité, travail, prière, notifications, sync, e-mail, IA, données, à propos). Mobile : liste de lignes ; desktop : menu à gauche. Il faut y ajouter **Tutoriel**. |
| Textes | Un fichier par module dans `lib/core/i18n/strings/`, EN + FR, enregistrés dans `registry.dart`. Le tutoriel suivra la langue choisie. |
| Données de démo | Chargées au premier lancement (ids `demo-…`). Supprimables dans Compte › Données. |
| Tests | Pas de `flutter_test` dans le projet (tests en `dart run`). Il faudra l'ajouter pour tester les écrans du tutoriel. |

### Ce que les éléments de la barre du haut font réellement (matière du tutoriel « Accueil »)

- **Recherche** (barre ou `Ctrl K`) : cherche, par texte contenu, dans **projets** (nom, sous-titre), **tâches** (titre, notes), **habitudes**, **objectifs**, **événements**, **transactions** (la note uniquement, 20 max). 40 résultats max ; toucher un résultat ouvre la **section** concernée (pas l'élément précis).
- **Date** : pastille d'information, **non cliquable**.
- **Nouveau / +** : feuille de 10 actions rapides : tâche, dépense, plan vocal, séance, événement, revenu, projet, habitude, objectif, dormir/réveil.
- **Pastille cloud** (« Local only ») : gris = pas de synchronisation configurée ; vert = synchronisé ; ambre = en cours ; rouge = erreur. **Cliquable** : lance une synchronisation. S'active dans Compte › Sync.
- **Soleil/lune** : bascule thème sombre/clair.
- **Avatar + Niveau** : ouvre Compte. L'anneau = progression vers le niveau suivant.
- **Barre latérale** : sections, pastilles (nombre de tâches du jour, événements du jour), cadenas = verrouiller. **Carte du bas** : chrono de séance en cours, sinon compte à rebours de la prochaine prière.
- **XP / niveau** (`lib/logic/stats.dart`) : habitude validée +10 · tâche terminée +15 (+10 si priorité haute ; récurrente +10 par jour) · prière à l'heure +20, en groupe +25, en retard/rattrapée +8 · séance +40 · nuit dans la cible ±45 min +15. Le niveau *n* demande 500 × *n* XP.
- **Mobile** : pas de barre latérale ni de date ; avatar en haut à droite = Compte ; Menu = autres sections.

---

## 2. Conception du moteur

Dossier à créer : `lib/features/tutorial/`.

### 2.1 Briques

1. **`TutorialTarget(id, shape, child)`** — petit widget à poser autour d'un élément. Il enregistre sa position dans un registre (par `id`). Ex. : `topbar.search`, `topbar.new`, `topbar.sync`, `budget.leftToSpend`.
2. **`TutorialOverlay`** — monté **une seule fois** au-dessus de tout (y compris des feuilles et boîtes de dialogue). Dessine : voile sombre, **découpe + anneau pulsant** (cercle ou carré arrondi) sur le(s) élément(s) ciblé(s), et une **carte d'explication** placée au mieux (haut/bas) avec Précédent / Suivant / Passer ce module / Quitter et « 3/12 ».
3. **`TutorialStep`** — une étape, déclarée comme **donnée** (pas du code d'interface) :
   - `id`, `module`, `targets` (une ou plusieurs cibles, chacune avec sa forme : cercle ou carré),
   - `titleKey`, `bodyKey` (EN/FR),
   - `kind` : `info` (non cliquable, simple lecture) · `tap` (« touche ici ») · `do` (action à réaliser),
   - `onlyOn` : `mobile` / `desktop` / `both` (la cible diffère selon la mise en page),
   - `prepare` : naviguer vers la section / l'onglet / ouvrir la feuille avant d'afficher l'étape,
   - `waitFor` (pour `do`) : condition sur l'état de l'app (ex. nombre de dépenses +1) avec bouton **« Simuler pour moi »** si la personne ne veut pas créer de vraies données.
4. **Légende visuelle fixe** (demandée) : anneau **ambre plein** = tu peux toucher ; anneau **gris pointillé** = information, non cliquable ; carré = zone, cercle = bouton/icône.
5. **Sélecteur de modules** : « Tout voir » · « Choisir les modules » (cases à cocher, durée estimée, coche verte sur ceux déjà faits) · « Passer ». Sauter un module entier ou une étape à tout moment.

### 2.2 Déclenchement et accès

- **Première connexion de toute la vie** : après le déverrouillage, fenêtre d'accueil : *« Voici le tutoriel complet de l'application. Il peut être un peu long. Tu pourras le revoir à tout moment dans Compte › Tutoriel. »* + surlignage du bouton **Compte** (sidebar sur grand écran ; Menu › Compte sur mobile) → **Tout voir / Choisir / Passer**.
- Ne s'affiche plus automatiquement ensuite (réglage synchronisé `tutorialPrompted`).
- **Accès permanent** : nouvelle catégorie **Tutoriel** dans Compte (mobile et desktop), avec l'état par module.
- Réglages à ajouter dans `AppSettings` (avec valeurs par défaut, donc compatible avec les données existantes) : `tutorialPrompted` (bool), `tutorialDone` (liste d'ids de modules).

### 2.3 Étapes interactives

L'étape `do` écoute l'état (`AppState` notifie déjà à chaque modification) et passe à la suite quand la condition est vraie. Exemples : créer une tâche, la cocher, saisir une dépense puis un revenu, créer un objectif d'épargne, valider une habitude, lancer et arrêter une séance (chrono de repos), marquer une prière, « Je vais dormir ».
- Tout ce qui est créé pendant le tutoriel est **repérable** (id préfixé `tuto-`) pour proposer à la fin **« Supprimer ce que j'ai créé »**.
- Sur la version web (données en mémoire) tout se passe en session, sans risque.

### 2.4 Anti-allers-retours (le point clé)

- Les étapes sont des **données** liées à des **ids stables** : quand l'interface change, on déplace le repère, pas le texte.
- Un **test de garde** parcourt toutes les étapes dans les deux mises en page et échoue si un `targetId` n'existe pas à l'écran. Ainsi une correction du budget (ou autre) qui casse une étape se voit tout de suite.
- Un script de **captures automatiques** (celui utilisé pour le README, à ranger dans `tool/`) rejoue le tutoriel et sort une image par étape : on relit tout d'un coup d'œil, mobile et web.

---

## 3. Ordre de travail

| # | Étape | Taille | Pourquoi dans cet ordre |
|---|---|---|---|
| 0 | **Tes corrections de l'app (surtout Budget)** + page vierge web | M | Le tutoriel décrit l'interface finale : on la fige d'abord. |
| 1 | **Moteur** : registre, overlay, étapes, légende, persistance, entrée dans Compte, sélecteur | L | Tout le reste en dépend. |
| 2 | **Tranche verticale** : 4–5 étapes de l'Accueil (barre du haut) de bout en bout, mobile + web | S | Valide le moteur sur du réel avant de multiplier les étapes. |
| 3 | **Modules, un par un** (repères + étapes + textes EN/FR + test de garde + captures) : Accueil · You vs You · Tâches · Projets · Calendrier · Habitudes · Objectifs · Entraînement · Prière · **Budget** · Sommeil · Compte | L (≈ S–M chacun) | Chaque module est livrable seul ; on peut s'arrêter en route. |
| 4 | **Étapes interactives** + « Supprimer ce que j'ai créé » | M | Une fois le contenu en place. |
| 5 | **Finition** : accueil première connexion, flux « Passer », tests, README (section Tutoriel), PR | M | |

Chaque module suit la même fiche : (1) inventorier les éléments cliquables et non cliquables en lisant la vue mobile **et** la vue desktop ; (2) poser les `TutorialTarget` ; (3) écrire les étapes ; (4) textes EN + FR ; (5) test de garde ; (6) captures de contrôle.

### Inventaire des modules (à compléter en lisant chaque page au moment de l'étape 3)

- **Accueil** : éléments de la barre du haut (section 1 ci-dessus, déjà analysés). Cartes à détailler : « Where life stands » (StandsPanel), Life pulse, Up next, Habits today, Balance, Sleep, Budget hero, Task status, Next prayer, XP, Training week. Mobile : héros ambre (score du jour, prière, reste à dépenser), pastilles, « Aujourd'hui », etc.
- **You vs You** : onglets Duel, Journée idéale, Historique, Comparer, Standards.
- **Tâches** : Aujourd'hui / À venir / Tableau / Toutes ; ajout en une ligne ; priorités, durées, récurrence.
- **Projets** : Ardoise / Chronologie ; plan vocal.
- **Calendrier** : Jour / Semaine / Mois ; export ICS.
- **Habitudes** : grille mensuelle, séries, XP.
- **Objectifs** : horizons (mois, trimestre, année, vie), compteurs.
- **Entraînement** : lancer une séance, chrono de repos, records.
- **Prière** : marquage (à l'heure / mosquée / en retard / manquée / rattrapée), lieux, qibla.
- **Budget** : Aperçu, Transactions, Épargne, Plan (jour de paie, récurrents, plafonds). **Étape à rédiger après tes corrections.**
- **Sommeil** : « Je vais dormir », dette, régularité.
- **Compte** : profil, apparence, sécurité (PIN), travail, prière, notifications, sync, e-mail, IA, données, à propos.

---

## 4. Décisions à prendre demain (réponses courtes suffisent)

1. **Quand marquer le tutoriel comme « vu » ?** Proposition : dès que la fenêtre d'accueil est affichée (même si on la ferme), pour ne jamais le réimposer.
2. **Données créées pendant les étapes interactives** : garder, ou proposer systématiquement de les supprimer à la fin ? (proposition : proposer, jamais supprimer sans demander)
3. **Utilisateurs déjà en place** (avec de vraies données) : ne pas déclencher l'accueil automatique, seulement l'accès via Compte ? (proposition : oui)
4. **Étapes « Simuler pour moi »** : acceptées comme alternative aux actions réelles ? (proposition : oui, pour ne jamais bloquer)
5. **Prénom des données de démo** : « Seif » aujourd'hui (visible dans les captures du README). Le remplacer par « Youssef » ?
6. **Ta liste de corrections** (Budget en tête) : à me donner en début de session, je les traite avant le moteur.

---

## 5. Hors périmètre pour l'instant

Voix off / vidéo, tutoriel contextuel permanent (bulles d'aide partout), traduction autre que EN/FR, version Windows compilée (reste bloquée par Mode développeur + composants C++ de Visual Studio).
