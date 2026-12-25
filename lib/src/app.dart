import 'package:material_ui/material_ui.dart';

import 'audio.dart';
import 'home_page.dart';
import 'progress.dart';
import 'theme.dart';

/// Opens in the browser with the card id appended. Empty hides the button.
const reportFormUrl = String.fromEnvironment('REPORT_FORM_URL');

class BoginApp extends StatelessWidget {
  const BoginApp({super.key, required this.progress, required this.speaker});
  final Progress progress;
  final Speaker speaker;

  @override
  Widget build(BuildContext context) => AppScope(
    progress: progress,
    speaker: speaker,
    child: MaterialApp(
      title: 'Boʻgʻin',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: const HomePage(),
    ),
  );
}

/// Rebuilds its dependants whenever progress changes.
class AppScope extends InheritedNotifier<Progress> {
  const AppScope({
    super.key,
    required Progress progress,
    required this.speaker,
    required super.child,
  }) : super(notifier: progress);
  final Speaker speaker;

  static AppScope _of(BuildContext c) =>
      c.dependOnInheritedWidgetOfExactType<AppScope>()!;
  static Progress progressOf(BuildContext c) => _of(c).notifier!;
  static Speaker speakerOf(BuildContext c) => _of(c).speaker;
}
