import 'package:flutter_tts/flutter_tts.dart';
import 'voice_service.dart';

class SystemTtsVoice implements VoiceOutput {
  SystemTtsVoice() {
    _tts.setSpeechRate(0.9);
    _tts.setVolume(1.0);
  }

  final FlutterTts _tts = FlutterTts();

  @override
  Future<void> speakResult(List<int> values, int total) async {
    // Group by value: e.g. [7, 7, 6, 6, 6] -> {7: 2, 6: 3}
    final counts = <int, int>{};
    for (final v in values) {
      counts[v] = (counts[v] ?? 0) + 1;
    }
    final sortedValues = counts.keys.toList()..sort((a, b) => b.compareTo(a));

    final rollParts = <String>[];
    for (final v in sortedValues) {
      final n = counts[v]!;
      rollParts.add(n == 1 ? 'a $v' : '$n ${v}s');
    }

    final rollPhrase = rollParts.length == 1
        ? rollParts.single
        : '${rollParts.sublist(0, rollParts.length - 1).join(', ')}, and ${rollParts.last}';

    final phrase = values.length == 1 && total == values.single
        ? 'You rolled $rollPhrase.'
        : 'You rolled $rollPhrase, and that\'s $total.';
    await _tts.speak(phrase);
  }
}
