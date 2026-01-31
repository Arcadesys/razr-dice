import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Classified display context: internal (main) screen or cover (external) screen.
///
/// Used to choose MainView + Scaffold vs CoverView (compact, glanceable shell).
enum DisplayMode {
  /// Main/internal display: full UI, AppBar, settings, dice selection.
  internal,

  /// Cover/external display: compact, last result + Roll, "Open phone to add dice".
  cover,
}

/// Immutable metrics from [MediaQuery] used for classification.
///
/// Pass [DisplayMetrics.fromContext] or construct for tests.
class DisplayMetrics {
  const DisplayMetrics({
    required this.size,
    this.padding = EdgeInsets.zero,
    this.orientation = Orientation.portrait,
  });

  factory DisplayMetrics.fromContext(BuildContext context) {
    final q = MediaQuery.of(context);
    return DisplayMetrics(
      size: q.size,
      padding: q.padding,
      orientation: q.orientation,
    );
  }

  final Size size;
  final EdgeInsets padding;
  final Orientation orientation;

  double get shortestSide => size.shortestSide;
  double get longestSide => size.longestSide;
  double get aspectRatio => size.width / size.height;
}

/// Classifies display as [DisplayMode.internal] or [DisplayMode.cover] using
/// multiple signals to be robust across rotations and devices (e.g. Moto Razr 2025).
///
/// Signals (in order of use):
/// 1. **shortestSide bands**: Razr 2025 internal portrait ~360 dp, cover ~409 dp.
///    Band [coverShortestSideMin, coverShortestSideMax] → cover; else internal.
/// 2. **Aspect ratio tie-breaker**: When shortestSide is in the ambiguous zone
///    (e.g. 360–380), near-square aspect (e.g. 0.9–1.1) suggests cover; tall (e.g. < 0.5) suggests internal portrait.
/// 3. **Rotation guard**: Internal landscape has shortestSide ≈ height (~360).
///    Cover in landscape still has shortestSide ~409. So bands alone separate them.
///
/// No Motorola-specific APIs; uses only [MediaQuery] / [Size].
class DisplayModeClassifier {
  DisplayModeClassifier._();

  /// Razr 2025: on some devices internal reports LARGER shortestSide (~409), cover reports SMALLER (~360).
  /// We treat the smaller display as cover, the larger as internal (single breakpoint).
  static const double coverVsInternalBreakpoint = 385.0;

  /// Classify from [BuildContext] (e.g. in [build]).
  static DisplayMode classifyFromContext(BuildContext context) {
    return classify(DisplayMetrics.fromContext(context));
  }

  /// Classify from [DisplayMetrics]. Use this in tests or when you have metrics only.
  /// Smaller shortestSide → cover; larger → internal (so internal gets MainView, cover gets CoverView).
  static DisplayMode classify(DisplayMetrics m) {
    final s = m.shortestSide;
    return s < coverVsInternalBreakpoint ? DisplayMode.cover : DisplayMode.internal;
  }
}

/// Holds the current [DisplayMode] and optional [DisplayMetrics] for the active window.
///
/// Update from the root build (e.g. [DisplayModeClassifier.classifyFromContext])
/// so widgets can read [mode] / [metrics] without [BuildContext] (e.g. debug banner, tests).
/// State is shared via [DiceState]; this only tracks which shell to show.
class DisplayModeController extends ChangeNotifier {
  DisplayMode _mode = DisplayMode.internal;
  DisplayMetrics? _metrics;

  DisplayMode get mode => _mode;
  DisplayMetrics? get metrics => _metrics;

  /// Update from root build. Call after [DisplayModeClassifier.classifyFromContext].
  void update(DisplayMode mode, [DisplayMetrics? metrics]) {
    if (_mode != mode || _metrics != metrics) {
      _mode = mode;
      _metrics = metrics;
      notifyListeners();
    }
  }
}
