import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'content.dart';
import 'theme.dart';
import 'widgets.dart';

class ExerciseView extends StatefulWidget {
  const ExerciseView({super.key, required this.exercise, required this.onDone});
  final Exercise exercise;
  final void Function(bool correct) onDone;

  @override
  State<ExerciseView> createState() => _ExerciseViewState();
}

class _ExerciseViewState extends State<ExerciseView> {
  late final Exercise exercise = widget.exercise;
  int? _picked;
  final List<int> _order = [];
  bool _checked = false;
  bool _played = false;
  final _verdictKey = GlobalKey();

  late final List<String> _options = switch (exercise) {
    ChoiceExercise(:final options) ||
    ClozeExercise(:final options) ||
    ListenExercise(:final options) => options,
    OrderExercise(:final tiles, :final extra) => [
      ...tiles,
      ...extra,
    ]..shuffle(),
  };

  bool get _ready =>
      exercise is OrderExercise ? _order.isNotEmpty : _picked != null;

  String get _answer => switch (exercise) {
    ChoiceExercise(:final options, :final answer) => options[answer],
    ClozeExercise(:final ko) => ko.plain,
    OrderExercise(:final tiles) => tiles.join(' '),
    ListenExercise(:final ko) => ko,
  };

  bool get _correct => switch (exercise) {
    ChoiceExercise(:final answer) => _picked == answer,
    ClozeExercise(:final answer) => _options[_picked!] == answer,
    ListenExercise(:final ko) => _options[_picked!] == ko,
    OrderExercise(:final also) => [
      _answer,
      ...also,
    ].contains(_order.map((i) => _options[i]).join(' ')),
  };

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (exercise case ListenExercise(:final ko) when !_played) {
      _played = true;
      AppScope.speakerOf(context).say(ko);
    }
  }

  /// With large text the verdict can land below the fold, so bring it into view.
  void _check() {
    setState(() => _checked = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final verdict = _verdictKey.currentContext;
      if (verdict != null) {
        Scrollable.ensureVisible(
          verdict,
          alignment: 1,
          alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
          duration: const Duration(milliseconds: 200),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return StepLayout(
      action: FilledButton(
        onPressed: !_ready
            ? null
            : _checked
            ? () => widget.onDone(_correct)
            : _check,
        child: Text(_checked ? 'Davom etish' : 'Tekshirish'),
      ),
      children: [
        ...switch (exercise) {
          ChoiceExercise(:final prompt) => [
            Text('Toʻgʻri javobni tanlang', style: _hint(t)),
            const SizedBox(height: 12),
            Text(prompt, style: t.headlineMedium),
          ],
          ClozeExercise(:final ko, :final uz) => [
            Text('Boʻsh joyni toʻldiring', style: _hint(t)),
            const SizedBox(height: 12),
            MarkedText(ko, style: t.headlineMedium, hideMarks: !_checked),
            const SizedBox(height: 4),
            Text(uz, style: t.bodyLarge),
          ],
          OrderExercise(:final uz) => [
            Text('Koreyscha gap tuzing', style: _hint(t)),
            const SizedBox(height: 12),
            Text(uz, style: t.headlineMedium),
          ],
          ListenExercise(:final ko) => [
            Text('Tinglang va tanlang', style: _hint(t)),
            const SizedBox(height: 12),
            SpeakButton(ko, large: true),
          ],
        },
        const SizedBox(height: 24),
        if (exercise is OrderExercise) ..._tiles() else ..._choices(),
        if (_checked)
          Column(
            key: _verdictKey,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: _verdict(t),
          ),
      ],
    );
  }

  TextStyle _hint(TextTheme t) => t.bodyMedium!.copyWith(color: Tones.muted);

  List<Widget> _choices() => [
    for (final (i, o) in _options.indexed)
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Semantics(
          selected: _picked == i,
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(
              alignment: Alignment.centerLeft,
              side: BorderSide(
                color: _picked == i ? Tones.primary : Tones.line,
                width: _picked == i ? 2.5 : 1.5,
              ),
            ),
            onPressed: _checked ? null : () => setState(() => _picked = i),
            child: Text(o, style: const TextStyle(color: Tones.ink)),
          ),
        ),
      ),
  ];

  List<Widget> _tiles() => [
    Container(
      constraints: const BoxConstraints(minHeight: 72),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Tones.line, width: 2)),
      ),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final i in _order)
            _tile(i, () => setState(() => _order.remove(i))),
        ],
      ),
    ),
    const SizedBox(height: 16),
    Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (var i = 0; i < _options.length; i++)
          if (!_order.contains(i))
            _tile(i, () => setState(() => _order.add(i))),
      ],
    ),
  ];

  Widget _tile(int i, VoidCallback onTap) => OutlinedButton(
    onPressed: _checked ? null : onTap,
    child: Text(_options[i], style: const TextStyle(color: Tones.ink)),
  );

  List<Widget> _verdict(TextTheme t) {
    final color = _correct ? Tones.right : Tones.wrong;
    return [
      const SizedBox(height: 20),
      Semantics(
        liveRegion: true,
        child: Row(
          children: [
            Icon(_correct ? Icons.check : Icons.close, color: color),
            const SizedBox(width: 8),
            Text(
              _correct ? 'Toʻgʻri!' : 'Notoʻgʻri',
              style: t.titleLarge!.copyWith(color: color),
            ),
          ],
        ),
      ),
      if (!_correct)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text('Toʻgʻri javob: $_answer', style: t.titleMedium),
        ),
      if (exercise.why != null)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(exercise.why!, style: t.bodyLarge),
        ),
    ];
  }
}
