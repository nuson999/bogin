import 'dart:convert';
import 'dart:io';

import 'package:bogin/src/content.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

/// Guards for the course files. A failure here is a mistake a learner would see.
void main() {
  late Course course;
  setUpAll(() async => course = await loadCourse());

  test('every lesson file is listed, once', () {
    final onDisk = Directory('assets/content')
        .listSync(recursive: true)
        .map((f) => f.path.replaceAll(r'\', '/'))
        .where((p) => p.contains('/lesson_'))
        .map((p) => p.replaceFirst('assets/content/', ''))
        .toSet();
    final index =
        jsonDecode(File('assets/content/index.json').readAsStringSync()) as Map;
    final listed = (index['lessons'] as List).cast<String>();
    expect(listed.toSet(), onDisk);
    expect(listed.length, listed.toSet().length);
  });

  test('a word is taught once', () {
    final words = [for (final l in course.lessons) ...l.words.map((w) => w.ko)];
    expect(words.toSet().length, words.length, reason: '$words');
  });

  test('ids are unique', () {
    final cards = [for (final l in course.lessons) ...l.cards.map((c) => c.id)];
    expect(cards.toSet().length, cards.length);
    expect(
      course.lessons.map((l) => l.id).toSet().length,
      course.lessons.length,
    );
  });

  test('Uzbek text uses the official ʻ and ʼ letters', () {
    final bad = <String>[];
    final files = [
      ...Directory('assets/content').listSync(recursive: true),
      ...Directory('lib').listSync(recursive: true),
    ].whereType<File>().where((f) => !f.path.contains('glosses_ru'));
    // An ordinary or curly apostrophe right after o or g, or inside a word.
    final wrong = RegExp("[oOgG]['’‘`]|[A-Za-z][’‘`][A-Za-z]");
    for (final f in files) {
      for (final (i, line) in f.readAsLinesSync().indexed) {
        // Dart string quotes look like o' at the end of a literal.
        final text = f.path.endsWith('.dart')
            ? line.replaceAll(RegExp(r"'(?=[\s,;:)\]}.]|$)"), '')
            : line;
        if (wrong.hasMatch(text)) bad.add('${f.path}:${i + 1}: $line');
      }
    }
    expect(bad, isEmpty);
  });

  test('a coloured Korean ending has a partner when both sides are marked', () {
    for (final l in course.lessons) {
      final pairs = [for (final g in l.grammar) ...g.examples, ...l.dialogue];
      for (final p in pairs) {
        final ko = p.ko.marks.map((m) => m.role).toSet();
        for (final m in p.uz.marks) {
          expect(ko, contains(m.role), reason: '${l.id}: ${p.uz.source}');
        }
      }
    }
  });

  test('이에요/예요 and 은/는 match the letter before them', () {
    bool closed(String s) => (s.codeUnitAt(s.length - 1) - 0xAC00) % 28 != 0;
    for (final l in course.lessons) {
      final all = [
        for (final g in l.grammar) ...g.examples.map((e) => e.ko),
        ...l.dialogue.map((d) => d.ko),
        ...l.cards.map((c) => c.ko),
        ...l.exercises.whereType<ClozeExercise>().map((e) => e.ko),
      ];
      for (final m in all) {
        for (var i = 1; i < m.segments.length; i++) {
          final before = m.segments[i - 1].text;
          final expected = switch (m.segments[i].text) {
            '이에요' || '이었어요' || '은' || '이' || '을' => true,
            '예요' || '였어요' || '는' || '가' || '를' => false,
            _ => null,
          };
          if (expected != null) {
            expect(closed(before), expected, reason: '${l.id}: ${m.source}');
          }
        }
      }
    }
  });

  test('exercises can be solved', () {
    for (final e in course.lessons.expand((l) => l.exercises)) {
      switch (e) {
        case ChoiceExercise():
          expect(e.answer, inInclusiveRange(0, e.options.length - 1));
          expect(e.options.toSet().length, e.options.length);
        case ClozeExercise():
          expect(e.options, contains(e.answer), reason: e.ko.source);
        case ListenExercise():
          expect(e.options, contains(e.ko));
          expect(e.options.toSet().length, e.options.length);
        case OrderExercise():
          expect(e.tiles.toSet().intersection(e.extra.toSet()), isEmpty);
          for (final o in e.also) {
            expect(o.split(' ')..sort(), e.tiles.join(' ').split(' ')..sort());
          }
      }
    }
  });

  test('cloze cards hide exactly one ending', () {
    for (final c in course.cards.values.where(
      (c) => c.kind == CardKind.cloze,
    )) {
      expect(c.ko.marks.length, 1, reason: c.id);
    }
  });

  test('everything spoken has a recording that ships with the app', () {
    final missing = {for (final l in course.lessons) ...l.spoken}.where((ko) {
      final f = course.audio[ko];
      return f == null || !File('assets/audio/$f').existsSync();
    });
    expect(missing, isEmpty);
  }, tags: 'audio');

  test('a card id that was released never disappears', () {
    final released = File('test/released_card_ids.txt')
        .readAsLinesSync()
        .where((l) => l.isNotEmpty && !l.startsWith('#'));
    expect(course.cards.keys, containsAll(released));
  });
}
