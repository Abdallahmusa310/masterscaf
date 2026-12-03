import 'dart:convert';
import 'dart:io';

Map<String, String> flat(Map m, [String prefix = '']) {
  final out = <String, String>{};
  for (final e in m.entries) {
    if (e.value is Map) {
      out.addAll(flat(e.value as Map, '$prefix${e.key}.'));
    } else {
      out['$prefix${e.key}'] = '${e.value}';
    }
  }
  return out;
}

Map<String, String> load(String path) {
  final file = File(path);
  if (!file.existsSync()) {
    stderr.writeln('File not found: $path');
    exit(1);
  }
  return flat(jsonDecode(file.readAsStringSync()) as Map);
}

void main(List<String> args) {
  final enPath = args.isNotEmpty ? args[0] : 'assets/translation/en.json';
  final arPath = args.length > 1 ? args[1] : 'assets/translation/ar.json';

  final en = load(enPath);
  final ar = load(arPath);

  stdout.writeln(
    'Missing in ar: ${en.keys.toSet().difference(ar.keys.toSet())}',
  );
  stdout.writeln(
    'Only in ar:    ${ar.keys.toSet().difference(en.keys.toSet())}',
  );

  final same = [
    for (final k in en.keys)
      if (ar.containsKey(k) && ar[k] == en[k]) k,
  ];
  stdout.writeln('Same text in both (maybe untranslated):');
  for (final k in same) {
    stdout.writeln('  $k -> ${en[k]}');
  }
}
