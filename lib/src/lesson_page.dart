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

  /// The screens before the exercises, in order.
  late final List<List<Widget> Function(TextTheme)> _screens = [
    for (final (i, g) in lesson.letters.indexed)
      (t) => [if (i == 0) ..._heading(t), ..._letterGroup(g, t)],
    (t) => [
      if (lesson.letters.isEmpty)
        ..._heading(t)
      else
        Text('Yangi soʻzlar', style: t.headlineMedium),
      const SizedBox(height: 20),
      for (final w in lesson.words) _WordTile(w),
    ],
    for (final g in lesson.grammar) (t) => _grammar(g, t),
    if (lesson.dialogue.isNotEmpty) _dialogue,
  ];

  int get _exerciseStep => _screens.length;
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
    if (_step < _screens.length) {
      return StepLayout(action: go, children: _screens[_step](t));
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

  List<Widget> _heading(TextTheme t) => [
    Text(lesson.title, style: t.headlineMedium),
    const SizedBox(height: 4),
    Text(lesson.goal, style: t.bodyLarge!.copyWith(color: Tones.muted)),
  ];

  List<Widget> _letterGroup(LetterGroup g, TextTheme t) => [
    if (g == lesson.letters.first) const SizedBox(height: 24),
    Text(
      g.title,
      style: g == lesson.letters.first ? t.titleLarge : t.headlineMedium,
    ),
    const SizedBox(height: 8),
    Text(g.body, style: t.bodyLarge),
    const SizedBox(height: 20),
    for (final l in g.letters) _LetterTile(l),
    if (g.practice.isNotEmpty) ...[
      const SizedBox(height: 8),
      Text('Oʻqib koʻring, keyin bosib tekshiring', style: t.titleMedium),
      const SizedBox(height: 12),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final e in g.practice.entries) _Syllable(e.key, e.value),
        ],
      ),
      const SizedBox(height: 16),
    ],
    if (g.trap != null) ..._trap(g.trap!, t),
  ];

  List<Widget> _grammar(GrammarPoint g, TextTheme t) => [
    Text(g.title, style: t.headlineMedium),
    const SizedBox(height: 12),
    Text(g.body, style: t.bodyLarge),
    const SizedBox(height: 20),
    for (final e in g.examples) PairBlock(e),
    const SizedBox(height: 8),
    ..._trap(g.trap, t),
  ];

  List<Widget> _trap(String text, TextTheme t) => [
    Text('Eʼtibor bering', style: t.titleMedium),
    const SizedBox(height: 4),
    Text(text, style: t.bodyLarge),
  ];

  List<Widget> _dialogue(TextTheme t) => [
    Text('Suhbat', style: t.headlineMedium),
    const SizedBox(height: 4),
    Text(lesson.scene, style: t.bodyLarge!.copyWith(color: Tones.muted)),
    const SizedBox(height: 20),
    for (final l in lesson.dialogue) PairBlock(l, who: l.who),
    if (lesson.dialogueNote != null)
      Text(lesson.dialogueNote!, style: t.bodyLarge),
  ];
}

class _LetterTile extends StatelessWidget {
  const _LetterTile(this.letter);
  final Letter letter;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Panel(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(
                    text: letter.ko,
                    style: t.headlineMedium!.copyWith(color: Tones.primary),
                    children: [
                      TextSpan(
                        text: '   ${letter.say}  ${letter.read}',
                        style: t.titleLarge!.copyWith(color: Tones.ink),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                Text(letter.uz, style: t.bodyLarge),
              ],
            ),
          ),
          SpeakButton(letter.say),
        ],
      ),
    );
  }
}

/// A syllable to read; its sound and romanisation appear on tap.
class _Syllable extends StatefulWidget {
  const _Syllable(this.ko, this.read);
  final String ko;
  final String read;

  @override
  State<_Syllable> createState() => _SyllableState();
}

class _SyllableState extends State<_Syllable> {
  bool _open = false;

  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: () {
      setState(() => _open = true);
      AppScope.speakerOf(context).say(widget.ko);
    },
    child: Text(_open ? '${widget.ko}  ${widget.read}' : widget.ko),
  );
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
                if (word.read != null)
                  Text(
                    word.read!,
                    style: t.bodyMedium!.copyWith(color: Tones.muted),
                  ),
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
