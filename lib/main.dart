import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'src/app.dart';
import 'src/audio.dart';
import 'src/content.dart';
import 'src/progress.dart';
import 'src/storage.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'Kontent va lugʻat',
    ], await rootBundle.loadString('NOTICE.md'));
  });
  final course = await Course.load(rootBundle);
  final progress = await Progress.open(course, await openStorage());
  runApp(BoginApp(progress: progress, speaker: Speaker(course.audio)));
}
