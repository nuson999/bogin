import 'package:bogin/src/app.dart';
import 'package:bogin/src/audio.dart';
import 'package:bogin/src/content.dart';
import 'package:bogin/src/progress.dart';
import 'package:bogin/src/storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  late Course course;
  setUpAll(() async => course = await loadCourse());

  Future<Progress> start(WidgetTester tester, {double textScale = 1}) async {
    tester.view.physicalSize = const Size(360, 720);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    final p = await Progress.open(course, MemoryStorage());
    await tester.pumpWidget(BoginApp(progress: p, speaker: Speaker(const {})));
    return p;
  }

  Future<void> tap(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f);
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  Future<void> solve(
    WidgetTester tester,
    Exercise e, {
    bool wrong = false,
  }) async {
    switch (e) {
      case ChoiceExercise():
        final i = wrong ? (e.answer + 1) % e.options.length : e.answer;
        await tap(tester, find.widgetWithText(OutlinedButton, e.options[i]));
      case ClozeExercise():
        await tap(tester, find.widgetWithText(OutlinedButton, e.answer));
      case OrderExercise():
        for (final t in e.tiles) {
          await tap(tester, find.widgetWithText(OutlinedButton, t));
        }
    }
    await tap(tester, find.text('Tekshirish'));
    expect(find.text(wrong ? 'Notoʻgʻri' : 'Toʻgʻri!'), findsOneWidget);
    await tap(tester, find.text('Davom etish'));
  }

  for (final scale in [1.0, 1.6]) {
    testWidgets('a whole lesson, then review, at text scale $scale', (
      tester,
    ) async {
      final p = await start(tester, textScale: scale);
      final lesson = course.lessons.first;
      await tap(tester, find.text(lesson.title));
      for (var i = 0; i < lesson.grammar.length + 2; i++) {
        await tap(tester, find.text('Davom etish'));
      }
      // Miss the first one: it must come back at the end.
      await solve(tester, lesson.exercises.first, wrong: true);
      for (final e in lesson.exercises.skip(1)) {
        await solve(tester, e);
      }
      expect(p.isDone(lesson), isFalse);
      await solve(tester, lesson.exercises.first);
      expect(p.isDone(lesson), isTrue);
      await tap(tester, find.text('Tayyor'));

      await tap(tester, find.text('Takrorlash'));
      var n = 0;
      while (find.text('Tayyor').evaluate().isEmpty) {
        await tap(tester, find.text('Javobni koʻrsatish'));
        await tap(tester, find.text('Esladim'));
        expect(++n, lessThan(200));
      }
      expect(p.studiedCards, 10);
      await tap(tester, find.text('Tayyor'));
      expect(find.text('Bugungi takrorlash tugadi'), findsOneWidget);
    });
  }

  testWidgets('settings open and change', (tester) async {
    final p = await start(tester);
    await tap(tester, find.byTooltip('Sozlamalar'));
    await tap(tester, find.text('Toʻrtta javob tugmasi'));
    expect(p.fourButtons, isTrue);
  });
}
