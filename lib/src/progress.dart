import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:fsrs/fsrs.dart' as fsrs;

import 'content.dart';
import 'storage.dart';

export 'package:fsrs/fsrs.dart' show Rating;

/// Thrown when a chosen backup file is not one of ours.
class BackupFormatException implements Exception {}

/// Finished lessons, card memory and settings.
class Progress extends ChangeNotifier {
  Progress._(this.course, this._storage, this._now);

  final Course course;
  final Storage _storage;
  final DateTime Function() _now;

  static const _version = 1;

  /// Cards in short learning steps may be shown this early to finish a session.
  static const _learnAhead = Duration(minutes: 20);

  final _scheduler = fsrs.Scheduler(desiredRetention: 0.9);

  final Map<String, DateTime> _lessons = {};

  /// Unlocked cards in the order they were unlocked; null means never studied.
  final Map<String, fsrs.Card?> _cards = {};
  String _day = '';
  int _newToday = 0;

  bool fourButtons = false;
  bool showRussian = true;
  int newPerDay = 10;

  /// Hour of the daily reminder; null means off.
  int? reminderHour;

  Future<void> _writes = Future.value();

  static Future<Progress> open(
    Course course,
    Storage storage, {
    DateTime Function() now = DateTime.now,
  }) async {
    final p = Progress._(course, storage, now);
    final states = await storage.readStates();
    var ok = states.isEmpty;
    for (final s in states) {
      try {
        p._restore(jsonDecode(s) as Map<String, dynamic>);
        ok = true;
        break;
      } catch (_) {
        // Try the previous copy.
      }
    }
    if (!ok) await storage.quarantine();
    p._unlockNewContent();
    return p;
  }

  bool isDone(Lesson l) => _lessons.containsKey(l.id);

  int get studiedCards => _cards.values.nonNulls.length;

  Future<void> completeLesson(Lesson l) {
    _lessons.putIfAbsent(l.id, _now);
    _unlockNewContent();
    return _save();
  }

  /// Also picks up cards that an app update added to a finished lesson.
  void _unlockNewContent() {
    for (final l in course.lessons.where(isDone)) {
      for (final c in l.cards) {
        _cards.putIfAbsent(c.id, () => null);
      }
    }
  }

  static String _dayKey(DateTime t) {
    final d = t.toLocal();
    return '${d.year}-${d.month}-${d.day}';
  }

  int get _newLeft => newPerDay - (_day == _dayKey(_now()) ? _newToday : 0);

  /// Cards still in the course. Saved memory of removed cards is kept, unused.
  Iterable<MapEntry<String, fsrs.Card?>> get _known =>
      _cards.entries.where((e) => course.cards.containsKey(e.key));

  List<String> _due(DateTime until) {
    final due =
        _known
            .where((e) => e.value != null && !e.value!.due.isAfter(until))
            .toList()
          ..sort((a, b) => a.value!.due.compareTo(b.value!.due));
    return [for (final e in due) e.key];
  }

  /// Cards waiting now: due ones plus today's remaining new ones.
  int get waiting {
    final fresh = _known.where((e) => e.value == null).length;
    return _due(_now().toUtc()).length +
        fresh.clamp(0, _newLeft.clamp(0, 9999));
  }

  /// The next card to show, or null when today's work is finished.
  StudyCard? get next {
    final now = _now().toUtc();
    final due = _due(now);
    if (due.isNotEmpty) return course.cards[due.first];
    if (_newLeft > 0) {
      for (final e in _known) {
        if (e.value == null) return course.cards[e.key];
      }
    }
    for (final id in _due(now.add(_learnAhead))) {
      if (_cards[id]!.state != fsrs.State.review) return course.cards[id];
    }
    return null;
  }

  /// When the next card falls due, for the "all done" screen.
  DateTime? get nextDue {
    final all = _known.map((e) => e.value?.due).nonNulls.toList()..sort();
    return all.firstOrNull?.toLocal();
  }

  /// From when cards are waiting, or null if none ever will be. The reminder
  /// stays silent before that.
  DateTime? get waitingFrom {
    if (waiting > 0) return _now();
    final fresh = newPerDay > 0 && _known.any((e) => e.value == null);
    final now = _now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    final due = nextDue;
    if (!fresh) return due;
    return due != null && due.isBefore(tomorrow) ? due : tomorrow;
  }

  DateTime? dueOf(String id) => _cards[id]?.due;

  Future<void> answer(StudyCard card, fsrs.Rating rating) {
    final now = _now();
    final old = _cards[card.id];
    if (old == null) {
      final today = _dayKey(now);
      if (_day != today) _newToday = 0;
      _day = today;
      _newToday++;
    }
    final result = _scheduler.reviewCard(
      old ?? fsrs.Card(cardId: 0, due: now.toUtc()),
      rating,
      reviewDateTime: now.toUtc(),
    );
    _cards[card.id] = result.card;
    final log = jsonEncode({
      'card': card.id,
      'rating': rating.value,
      'at': now.toUtc().toIso8601String(),
    });
    _enqueue(() => _storage.appendLog(log));
    return _save();
  }

  Future<void> updateSettings(void Function() change) {
    change();
    return _save();
  }

  // Saving and backup

  Map<String, dynamic> _toJson() => {
    'version': _version,
    'lessons': {
      for (final e in _lessons.entries)
        e.key: e.value.toUtc().toIso8601String(),
    },
    'cards': {for (final e in _cards.entries) e.key: e.value?.toMap()},
    'day': _day,
    'newToday': _newToday,
    'settings': {
      'fourButtons': fourButtons,
      'showRussian': showRussian,
      'newPerDay': newPerDay,
      'reminderHour': reminderHour,
    },
  };

  /// Parses everything before touching any field, so bad input changes nothing.
  void _restore(Map<String, dynamic> j) {
    if (j['version'] != _version) throw const FormatException('version');
    final lessons = {
      for (final e in (j['lessons'] as Map<String, dynamic>).entries)
        e.key: DateTime.parse(e.value as String),
    };
    final cards = {
      for (final e in (j['cards'] as Map<String, dynamic>).entries)
        e.key: e.value == null
            ? null
            : fsrs.Card.fromMap(e.value as Map<String, dynamic>),
    };
    final day = j['day'] as String;
    final newToday = j['newToday'] as int;
    final s = j['settings'] as Map<String, dynamic>;
    final four = s['fourButtons'] as bool;
    final russian = s['showRussian'] as bool;
    final perDay = (s['newPerDay'] as int).clamp(0, 100);
    final reminder = (s['reminderHour'] as int?)?.clamp(0, 23);

    _lessons
      ..clear()
      ..addAll(lessons);
    _cards
      ..clear()
      ..addAll(cards);
    _day = day;
    _newToday = newToday;
    fourButtons = four;
    showRussian = russian;
    newPerDay = perDay;
    reminderHour = reminder;
  }

  Future<void> _enqueue(Future<void> Function() write) =>
      _writes = _writes.catchError((_) {}).then((_) => write());

  Future<void> _save() {
    final json = jsonEncode(_toJson());
    notifyListeners();
    return _enqueue(() => _storage.writeState(json));
  }

  Future<Uint8List> exportBackup() async {
    await _writes;
    final log = [for (final l in await _storage.readLog()) ?_decodeLine(l)];
    return utf8.encode(
      jsonEncode({'format': 'bogin-backup', 'state': _toJson(), 'log': log}),
    );
  }

  /// Replaces current progress. Throws [BackupFormatException] and changes
  /// nothing if the file is not a valid backup.
  Future<void> importBackup(Uint8List bytes) async {
    final List<String> log;
    // This phone decides about its own notifications, not the backup.
    final reminder = reminderHour;
    try {
      final j = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
      if (j['format'] != 'bogin-backup') throw const FormatException('format');
      log = [for (final l in j['log'] as List) jsonEncode(l)];
      _restore(j['state'] as Map<String, dynamic>);
    } catch (_) {
      throw BackupFormatException();
    }
    reminderHour = reminder;
    _unlockNewContent();
    _enqueue(() => _storage.replaceLog(log));
    await _save();
  }

  /// A crash can cut the last log line short; skip it.
  static Object? _decodeLine(String line) {
    try {
      return jsonDecode(line);
    } on FormatException {
      return null;
    }
  }
}
