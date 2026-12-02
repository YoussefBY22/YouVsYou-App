import '../../data/models/settings.dart';

/// A recurring commitment of the Work section (job search, classes, volunteering, shifts…).
/// Stored in [AppSettings.commitments] as 'id|title|1,3,5|HH:mm|HH:mm'.
class Commitment {
  final String id;
  String title;
  List<int> days; // 1 = Monday … 7 = Sunday
  String start;
  String end;
  Commitment({required this.id, required this.title, required this.days, required this.start, required this.end});

  static Commitment? parse(String raw) {
    final p = raw.split('|');
    if (p.length < 5) return null;
    return Commitment(
      id: p[0],
      title: p[1],
      days: p[2].split(',').map(int.tryParse).whereType<int>().where((d) => d >= 1 && d <= 7).toList(),
      start: p[3],
      end: p[4],
    );
  }

  String encode() => [id, title.replaceAll('|', '/'), days.join(','), start, end].join('|');
}

List<Commitment> commitmentsOf(AppSettings s) => s.commitments.map(Commitment.parse).whereType<Commitment>().toList();

const workStatuses = ['unemployed', 'employed', 'student', 'freelance'];

/// Statuses where fixed hours are the usual case (switched on when the status is chosen).
bool statusHasHours(String s) => s == 'employed' || s == 'student';
