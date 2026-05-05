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
/// [MediaQuery] size. Primary (main/internal) is the larger display; cover is the
/// smaller external display. Larger shortestSide → internal (MainView), smaller → cover (CoverView).
///
/// No Motorola-specific APIs; uses only [MediaQuery] / [Size].
class DisplayModeClassifier {
  DisplayModeClassifier._();

  /// Breakpoint: below this shortestSide we treat as cover (small display), at or above as internal (main).
  static const double coverVsInternalBreakpoint = 400.0;

  /// Classify from [BuildContext] (e.g. in [build]).
  static DisplayMode classifyFromContext(BuildContext context) {
    return classify(DisplayMetrics.fromContext(context));
  }

  /// Classify from [DisplayMetrics]. Larger shortestSide → internal (MainView); smaller → cover (CoverView).
  static DisplayMode classify(DisplayMetrics m) {
    final s = m.shortestSide;
    return s >= coverVsInternalBreakpoint
        ? DisplayMode.internal
        : DisplayMode.cover;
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
