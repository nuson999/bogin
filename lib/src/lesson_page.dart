import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'content.dart';
import 'exercise_view.dart';
import 'theme.dart';
import 'widgets.dart';

/// One lesson: words, each grammar point, dialogue, exercises, summary.
class LessonPage extends StatefulWidget {
  const LessonPage({super.key, required this.lesson});
  final Lesson lesson;

  @override
  State<LessonPage> createState() => _LessonPageState();
}

class _LessonPageState extends State<LessonPage> {
  late final Lesson lesson = widget.lesson;

  /// Exercises still to answer. A missed one goes to the back of the line.
  late final List<Exercise> _queue = List.of(lesson.exercises);
  int _step = 0;
  int _attempt = 0;
  int _solved = 0;

  int get _exerciseStep => lesson.grammar.length + 2;
  int get _total => _exerciseStep + lesson.exercises.length;
  int get _position => _step < _exerciseStep ? _step : _exerciseStep + _solved;

  void _next() => setState(() => _step++);

  void _answered(bool correct) {
    setState(() {
      final e = _queue.removeAt(0);
      if (correct) {
        _solved++;
      } else {
        _queue.add(e);
      }
      _attempt++;
      if (_queue.isEmpty) _step++;
    });
    if (_queue.isEmpty) AppScope.progressOf(context).completeLesson(lesson);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: IconButton(
        tooltip: 'Yopish',
        onPressed: () => Navigator.pop(context),
        icon: const Icon(Icons.close),
      ),
      title: Semantics(
        label: 'Qadam: $_position / $_total',
        child: ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: _position / _total,
            minHeight: 8,
            backgroundColor: Tones.line,
          ),
        ),
      ),
      actions: const [SizedBox(width: 20)],
    ),
    body: KeyedSubtree(
      key: ValueKey('$_step/$_attempt'),
      child: _body(context),
    ),
  );

  Widget _body(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final go = FilledButton(onPressed: _next, child: const Text('Davom etish'));
    if (_step == 0) {
      return StepLayout(
        action: go,
        children: [
          Text(lesson.title, style: t.headlineMedium),
          const SizedBox(height: 4),
          Text(lesson.goal, style: t.bodyLarge!.copyWith(color: Tones.muted)),
          const SizedBox(height: 20),
          for (final w in lesson.words) _WordTile(w),
        ],
      );
    }
    if (_step <= lesson.grammar.length) {
      final g = lesson.grammar[_step - 1];
      return StepLayout(
        action: go,
        children: [
          Text(g.title, style: t.headlineMedium),
          const SizedBox(height: 12),
          Text(g.body, style: t.bodyLarge),
          const SizedBox(height: 20),
          for (final e in g.examples) PairBlock(e),
          const SizedBox(height: 8),
          Text('Eʼtibor bering', style: t.titleMedium),
          const SizedBox(height: 4),
          Text(g.trap, style: t.bodyLarge),
        ],
      );
    }
    if (_step == lesson.grammar.length + 1) {
      return StepLayout(
        action: go,
        children: [
          Text('Suhbat', style: t.headlineMedium),
          const SizedBox(height: 4),
          Text(lesson.scene, style: t.bodyLarge!.copyWith(color: Tones.muted)),
          const SizedBox(height: 20),
          for (final l in lesson.dialogue) PairBlock(l, who: l.who),
          if (lesson.dialogueNote != null)
            Text(lesson.dialogueNote!, style: t.bodyLarge),
        ],
      );
    }
    if (_queue.isNotEmpty) {
      return ExerciseView(exercise: _queue.first, onDone: _answered);
    }
    return StepLayout(
      action: FilledButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Tayyor'),
      ),
      children: [
        const SizedBox(height: 40),
        Text('Dars tugadi', style: t.headlineMedium),
        const SizedBox(height: 8),
        Text(
          '${lesson.cards.length} ta karta takrorlash roʻyxatiga qoʻshildi. '
          'Har kuni bir nechtasi chiqadi.',
          style: t.bodyLarge,
        ),
      ],
    );
  }
}

class _WordTile extends StatelessWidget {
  const _WordTile(this.word);
  final Word word;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final progress = AppScope.progressOf(context);
    final ru = progress.showRussian ? progress.course.russian[word.ko] : null;
    return Panel(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(word.ko, style: t.titleLarge),
                Text(word.uz, style: t.bodyLarge),
                if (ru != null)
                  Text(ru, style: t.bodyMedium!.copyWith(color: Tones.muted)),
                if (word.note != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(word.note!, style: t.bodyMedium),
                  ),
              ],
            ),
          ),
          SpeakButton(word.ko),
        ],
      ),
    );
  }
}
