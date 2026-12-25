import 'storage.dart';

/// The web build is only a development preview, so it forgets on reload.
Future<Storage> openStorage() async => MemoryStorage();
