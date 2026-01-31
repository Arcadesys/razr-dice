import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const List<int> _diceTypes = [4, 8, 10, 12, 20, 100];
const int _gridCrossAxisCount = 3;

/// Circular dice buttons in a grid (D4, D8, D10, D12, D20, D100).
class DiceButtons extends StatelessWidget {
  const DiceButtons({
    super.key,
    required this.onAddDie,
    this.buttonSize = 56.0,
    this.spacing = 12.0,
  });

  final void Function(int sides) onAddDie;
  final double buttonSize;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textStyle = theme.textTheme.titleSmall?.copyWith(
      fontWeight: FontWeight.bold,
    ) ?? const TextStyle(fontSize: 14, fontWeight: FontWeight.bold);

    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.maxWidth;
        final totalGaps = (_gridCrossAxisCount - 1) * spacing;
        final cellSize = ((availableWidth - totalGaps) / _gridCrossAxisCount)
            .clamp(48.0, 80.0);
        final size = cellSize;

        return Wrap(
          alignment: WrapAlignment.center,
          spacing: spacing,
          runSpacing: spacing,
          children: _diceTypes.map((sides) {
            final label = sides == 100 ? 'D100' : 'D$sides';
            return SizedBox(
              width: size,
              height: size,
              child: Material(
                color: theme.colorScheme.primaryContainer,
                shape: const CircleBorder(),
                child: InkWell(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    onAddDie(sides);
                  },
                  customBorder: const CircleBorder(),
                  child: Center(
                    child: Text(
                      label,
                      style: textStyle.copyWith(
                        color: theme.colorScheme.onPrimaryContainer,
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}
