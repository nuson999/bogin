import 'package:bogin/src/app.dart';
import 'package:bogin/src/audio.dart';
import 'package:bogin/src/content.dart';
import 'package:bogin/src/progress.dart';
import 'package:bogin/src/reminder.dart';
import 'package:bogin/src/storage.dart';
import 'package:flutter/services.dart';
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
    await tester.pumpAndSettle();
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
      case ListenExercise():
        final i = e.options.indexWhere((o) => (o == e.ko) != wrong);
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

  for (final (id, scale) in [
    ('h-02', 1.0),
    ('h-08', 1.6),
    ('a1-01', 1.6),
    ('a1-12', 1.0),
  ]) {
    testWidgets('lesson $id, then review, at text scale $scale', (
      tester,
    ) async {
      final p = await start(tester, textScale: scale);
      final lesson = course.lessons.singleWhere((l) => l.id == id);
      await tester.scrollUntilVisible(
        find.text(lesson.title),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tap(tester, find.text(lesson.title));
      final screens =
          lesson.letters.length +
          1 +
          lesson.grammar.length +
          (lesson.dialogue.isEmpty ? 0 : 1);
      for (var i = 0; i < screens; i++) {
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

      await tester.scrollUntilVisible(
        find.text('Takrorlash'),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await tap(tester, find.text('Takrorlash'));
      var n = 0;
      while (find.text('Tayyor').evaluate().isEmpty) {
        await tap(tester, find.text('Javobni koʻrsatish'));
        await tap(tester, find.text('Esladim'));
        expect(++n, lessThan(200));
      }
      expect(p.studiedCards, lesson.cards.length.clamp(0, 10));
      await tap(tester, find.text('Tayyor'));
      await tester.scrollUntilVisible(
        find.text('Bugungi takrorlash tugadi'),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Bugungi takrorlash tugadi'), findsOneWidget);
    });
  }

  testWidgets('settings open and change', (tester) async {
    final p = await start(tester);
    await tap(tester, find.byTooltip('Sozlamalar'));
    await tap(tester, find.text('Toʻrtta javob tugmasi'));
    expect(p.fourButtons, isTrue);
  });

  group('daily reminder', () {
    late bool allowed;
    late bool grants;
    late List<MethodCall> calls;

    void phone(WidgetTester tester) {
      calls = [];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('bogin/reminder'),
        (call) async {
          calls.add(call);
          if (call.method == 'ask') allowed = grants;
          return switch (call.method) {
            'allowed' || 'ask' => allowed,
            _ => null,
          };
        },
      );
    }

    MethodCall lastSet() => calls.lastWhere((c) => c.method == 'set');

    testWidgets('turns on, changes hour and turns off', (tester) async {
      allowed = false;
      grants = true;
      phone(tester);
      final p = await start(tester, textScale: 1.6);
      Reminder.follow(p);
      await tester.pumpAndSettle();
      expect(lastSet().arguments, {'hour': null, 'from': null});

      await tap(tester, find.byTooltip('Sozlamalar'));
      final toggle = find.widgetWithText(SwitchListTile, 'Kunlik eslatma');
      await tester.scrollUntilVisible(toggle, 200);
      await tap(tester, toggle);
      expect(p.reminderHour, 20);
      expect((lastSet().arguments as Map)['hour'], 20);

      await tap(tester, find.text('20:00'));
      await tap(tester, find.text('21:00').last);
      expect((lastSet().arguments as Map)['hour'], 21);

      await p.completeLesson(course.lessons.first);
      await tester.pumpAndSettle();
      expect((lastSet().arguments as Map)['from'], isNotNull);

      await tap(tester, toggle);
      expect(p.reminderHour, isNull);
      expect((lastSet().arguments as Map)['hour'], isNull);
    });

    testWidgets('stays off when the phone refuses', (tester) async {
      allowed = grants = false;
      phone(tester);
      final p = await start(tester);
      await tap(tester, find.byTooltip('Sozlamalar'));
      await tap(tester, find.widgetWithText(SwitchListTile, 'Kunlik eslatma'));
      expect(p.reminderHour, isNull);
      expect(find.byType(SnackBar), findsOneWidget);
      await tap(tester, find.byType(SnackBarAction));
      expect(calls.last.method, 'openSettings');
    });

    testWidgets('says so when permission was taken away later', (tester) async {
      allowed = grants = false;
      phone(tester);
      final p = await start(tester);
      await p.updateSettings(() => p.reminderHour = 20);
      await tap(tester, find.byTooltip('Sozlamalar'));
      expect(find.byIcon(Icons.notifications_off_outlined), findsOneWidget);
      allowed = true;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.text('20:00'), findsOneWidget);
    });
  });
}
