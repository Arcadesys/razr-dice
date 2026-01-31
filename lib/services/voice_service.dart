/// Speaks the roll result (values and total). Implementations: system TTS or recorded clips.
abstract class VoiceOutput {
  Future<void> speakResult(List<int> values, int total);
}
