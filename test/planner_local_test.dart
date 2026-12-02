// ignore_for_file: avoid_print
import '../lib/features/projects/planner_local.dart';

void main() {
  const fr = "Euh alors je veux, du coup, lancer un projet site portfolio, en fait voilà. "
      "D'abord je dois faire la maquette, la maquette du site, donc donc c'est important. "
      "Ensuite écrire le contenu des pages, ben genre les textes, quoi. "
      "Après ça envoyer un mail à Karim, et puis déployer le site. "
      "Chaque jour réviser 30 minutes de CSS. Les tâches sont: acheter le domaine, configurer le DNS et tester le site. "
      "D'ici 3 semaines je veux avoir fini.";
  const en = "Um so, I want to learn Flutter, like you know, in the next 2 months. "
      "First, watch the official course. Then, build a small todo app, then build a small todo app. "
      "Also read the docs every day for 20 minutes, and call Sam about the review tomorrow. "
      "\n- publish it on GitHub\n- write a blog post";
  const phases = "I want to create a project going to work. The first phase is to wake up, it consists of drinking water, praying and taking a shower. "
      "The second phase is to get ready, it consists of getting dressed and eating breakfast. The third phase is to go to work, take the bus then walk to the office.";
  final ph = localOrganize(phases);
  print('PHASES: ${ph.projectName}');
  for (final t in ph.tasks) {
    print('  - ${t.title} after=${t.afterPrevious} ${t.subtasks}');
  }
  if (ph.tasks.length != 3) throw StateError('expected 3 phases, got ${ph.tasks.length}');
  if (ph.tasks[0].subtasks.length != 3) throw StateError('phase 1 should have 3 steps: ${ph.tasks[0].subtasks}');
  if (!ph.tasks[1].afterPrevious || ph.tasks[0].afterPrevious) throw StateError('phases must be chained');
  const phFr = "Projet aller au travail. La première étape c'est se réveiller, elle consiste à boire de l'eau, prier et prendre une douche. "
      "La deuxième étape est se préparer : s'habiller, petit-déjeuner. La troisième étape est d'aller au travail, prendre le bus puis marcher.";
  final pf = localOrganize(phFr);
  for (final t in pf.tasks) {
    print('  - ${t.title} after=${t.afterPrevious} ${t.subtasks}');
  }
  if (pf.tasks.length != 3 || pf.tasks[0].subtasks.length != 3) throw StateError('FR phases wrong');
  for (final s in [fr, en]) {
    final p = localOrganize(s);
    print('PROJECT: ${p.projectName} [${p.kind}] end=${p.endInDays}');
    print('SUMMARY: ${p.summary}');
    print('CLEAN: ${p.cleanTranscript}');
    for (final t in p.tasks) {
      print('  - ${t.title} | ${t.estimateMin}m | day+${t.dayOffset} | p${t.priority} | ${t.recurrence}');
    }
    for (final m in p.milestones) {
      print('  * ${m.title} +${m.dayOffset}');
    }
    print('');
    if (p.tasks.isEmpty) throw StateError('no tasks found');
  }
}
