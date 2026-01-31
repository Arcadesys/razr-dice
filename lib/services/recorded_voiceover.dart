import 'dart:io';
import 'package:audioplayers/audioplayers.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'voice_service.dart';

const String _keyPrefix = 'voiceover_clip_';
const String _keyMode = 'voice_mode';

/// Plays user-recorded clips in sequence for "You rolled X and Y. Total Z."
class RecordedVoiceover implements VoiceOutput {
  RecordedVoiceover(this._prefs);

  final SharedPreferences _prefs;
  final AudioPlayer _player = AudioPlayer();

  static String clipKey(String id) => '$_keyPrefix$id';

  /// Persist path for a clip (e.g. "you_rolled", "17", "and", "total", "33").
  Future<void> setClipPath(String id, String path) async {
    await _prefs.setString(clipKey(id), path);
  }

  String? getClipPath(String id) {
    final path = _prefs.getString(clipKey(id));
    if (path == null) return null;
    if (!File(path).existsSync()) return null;
    return path;
  }

  /// Convert a number to clip ids: 1-20 single, 21+ as tens + ones (e.g. 33 -> ["30", "3"]).
  static List<String> _numberToClipIds(int n) {
    if (n <= 20 || n == 30 || n == 40 || n == 50 || n == 60 || n == 70 || n == 80 || n == 90 || n == 100) {
      return [n.toString()];
    }
    final tens = (n ~/ 10) * 10;
    final ones = n % 10;
    if (ones == 0) return [n.toString()];
    return [tens.toString(), ones.toString()];
  }

  /// Ordered clip ids for "You rolled 17 and 4 and 12. Total 33."
  List<String> _clipIdsForResult(List<int> values, int total) {
    final ids = <String>['you_rolled'];
    for (var i = 0; i < values.length; i++) {
      ids.addAll(_numberToClipIds(values[i]));
      if (i < values.length - 1) ids.add('and');
    }
    ids.add('total');
    ids.addAll(_numberToClipIds(total));
    return ids;
  }

  @override
  Future<void> speakResult(List<int> values, int total) async {
    final ids = _clipIdsForResult(values, total);
    for (final id in ids) {
      final path = getClipPath(id);
      if (path != null) {
        await _player.play(DeviceFileSource(path));
        await _player.onPlayerComplete.first;
      }
    }
  }
}

enum VoiceMode { systemTts, recorded }

Future<VoiceMode> getVoiceMode(SharedPreferences prefs) async {
  final v = prefs.getString(_keyMode);
  if (v == 'recorded') return VoiceMode.recorded;
  return VoiceMode.systemTts;
}

Future<void> setVoiceMode(SharedPreferences prefs, VoiceMode mode) async {
  await prefs.setString(_keyMode, mode == VoiceMode.recorded ? 'recorded' : 'tts');
}
