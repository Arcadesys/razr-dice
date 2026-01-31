import 'package:flutter/material.dart';
import '../state/dice_state.dart';
import 'main_view.dart';
import 'cover_view.dart';

/// Moto Razr: external (cover) ~409 dp shortestSide; internal portrait ~360 dp.
/// Breakpoint between them so internal gets MainView, cover gets CoverView.
const double coverBreakpoint = 385;

/// Chooses CoverView (external/cover screen) or MainView (internal/main) from MediaQuery.
class LayoutSelector extends StatelessWidget {
  /// Breakpoint for cover vs main display; use when choosing Scaffold vs bare body above.
  static const double breakpoint = coverBreakpoint;
  const LayoutSelector({
    super.key,
    required this.state,
    required this.onRoll,
  });

  final DiceState state;
  final VoidCallback onRoll;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final shortestSide = size.shortestSide;
    // shortestSide >= breakpoint → cover (~409); < breakpoint → internal (~360) → MainView.
    final isCover = shortestSide >= coverBreakpoint;

    if (isCover) {
      return CoverView(state: state, onRoll: onRoll);
    }
    return MainView(state: state, onRoll: onRoll);
  }
}
