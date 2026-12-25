import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'app.dart';
import 'content.dart';
import 'progress.dart';
import 'theme.dart';
import 'widgets.dart';

class ReviewPage extends StatefulWidget {
  const ReviewPage({super.key});

  @override
  State<ReviewPage> createState() => _ReviewPageState();
}

class _ReviewPageState extends State<ReviewPage> {
  /// Held in state so that a rebuild cannot swap the card under the learner.
  StudyCard? _card;
  bool _started = false;
  bool _open = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _card = AppScope.progressOf(context).next;
    }
  }

  void _reveal() {
    setState(() => _open = true);
    AppScope.speakerOf(context).say(_card!.ko.plain);
  }

  void _rate(Rating rating) {
    final progress = AppScope.progressOf(context);
    progress.answer(_card!, rating);
    setState(() {
      _card = progress.next;
      _open = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final progress = AppScope.progressOf(context);
    final t = Theme.of(context).textTheme;
    final card = _card;
    return Scaffold(
      appBar: AppBar(
        title: Text('Takrorlash', style: t.titleMedium),
        actions: [
          if (card != null && reportFormUrl.isNotEmpty)
            IconButton(
              tooltip: 'Xato haqida xabar berish',
              onPressed: () => launchUrl(
                Uri.parse('$reportFormUrl${Uri.encodeQueryComponent(card.id)}'),
                mode: LaunchMode.externalApplication,
              ),
              icon: const Icon(Icons.flag_outlined),
            ),
        ],
      ),
      body: card == null
          ? StepLayout(
              action: FilledButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Tayyor'),
              ),
              children: [
                const SizedBox(height: 40),
                Text('Bugungi takrorlash tugadi', style: t.headlineMedium),
                const SizedBox(height: 8),
                Text(
                  'Keyingi kartalar oʻz vaqtida chiqadi.',
                  style: t.bodyLarge,
                ),
              ],
            )
          : StepLayout(
              key: ValueKey('${card.id}/${progress.dueOf(card.id)}'),
              action: _open
                  ? _ratings(progress)
                  : FilledButton(
                      onPressed: _reveal,
                      child: const Text('Javobni koʻrsatish'),
                    ),
              children: _face(card, progress, t),
            ),
    );
  }

  List<Widget> _face(StudyCard card, Progress progress, TextTheme t) {
    final hint = t.bodyMedium!.copyWith(color: Tones.muted);
    final ko = t.headlineMedium!.copyWith(fontSize: 32);
    final ru = progress.showRussian
        ? progress.course.russian[card.ko.plain]
        : null;
    return [
      const SizedBox(height: 24),
      ...switch (card.kind) {
        CardKind.letter => [
          Text('Buni qanday oʻqiymiz?', style: hint),
          const SizedBox(height: 12),
          Text(card.ko.plain, style: ko.copyWith(fontSize: 56)),
          if (_open) ...[
            const Divider(height: 40, color: Tones.line),
            Text(card.uz, style: t.headlineMedium),
            SpeakButton(card.ko.plain),
            Text(card.note!, style: t.bodyLarge),
          ],
        ],
        CardKind.word => [
          Text('Bu nima degani?', style: hint),
          const SizedBox(height: 12),
          Text(card.ko.plain, style: ko),
          SpeakButton(card.ko.plain),
          if (_open) ...[
            const Divider(height: 40, color: Tones.line),
            Text(card.uz, style: t.headlineMedium),
            if (ru != null) Text(ru, style: hint),
            if (card.note != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(card.note!, style: t.bodyLarge),
              ),
          ],
        ],
        CardKind.cloze => [
          Text('Boʻsh joyga nima mos keladi?', style: hint),
          const SizedBox(height: 12),
          MarkedText(card.ko, style: ko, hideMarks: !_open),
          const SizedBox(height: 8),
          Text(card.uz, style: t.bodyLarge),
          if (_open) SpeakButton(card.ko.plain),
        ],
        CardKind.sentence => [
          Text('Koreyscha ayting', style: hint),
          const SizedBox(height: 12),
          Text(card.uz, style: t.headlineMedium),
          if (_open) ...[
            const Divider(height: 40, color: Tones.line),
            Text(card.ko.plain, style: ko),
            SpeakButton(card.ko.plain),
          ],
        ],
      },
    ];
  }

  Widget _ratings(Progress progress) {
    final buttons = progress.fourButtons
        ? const [
            (Rating.again, 'Unutdim'),
            (Rating.hard, 'Qiyin'),
            (Rating.good, 'Yaxshi'),
            (Rating.easy, 'Oson'),
          ]
        : const [(Rating.again, 'Unutdim'), (Rating.good, 'Esladim')];
    return Row(
      children: [
        for (final (i, (rating, label)) in buttons.indexed) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                foregroundColor: rating == Rating.again
                    ? Tones.wrong
                    : Tones.primary,
              ),
              onPressed: () => _rate(rating),
              child: FittedBox(child: Text(label)),
            ),
          ),
        ],
      ],
    );
  }
}
