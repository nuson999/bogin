import 'dart:convert';
import 'dart:io';

/// Adds the current card ids to test/released_card_ids.txt. Run before tagging.
void main() {
  final out = File('test/released_card_ids.txt');
  final lines = out.readAsLinesSync();
  final index =
      jsonDecode(File('assets/content/index.json').readAsStringSync()) as Map;
  for (final path in index['lessons'] as List) {
    final l =
        jsonDecode(File('assets/content/$path').readAsStringSync()) as Map;
    final cards = l['cards'] as Map;
    for (final (kind, items) in [
      ('w', l['words'] as List),
      ('c', cards['cloze'] as List),
      ('s', cards['sentences'] as List),
    ]) {
      for (final item in items) {
        final id = '${l['id']}/$kind/${(item as Map)['id']}';
        if (!lines.contains(id)) lines.add(id);
      }
    }
  }
  out.writeAsStringSync('${lines.join('\n')}\n');
}
