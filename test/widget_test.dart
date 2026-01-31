import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:razr_dice/main.dart';
import 'package:razr_dice/services/system_tts_voice.dart';

void main() {
  testWidgets('App shows Razr Dice title', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      RazrDiceApp(
        voiceOutput: SystemTtsVoice(),
        prefs: prefs,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Razr Dice'), findsOneWidget);
  });
}
