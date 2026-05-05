import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'debug_log.dart';
import 'display/display_mode.dart';
import 'state/dice_state.dart';
import 'services/voice_service.dart';
import 'services/system_tts_voice.dart';
import 'services/recorded_voiceover.dart';
import 'services/recorded_voiceover_setup.dart';
import 'services/dual_screen_service.dart';
import 'ui/main_view.dart';
import 'ui/cover_view.dart';

/// SharedPreferences key: when true, do not show the cover-display prompt banner again.
const String _coverPromptDontShowKey = 'cover_prompt_dont_show';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  final prefs = await SharedPreferences.getInstance();
  final mode = await getVoiceMode(prefs);
  final VoiceOutput voice = mode == VoiceMode.recorded
      ? RecordedVoiceover(prefs)
      : SystemTtsVoice();
  runApp(RazrDiceApp(voiceOutput: voice, prefs: prefs));
}

class RazrDiceApp extends StatefulWidget {
  const RazrDiceApp({
    super.key,
    required this.voiceOutput,
    required this.prefs,
  });

  final VoiceOutput voiceOutput;
  final SharedPreferences prefs;

  @override
  State<RazrDiceApp> createState() => _RazrDiceAppState();
}

class _RazrDiceAppState extends State<RazrDiceApp> {
  late DiceState _diceState;
  final DisplayModeController _displayModeController = DisplayModeController();

  /// Session-only: hide the cover prompt banner after "Dismiss" until app restart.
  bool _showCoverPromptBanner = true;

  /// Dual-screen (Jetpack WindowManager) status; refreshed after toggle or init.
  DualScreenStatus _dualScreenStatus = DualScreenStatus.unsupported();
  bool _dualScreenLoading = false;

  @override
  void initState() {
    super.initState();
    _diceState = DiceState(
      voiceOutput: widget.voiceOutput,
      prefs: widget.prefs,
    );
    if (!kIsWeb) {
      _refreshDualScreenStatus();
    }
  }

  Future<void> _refreshDualScreenStatus() async {
    // #region agent log
    debugLog(
      hypothesisId: 'A',
      location: 'main.dart:_refreshDualScreenStatus',
      message: 'getStatus called',
      data: null,
    );
    // #endregion
    final status = await DualScreenService.getStatus();
    // #region agent log
    debugLog(
      hypothesisId: 'A',
      location: 'main.dart:_refreshDualScreenStatus',
      message: 'getStatus returned',
      data: {'status': status.status, 'isActive': status.isActive},
    );
    // #endregion
    if (mounted) setState(() => _dualScreenStatus = status);
  }

  Future<void> _toggleDualScreen() async {
    if (kIsWeb || _dualScreenLoading) return;
    // #region agent log
    debugLog(
      hypothesisId: 'B',
      location: 'main.dart:_toggleDualScreen',
      message: 'toggle requested',
      data: {
        'currentStatus': _dualScreenStatus.status,
        'currentIsActive': _dualScreenStatus.isActive,
      },
    );
    // #endregion
    setState(() => _dualScreenLoading = true);
    try {
      final status = await DualScreenService.toggle();
      // #region agent log
      debugLog(
        hypothesisId: 'B,C,D',
        location: 'main.dart:_toggleDualScreen',
        message: 'toggle returned',
        data: {'status': status.status, 'isActive': status.isActive},
      );
      // #endregion
      if (mounted) {
        setState(() {
          _dualScreenStatus = status;
          _dualScreenLoading = false;
        });
        if (!status.canEnable && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                status.status == 'unsupported'
                    ? 'Cover display not available. Enable in Settings → External display → App behavior → Razr Dice.'
                    : 'Cover display unavailable (${status.status}). Try enabling in Settings → External display.',
              ),
              duration: const Duration(seconds: 5),
            ),
          );
        }
      }
    } catch (e) {
      // #region agent log
      debugLog(
        hypothesisId: 'C',
        location: 'main.dart:_toggleDualScreen',
        message: 'toggle threw',
        data: {'error': e.toString()},
      );
      // #endregion
      if (mounted) setState(() => _dualScreenLoading = false);
    }
  }

  bool get _coverPromptDontShow =>
      widget.prefs.getBool(_coverPromptDontShowKey) ?? false;

  void _setCoverPromptDontShow(bool value) async {
    await widget.prefs.setBool(_coverPromptDontShowKey, value);
    if (mounted) setState(() {});
  }

  /// Chooses MainScaffold (internal) vs CoverShell (cover) from classified [DisplayMode].
  /// State is shared: [DiceState] lives above, so cover/internal never reset on hinge/close/open.
  Widget buildRoot(BuildContext context, DisplayMode mode) {
    final body = mode == DisplayMode.internal
        ? MainView(
            state: _diceState,
            onRoll: () => _diceState.roll(),
            onToggleDualScreen: !kIsWeb ? _toggleDualScreen : null,
            dualScreenLoading: _dualScreenLoading,
          )
        : CoverView(state: _diceState, onRoll: () => _diceState.roll());

    if (mode == DisplayMode.internal) {
      final showBanner = _showCoverPromptBanner && !_coverPromptDontShow;
      return Scaffold(
        appBar: AppBar(
          title: const Text('Razr Dice'),
          actions: [
            if (!kIsWeb && _dualScreenStatus.isSupported) ...[
              IconButton(
                icon: _dualScreenLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(
                        _dualScreenStatus.isDualScreenActive
                            ? Icons.splitscreen
                            : Icons.splitscreen_outlined,
                      ),
                onPressed: _dualScreenLoading ? null : _toggleDualScreen,
                tooltip: _dualScreenStatus.isDualScreenActive
                    ? 'Disable dual-screen'
                    : 'Enable dual-screen (show on cover display)',
              ),
            ],
            IconButton(
              icon: const Icon(Icons.settings),
              onPressed: () => _openSettings(context),
              tooltip: 'Voice settings',
            ),
          ],
        ),
        body: showBanner
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _CoverPromptBanner(
                    onDismiss: () {
                      setState(() => _showCoverPromptBanner = false);
                    },
                    onDontShowAgain: () {
                      _setCoverPromptDontShow(true);
                    },
                  ),
                  Expanded(child: body),
                ],
              )
            : body,
      );
    }
    return body;
  }

  void _setVoiceMode(VoiceMode mode) async {
    await setVoiceMode(widget.prefs, mode);
    final VoiceOutput voice = mode == VoiceMode.recorded
        ? RecordedVoiceover(widget.prefs)
        : SystemTtsVoice();
    setState(() {
      _diceState.voiceOutput = voice;
    });
  }

  void _openSettings(BuildContext context) {
    final mode = widget.prefs.getString('voice_mode') == 'recorded'
        ? VoiceMode.recorded
        : VoiceMode.systemTts;
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Voice output',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              SegmentedButton<VoiceMode>(
                segments: const [
                  ButtonSegment(
                    value: VoiceMode.systemTts,
                    label: Text('System TTS'),
                    icon: Icon(Icons.volume_up),
                  ),
                  ButtonSegment(
                    value: VoiceMode.recorded,
                    label: Text('Recorded'),
                    icon: Icon(Icons.mic),
                  ),
                ],
                selected: {mode},
                onSelectionChanged: (Set<VoiceMode> selected) {
                  _setVoiceMode(selected.single);
                  Navigator.pop(context);
                },
              ),
              if (mode == VoiceMode.recorded) ...[
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    Navigator.push<void>(
                      context,
                      MaterialPageRoute(
                        builder: (context) => RecordedVoiceoverSetupScreen(
                          recordedVoiceover:
                              _diceState.voiceOutput as RecordedVoiceover,
                          onBack: () => Navigator.pop(context),
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.settings_voice),
                  label: const Text('Setup voiceover'),
                ),
              ],
              const SizedBox(height: 24),
              const Divider(),
              const SizedBox(height: 8),
              Text(
                'Cover display',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(
                'Enable on cover:',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'To use dice on the cover: Settings → External display → App behavior → enable Razr Dice '
                'and choose Auto transition or Manual transition.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () async {
                  final log = await DualScreenService.getDebugLog();
                  if (context.mounted) {
                    await Clipboard.setData(
                      ClipboardData(text: log.isEmpty ? '(no log yet)' : log),
                    );
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            log.isEmpty
                                ? 'No debug log yet. Use Second screen first.'
                                : 'Debug log copied to clipboard. Paste somewhere to share.',
                          ),
                        ),
                      );
                    }
                  }
                },
                icon: const Icon(Icons.bug_report, size: 20),
                label: const Text('Copy dual-screen debug log'),
              ),
              const SizedBox(height: 16),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
            ],
          ),
        ),
      ),
    );
  }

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
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF1E1E1E),
          foregroundColor: Colors.white,
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            minimumSize: const Size(48, 48),
            textStyle: const TextStyle(fontSize: 18),
          ),
        ),
      ),
      home: ListenableBuilder(
        listenable: _diceState,
        builder: (context, _) {
          return Builder(
            builder: (context) {
              final metrics = DisplayMetrics.fromContext(context);
              final mode = DisplayModeClassifier.classify(metrics);
              _displayModeController.update(mode, metrics);

              Widget root = buildRoot(context, mode);
              if (kDebugMode) {
                root = Stack(
                  children: [
                    Positioned.fill(child: root),
                    Positioned(
                      left: 0,
                      right: 0,
                      top: 0,
                      child: IgnorePointer(
                        child: Material(
                          type: MaterialType.transparency,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            color: Colors.black54,
                            child: Text(
                              'Display: ${mode.name} | '
                              '${metrics.size.width.toStringAsFixed(0)}×${metrics.size.height.toStringAsFixed(0)} dp',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              }
              return root;
            },
          );
        },
      ),
    );
  }
}

class _CoverPromptBanner extends StatelessWidget {
  const _CoverPromptBanner({
    required this.onDismiss,
    required this.onDontShowAgain,
  });

  final VoidCallback onDismiss;
  final VoidCallback onDontShowAgain;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  'To use dice on the cover: Settings → External display → App behavior → enable Razr Dice.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              const SizedBox(width: 8),
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  TextButton(onPressed: onDismiss, child: const Text('Got it')),
                  TextButton(
                    onPressed: onDontShowAgain,
                    child: const Text("Don't show again"),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
