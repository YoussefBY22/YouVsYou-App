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
