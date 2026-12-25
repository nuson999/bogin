import 'package:audioplayers/audioplayers.dart';

/// Plays the recordings that ship with the app.
class Speaker {
  Speaker(this._files);
  final Map<String, String> _files;
  AudioPlayer? _player;

  bool has(String ko) => _files.containsKey(ko);

  Future<void> say(String ko) async {
    final file = _files[ko];
    if (file == null) return;
    final player = _player ??= AudioPlayer();
    await player.stop();
    await player.play(AssetSource('audio/$file'));
  }
}
