import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../state/dice_state.dart';
import 'widgets/dice_buttons.dart';
import 'widgets/dice_3d_widget.dart';

/// Main (unfolded) view: top = selection + dice + Roll; bottom = grid of dice buttons + Roll/Clear circles.
class MainView extends StatelessWidget {
  const MainView({
    super.key,
    required this.state,
    required this.onRoll,
  });

  final DiceState state;
  final VoidCallback onRoll;

  static const double _circleButtonSize = 52.0;
  static const double _sectionPadding = 12.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final size = MediaQuery.sizeOf(context);
    final diceSize = (size.shortestSide * 0.28).clamp(64.0, 160.0);

    return Column(
      children: [
        Expanded(
          flex: 45,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                state.selectionDescription,
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  fontSize: 24,
                ) ?? const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: diceSize,
                width: diceSize,
                child: Dice3dWidget(
                  selection: state.selection,
                  isRolling: state.isRolling,
                  size: diceSize,
                ),
              ),
              const SizedBox(height: 8),
              _CircleIconButton(
                size: _circleButtonSize,
                icon: Icons.casino,
                tooltip: 'Roll',
                onPressed: state.selection.isEmpty || state.isRolling
                    ? null
                    : () {
                        HapticFeedback.mediumImpact();
                        onRoll();
                      },
              ),
            ],
          ),
        ),
        Expanded(
          flex: 55,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: _sectionPadding),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Add dice',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                DiceButtons(
                  onAddDie: (sides) => state.addDie(sides),
                  buttonSize: 56,
                  spacing: 12,
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _CircleIconButton(
                      size: _circleButtonSize,
                      icon: Icons.casino,
                      tooltip: 'Roll',
                      onPressed: state.selection.isEmpty || state.isRolling
                          ? null
                          : () {
                              HapticFeedback.mediumImpact();
                              onRoll();
                            },
                    ),
                    const SizedBox(width: 20),
                    _CircleIconButton(
                      size: _circleButtonSize,
                      icon: Icons.clear,
                      tooltip: 'Clear',
                      filled: false,
                      onPressed: state.selection.isEmpty || state.isRolling
                          ? null
                          : () {
                              HapticFeedback.selectionClick();
                              state.clear();
                            },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  const _CircleIconButton({
    required this.size,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.filled = true,
  });

  final double size;
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Tooltip(
      message: tooltip,
      child: SizedBox(
        width: size,
        height: size,
        child: Material(
          color: filled
              ? theme.colorScheme.primary
              : theme.colorScheme.surfaceContainerHighest,
          shape: const CircleBorder(),
          child: InkWell(
            onTap: onPressed,
            customBorder: const CircleBorder(),
            child: Icon(
              icon,
              color: filled
                  ? theme.colorScheme.onPrimary
                  : theme.colorScheme.onSurface,
              size: 26,
            ),
          ),
        ),
      ),
    );
  }
}
