import 'dart:convert';
import 'dart:io';

import 'package:bogin/src/content.dart';
import 'package:bogin/src/progress.dart';
import 'package:bogin/src/storage.dart';
import 'package:bogin/src/storage_file.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

void main() {
  late Course course;
  late DateTime now;
  late Lesson first;
  setUpAll(() async {
    course = await loadCourse();
    first = course.lessons.singleWhere((l) => l.id == 'a1-01');
  });
  setUp(() => now = DateTime(2027, 1, 4, 9));

  Future<Progress> open(Storage s) => Progress.open(course, s, now: () => now);

  /// Answers until the session ends; returns how many answers it took.
  Future<int> finishDay(Progress p) async {
    var n = 0;
    while (p.next != null) {
      await p.answer(p.next!, Rating.good);
      now = now.add(const Duration(seconds: 10));
      expect(++n, lessThan(500), reason: 'session never ends');
    }
    return n;
  }

  test('cards appear only after their lesson, up to the daily limit', () async {
    final p = await open(MemoryStorage());
    expect(p.waiting, 0);
    expect(p.next, isNull);
    await p.completeLesson(first);
    expect(p.waiting, 10);
    await finishDay(p);
    expect(p.studiedCards, 10);
    expect(p.waiting, 0);

    now = now.add(const Duration(days: 1));
    expect(p.waiting, greaterThan(0));
    await finishDay(p);
    expect(p.studiedCards, first.cards.length);
  });

  test('remembering pushes a card out, forgetting brings it back', () async {
    final p = await open(MemoryStorage());
    await p.updateSettings(() => p.newPerDay = 1);
    await p.completeLesson(first);
    final id = p.next!.id;
    final gaps = <int>[];
    for (var i = 0; i < 4; i++) {
      await p.updateSettings(() => p.newPerDay = i == 0 ? 1 : 0);
      await finishDay(p);
      gaps.add(p.dueOf(id)!.difference(now.toUtc()).inDays);
      now = p.dueOf(id)!.toLocal().add(const Duration(minutes: 1));
    }
    for (var i = 1; i < gaps.length; i++) {
      expect(gaps[i], greaterThan(gaps[i - 1]), reason: '$gaps');
    }
    await p.answer(p.next!, Rating.again);
    expect(p.dueOf(id)!.difference(now.toUtc()).inMinutes, lessThan(20));
  });

  test('progress survives a restart, and a torn file falls back', () async {
    final dir = await Directory.systemTemp.createTemp('bogin');
    addTearDown(() => dir.delete(recursive: true));
    var p = await open(FileStorage(dir));
    await p.completeLesson(first);
    final card = p.next!;
    await p.answer(card, Rating.good);
    final due = p.dueOf(card.id);

    p = await open(FileStorage(dir));
    expect(p.isDone(first), isTrue);
    expect(p.dueOf(card.id), due);

    File('${dir.path}/progress.json').writeAsStringSync('{"version": 1, "les');
    p = await open(FileStorage(dir));
    expect(p.isDone(first), isTrue);
  });

  test('unreadable progress is set aside, not overwritten', () async {
    final dir = await Directory.systemTemp.createTemp('bogin');
    addTearDown(() => dir.delete(recursive: true));
    File('${dir.path}/progress.json').writeAsStringSync('broken');
    final p = await open(FileStorage(dir));
    await p.completeLesson(first);
    final kept = dir.listSync().where((f) => f.path.endsWith('.unreadable'));
    expect(File(kept.single.path).readAsStringSync(), 'broken');
  });

  test('a backup restores everything on another phone', () async {
    final a = await open(MemoryStorage());
    await a.updateSettings(() => a.fourButtons = true);
    await a.completeLesson(first);
    await finishDay(a);
    final file = await a.exportBackup();

    final b = await open(MemoryStorage());
    await b.importBackup(file);
    expect(b.fourButtons, isTrue);
    expect(b.studiedCards, a.studiedCards);
    expect(await b.exportBackup(), file);
  });

  test('a wrong backup file changes nothing', () async {
    final p = await open(MemoryStorage());
    await p.completeLesson(first);
    final before = await p.exportBackup();
    for (final bad in [
      'hello',
      '[]',
      '{"format":"other"}',
      '{"format":"bogin-backup","log":[],"state":{"version":1,"lessons":{}}}',
    ]) {
      await expectLater(
        p.importBackup(utf8.encode(bad)),
        throwsA(isA<BackupFormatException>()),
      );
    }
    expect(await p.exportBackup(), before);
  });

  group('reminder', () {
    test('is off by default, survives a restart, ignores backups', () async {
      final storage = MemoryStorage();
      final p = await open(storage);
      expect(p.reminderHour, isNull);
      final off = await p.exportBackup();
      await p.updateSettings(() => p.reminderHour = 20);
      expect((await open(storage)).reminderHour, 20);
      final on = await p.exportBackup();

      await p.importBackup(off);
      expect(p.reminderHour, 20);
      final other = await open(MemoryStorage());
      await other.importBackup(on);
      expect(other.reminderHour, isNull);
    });

    test('progress saved before reminders existed still opens', () async {
      final storage = MemoryStorage();
      await (await open(storage)).completeLesson(first);
      final old = jsonDecode((await storage.readStates()).first) as Map;
      (old['settings'] as Map).remove('reminderHour');
      final before = MemoryStorage();
      await before.writeState(jsonEncode(old));
      final p = await open(before);
      expect(p.isDone(first), isTrue);
      expect(p.reminderHour, isNull);
    });

    test('waits for the moment there is something to review', () async {
      final p = await open(MemoryStorage());
      expect(p.waitingFrom, isNull, reason: 'nothing learned yet');
      await p.completeLesson(first);
      expect(p.waitingFrom, now, reason: 'new cards wait now');

      // New cards are left over, so work returns at midnight at the latest.
      await finishDay(p);
      expect(p.waitingFrom!.isAfter(now), isTrue);
      expect(p.waitingFrom!.isAfter(DateTime(2027, 1, 5)), isFalse);
      now = DateTime(2027, 1, 5, 9);
      await finishDay(p);

      // Everything is learned: silent until the next card falls due.
      expect(p.studiedCards, first.cards.length);
      expect(p.waitingFrom, p.nextDue);
      now = p.waitingFrom!;
      expect(p.waiting, greaterThan(0));

      await p.updateSettings(() => p.newPerDay = 0);
      final idle = await open(MemoryStorage());
      await idle.updateSettings(() => idle.newPerDay = 0);
      await idle.completeLesson(first);
      expect(idle.waitingFrom, isNull, reason: 'new cards are turned off');
    });
  });
}
