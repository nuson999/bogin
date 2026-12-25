import 'dart:io';

import 'package:bogin/src/content.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class _DiskBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async =>
      ByteData.sublistView(await File(key).readAsBytes());

  // The default decodes long files in an isolate, which stalls widget tests.
  @override
  Future<String> loadString(String key, {bool cache = true}) async =>
      File(key).readAsStringSync();
}

Future<Course> loadCourse() {
  TestWidgetsFlutterBinding.ensureInitialized();
  return Course.load(_DiskBundle());
}
