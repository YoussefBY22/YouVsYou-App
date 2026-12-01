/// JSON helpers shared by models. All timestamps are stored as ISO-8601 local strings.
library;

DateTime? jDate(Object? v) => v == null ? null : DateTime.tryParse(v as String);
String? jDateOut(DateTime? d) => d?.toIso8601String();
double jNum(Object? v, [double def = 0]) => v == null ? def : (v as num).toDouble();
int jInt(Object? v, [int def = 0]) => v == null ? def : (v as num).toInt();
String jStr(Object? v, [String def = '']) => v == null ? def : v as String;
bool jBool(Object? v, [bool def = false]) => v == null ? def : v as bool;
List<String> jStrList(Object? v) => v == null ? <String>[] : List<String>.from(v as List);
List<int> jIntList(Object? v) => v == null ? <int>[] : (v as List).map((e) => (e as num).toInt()).toList();
Map<String, dynamic> jMap(Object? v) => v == null ? <String, dynamic>{} : Map<String, dynamic>.from(v as Map);

T jEnum<T extends Enum>(List<T> values, Object? v, T def) {
  if (v == null) return def;
  for (final e in values) {
    if (e.name == v) return e;
  }
  return def;
}
