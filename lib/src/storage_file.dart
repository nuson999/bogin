import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'storage.dart';

Future<Storage> openStorage() async =>
    FileStorage(await getApplicationDocumentsDirectory());

class FileStorage implements Storage {
  FileStorage(this.dir);
  final Directory dir;

  File _file(String name) => File('${dir.path}/$name');
  File get _state => _file('progress.json');
  File get _previous => _file('progress.bak.json');
  File get _log => _file('reviews.jsonl');

  @override
  Future<List<String>> readStates() async => [
    for (final f in [_state, _previous])
      if (await f.exists()) await f.readAsString(),
  ];

  /// Writes beside the old file and swaps, so a crash never leaves half a file.
  @override
  Future<void> writeState(String json) async {
    final next = _file('progress.new.json');
    await next.writeAsString(json, flush: true);
    if (await _state.exists()) await _state.rename(_previous.path);
    await next.rename(_state.path);
  }

  @override
  Future<List<String>> readLog() async =>
      await _log.exists() ? await _log.readAsLines() : [];

  @override
  Future<void> appendLog(String line) =>
      _log.writeAsString('$line\n', mode: FileMode.append, flush: true);

  @override
  Future<void> replaceLog(List<String> lines) async {
    final next = _file('reviews.new.jsonl');
    await next.writeAsString(lines.map((l) => '$l\n').join(), flush: true);
    await next.rename(_log.path);
  }

  @override
  Future<void> quarantine() async {
    final stamp = DateTime.now().millisecondsSinceEpoch;
    for (final f in [_state, _previous]) {
      if (await f.exists()) await f.rename('${f.path}.$stamp.unreadable');
    }
  }
}
