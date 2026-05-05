import 'dart:convert';
import 'dart:io';

const _logPath = '/Users/austen/code/razr-dice/.cursor/debug.log';

void debugLog({
  required String hypothesisId,
  required String location,
  required String message,
  Map<String, dynamic>? data,
}) {
  try {
    final payload = {
      'hypothesisId': hypothesisId,
      'location': location,
      'message': message,
      if (data != null) 'data': data,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
      'sessionId': 'debug-session',
    };
    File(
      _logPath,
    ).writeAsStringSync('${jsonEncode(payload)}\n', mode: FileMode.append);
  } catch (_) {}
}
