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
  setUpAll(() async => course = await loadCourse());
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
    await p.completeLesson(course.lessons.first);
    expect(p.waiting, 10);
    await finishDay(p);
    expect(p.studiedCards, 10);
    expect(p.waiting, 0);

    now = now.add(const Duration(days: 1));
    expect(p.waiting, greaterThan(0));
    await finishDay(p);
    expect(p.studiedCards, course.lessons.first.cards.length);
  });

  test('remembering pushes a card out, forgetting brings it back', () async {
    final p = await open(MemoryStorage());
    await p.updateSettings(() => p.newPerDay = 1);
    await p.completeLesson(course.lessons.first);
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
    await p.completeLesson(course.lessons.first);
    final card = p.next!;
    await p.answer(card, Rating.good);
    final due = p.dueOf(card.id);

    p = await open(FileStorage(dir));
    expect(p.isDone(course.lessons.first), isTrue);
    expect(p.dueOf(card.id), due);

    File('${dir.path}/progress.json').writeAsStringSync('{"version": 1, "les');
    p = await open(FileStorage(dir));
    expect(p.isDone(course.lessons.first), isTrue);
  });

  test('unreadable progress is set aside, not overwritten', () async {
    final dir = await Directory.systemTemp.createTemp('bogin');
    addTearDown(() => dir.delete(recursive: true));
    File('${dir.path}/progress.json').writeAsStringSync('broken');
    final p = await open(FileStorage(dir));
    await p.completeLesson(course.lessons.first);
    final kept = dir.listSync().where((f) => f.path.endsWith('.unreadable'));
    expect(File(kept.single.path).readAsStringSync(), 'broken');
  });

  test('a backup restores everything on another phone', () async {
    final a = await open(MemoryStorage());
    await a.updateSettings(() => a.fourButtons = true);
    await a.completeLesson(course.lessons.first);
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
    await p.completeLesson(course.lessons.first);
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
}
