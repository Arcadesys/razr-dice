import 'package:flutter/material.dart';
import 'package:razr_dice/state/dice_shared_state.dart';
import 'package:razr_dice/ui/cover_view.dart';

/// Entry point for the cover (external) display when running simultaneously with the main display.
/// The sub_screen plugin launches this in a Presentation on the secondary display.
@pragma('vm:entry-point')
void coverDisplayEntry() {
  runApp(const CoverDisplayApp());
}

/// Minimal app for the cover display: shows [CoverView] driven by shared [DiceStateSnapshot].
class CoverDisplayApp extends StatelessWidget {
  const CoverDisplayApp({super.key});

  static final _sharedState = DiceStateSharedState();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Razr Dice',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.amber,
          brightness: Brightness.dark,
          primary: Colors.amber,
          onPrimary: Colors.black,
          surface: const Color(0xFF121212),
          onSurface: Colors.white,
          onSurfaceVariant: Colors.white70,
        ),
        textTheme: const TextTheme(
          bodyLarge: TextStyle(fontSize: 18),
          bodyMedium: TextStyle(fontSize: 16),
          titleLarge: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          titleMedium: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          headlineSmall: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          headlineMedium: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
          headlineLarge: TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
        ),
        scaffoldBackgroundColor: const Color(0xFF121212),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            minimumSize: const Size(48, 48),
            textStyle: const TextStyle(fontSize: 18),
          ),
        ),
      ),
      home: ValueListenableBuilder<DiceStateSnapshot?>(
        valueListenable: _sharedState,
        builder: (context, snapshot, _) {
          if (snapshot == null) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          return CoverView(
            state: snapshot,
            onRoll: () => _sharedState.requestRoll(),
          );
        },
      ),
    );
  }
}
