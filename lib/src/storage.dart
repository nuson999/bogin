export 'storage_memory.dart'
    if (dart.library.io) 'storage_file.dart'
    show openStorage;

/// Where progress lives. Everything stays on the device.
abstract class Storage {
  /// Saved states to try, newest first.
  Future<List<String>> readStates();
  Future<void> writeState(String json);

  Future<List<String>> readLog();
  Future<void> appendLog(String line);
  Future<void> replaceLog(List<String> lines);

  /// Puts an unreadable state aside instead of overwriting it.
  Future<void> quarantine();
}

class MemoryStorage implements Storage {
  final List<String> _states = [];
  List<String> _log = [];

  @override
  Future<List<String>> readStates() async => _states.reversed.toList();
  @override
  Future<void> writeState(String json) async => _states
    ..clear()
    ..add(json);
  @override
  Future<List<String>> readLog() async => List.of(_log);
  @override
  Future<void> appendLog(String line) async => _log.add(line);
  @override
  Future<void> replaceLog(List<String> lines) async => _log = List.of(lines);
  @override
  Future<void> quarantine() async => _states.clear();
}
