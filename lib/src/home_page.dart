import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'content.dart';
import 'lesson_page.dart';
import 'review_page.dart';
import 'settings_page.dart';
import 'theme.dart';
import 'widgets.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

/// Due counts depend on the clock, so refresh when the app comes back.
class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) setState(() {});
  }

  Future<void> _open(Widget page) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => page),
    );
    if (mounted) setState(() {});
  }

  Iterable<Lesson> _level(String level) =>
      AppScope.progressOf(context).course.lessons
          .where((l) => l.level == level);

  List<Widget> _tiles(String level) => [
    for (final l in _level(level))
      _LessonTile(
        lesson: l,
        done: AppScope.progressOf(context).isDone(l),
        onTap: () => _open(LessonPage(lesson: l)),
      ),
  ];

  @override
  Widget build(BuildContext context) {
    final progress = AppScope.progressOf(context);
    final t = Theme.of(context).textTheme;
    final waiting = progress.waiting;
    return Scaffold(
      appBar: AppBar(
        title: Text('Boʻgʻin', style: t.titleLarge),
        actions: [
          IconButton(
            tooltip: 'Sozlamalar',
            onPressed: () => _open(const SettingsPage()),
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            children: [
              if (progress.course.lessons.any(progress.isDone))
                Panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        waiting > 0
                            ? 'Bugun sizni $waiting ta karta kutmoqda'
                            : 'Bugungi takrorlash tugadi',
                        style: t.titleLarge,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        waiting > 0
                            ? 'Unutishdan oldin takrorlasangiz, uzoq vaqt esda qoladi.'
                            : 'Keyingi kartalar oʻz vaqtida chiqadi.',
                        style: t.bodyMedium!.copyWith(color: Tones.muted),
                      ),
                      if (waiting > 0) ...[
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: () => _open(const ReviewPage()),
                            child: const Text('Takrorlash'),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              const SizedBox(height: 12),
              ExpansionTile(
                title: Text('Hangul: harflar', style: t.titleLarge),
                subtitle: Text(
                  'Oʻqishni bilsangiz, 1A darajadan boshlang.',
                  style: t.bodyMedium!.copyWith(color: Tones.muted),
                ),
                tilePadding: EdgeInsets.zero,
                shape: const Border(),
                initiallyExpanded: !_level('1A').any(progress.isDone),
                children: _tiles('Hangul'),
              ),
              const SizedBox(height: 12),
              Text('1A daraja', style: t.titleLarge),
              const SizedBox(height: 12),
              ..._tiles('1A'),
              Text(
                'Keyingi darajalar tayyorlanmoqda.',
                style: t.bodyMedium!.copyWith(color: Tones.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LessonTile extends StatelessWidget {
  const _LessonTile({
    required this.lesson,
    required this.done,
    required this.onTap,
  });
  final Lesson lesson;
  final bool done;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Tones.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: Tones.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          onTap: onTap,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 8,
          ),
          leading: SizedBox(
            width: 36,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '${lesson.number}',
                style: t.headlineMedium!.copyWith(color: Tones.primary),
              ),
            ),
          ),
          title: Text(lesson.title, style: t.titleMedium),
          subtitle: Text(
            lesson.titleKo,
            style: t.bodyMedium!.copyWith(color: Tones.muted),
          ),
          trailing: done
              ? const Icon(
                  Icons.check,
                  color: Tones.right,
                  semanticLabel: 'Tugagan',
                )
              : const Icon(Icons.chevron_right, color: Tones.muted),
        ),
      ),
    );
  }
}
