# Retours utilisateur V2 (02/12/2026) — liste de contrôle

Statut : [ ] à faire · [x] fait et vérifié · [~] partiel (voir note)

## Général
- [x] G1 Logo fourni partout (icône, écran de verrouillage, interface), fond noir
- [x] G2 La barre du bas ne doit plus masquer les feuilles d'ajout/édition (bouton Enregistrer)
- [x] G3 La notification « supprimé » disparaît seule après ~3 s
- [~] G4 La plupart des blocs sont cliquables : fenêtre de détail, fermeture en touchant derrière ou par la croix
## Budget
- [x] B1 Filtrer par jour, choisir mois et année
- [x] B2 Bloc de période cliquable : calendrier jour par jour, par année, depuis le début (gains, dépenses, catégories)
- [x] B3 Changer la période aussi depuis la vue d'ensemble
- [x] B4 Onglet « Transactions » renommé « Flux », avec un titre dans la page
- [x] B5 Revenu hebdomadaire (100 DT le dimanche) compréhensible (433,33/mois)
- [x] B6 « Reste à dépenser » compréhensible (375 DT affichés sans les avoir)
- [x] B7 « Net conservé » supprimé ; bloc Épargne = argent total par comptes (banque, espèces, cachette, « ne pas toucher »), négatif en rouge = dette
- [x] B8 Dettes
- [x] B9 Retirer de l'argent d'un objectif d'épargne
- [x] B10 « 6 dernières périodes » cliquable avec détail par mois
- [x] B11 Graphique des dépenses quotidiennes : inchangé
## Tâches
- [x] T1 Puce de priorité lisible ; haute rouge, normale verte, basse jaune ; visible dans la liste
- [x] T2 Statut « Échouée » ; voir toutes les échouées
- [x] T3 Glisser à gauche : court = échouée, long = supprimer
- [x] T4 Historique des tâches terminées par date
- [x] T5 Dépendances entre tâches, visibles (numéros de même couleur)
- [x] T6 Tableau en colonnes empilées verticalement, cartes plus basses, animation vers Terminé, boutons rapides
- [x] T7 Appui long : sous-tâches
## Projets
- [x] P1 Phases et sous-tâches avec dépendances
- [x] P2 Plan écrit : ne plus perdre la première phase ; tester avec « aller au travail » en 3 phases
- [~] P3 Dictée : reprendre après une pause sans effacer
- [~] P4 Dictée en français (bascule EN/FR conservée)
## Accueil, widgets, travail, idéal, prière
- [x] W1 Aucun widget de prière ; widget Habitudes ouvre Habitudes ; nouveaux widgets (projets…)
- [x] V1 Rubrique « Travail » : statut (sans emploi / employé), engagements ; ne plus supposer 9 h-17 h
- [x] V2 Le « toi idéal » avance chaque jour à partir des objectifs réels
- [x] R1 Prière en retrait ; notifications désactivées par défaut
- [x] R2 Suivi : à l'heure, mosquée, surérogatoires, lieu, heure ; Mawaqit facultatif
## Ensuite
- [x] X1 Tester comme utilisateur et corriger tout ce qui est trouvé en plus
  (Fajr notée à 16:10, « 1 commitments », numéros du mois coupés, page Travail du bureau
  au milieu de l'écran, chiffre du meilleur toi qui sautait après la visite de You vs You,
  texte manquant dans Engagements, pas de dictée sur la page Projets du bureau)
- [x] X2 Tutoriel (voir PLAN_TUTORIEL.md), explique l'XP, récompense en XP à la fin
  (+20 par module, +100 pour le tour complet, une seule fois ; Compte › Tutoriel)
- [x] X3 Page web vierge : construction avec `--no-web-resources-cdn` (plus de dépendance
  au CDN). Le navigateur intégré de l'app Claude ne dessine rien quand son panneau est
  masqué : ce n'est pas l'application.
