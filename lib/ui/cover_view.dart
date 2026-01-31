import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../state/dice_state_view.dart';
import 'widgets/dice_3d_widget.dart';

/// Cover (external) view: 3D dice rolling when rolling; result in large text when done; always shows previous rolls.
/// In landscape (laptop/tent mode, display facing audience), uses an audience-focused layout.
/// Accepts [DiceStateView] so it works with both [DiceState] (main) and [DiceStateSnapshot] (cover display).
class CoverView extends StatelessWidget {
  const CoverView({
    super.key,
    required this.state,
    required this.onRoll,
  });

  final DiceStateView state;
  final VoidCallback onRoll;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final size = MediaQuery.sizeOf(context);
    final isLaptopMode = size.width > size.height;

    if (isLaptopMode) {
      return _LaptopModeCover(
        state: state,
        theme: theme,
        size: size,
      );
    }
    return _PortraitCover(
      state: state,
      onRoll: onRoll,
      theme: theme,
      size: size,
    );
  }
}

class _PortraitCover extends StatelessWidget {
  const _PortraitCover({
    required this.state,
    required this.onRoll,
    required this.theme,
    required this.size,
  });

  final DiceStateView state;
  final VoidCallback onRoll;
  final ThemeData theme;
  final Size size;

  @override
  Widget build(BuildContext context) {
    final side = size.shortestSide;

    return ColoredBox(
      color: theme.scaffoldBackgroundColor,
      child: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: _CoverMainContent(
                state: state,
                onRoll: onRoll,
                theme: theme,
                diceSize: side * 0.5,
                diceContainerWidth: side * 0.85,
                diceContainerHeight: side * 0.5,
                resultFontSize: 28,
                totalFontSize: 22,
                rollButtonMinWidth: side * 0.5,
              ),
            ),
            _PreviousRollsSection(rolls: state.recentRolls, theme: theme),
          ],
        ),
      ),
    );
  }
}

/// Landscape layout for laptop/tent mode: external display facing audience.
/// Result-only: one big number (or "Rolling…"). Controls live on the internal display.
class _LaptopModeCover extends StatelessWidget {
  const _LaptopModeCover({
    required this.state,
    required this.theme,
    required this.size,
  });

  final DiceStateView state;
  final ThemeData theme;
  final Size size;

  @override
  Widget build(BuildContext context) {
    final shortestSide = size.shortestSide;
    final resultFontSize = shortestSide * 0.35;

    return ColoredBox(
      color: theme.scaffoldBackgroundColor,
      child: SafeArea(
        child: Center(
          child: state.isRolling
              ? Text(
                  'Rolling…',
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    fontSize: resultFontSize * 0.4,
                  ),
                )
              : state.lastTotal != null
                  ? Text(
                      '${state.lastTotal}',
                      style: theme.textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            fontSize: resultFontSize,
                          ) ??
                          TextStyle(
                            fontSize: resultFontSize,
                            fontWeight: FontWeight.bold,
                          ),
                    )
                  : Text(
                      state.selection.isEmpty
                          ? 'Open phone to add dice'
                          : 'Roll from main screen',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontSize: shortestSide * 0.06,
                      ),
                      textAlign: TextAlign.center,
                    ),
        ),
      ),
    );
  }
}

class _CoverMainContent extends StatelessWidget {
  const _CoverMainContent({
    required this.state,
    required this.onRoll,
    required this.theme,
    required this.diceSize,
    required this.diceContainerWidth,
    required this.diceContainerHeight,
    required this.resultFontSize,
    required this.totalFontSize,
    required this.rollButtonMinWidth,
  });

  final DiceStateView state;
  final VoidCallback onRoll;
  final ThemeData theme;
  final double diceSize;
  final double diceContainerWidth;
  final double diceContainerHeight;
  final double resultFontSize;
  final double totalFontSize;
  final double rollButtonMinWidth;

  @override
  Widget build(BuildContext context) {
    if (state.selection.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Open phone to add dice',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
              fontSize: 20,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SizedBox(
          width: diceContainerWidth,
          height: diceContainerHeight,
          child: Dice3dWidget(
            selection: state.selection,
            isRolling: state.isRolling,
            size: diceSize,
          ),
        ),
        const SizedBox(height: 16),
        if (state.isRolling)
          Text(
            'Rolling…',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
              fontSize: 24,
            ),
          )
        else if (state.lastValues != null && state.lastTotal != null)
          Column(
            children: [
              Text(
                state.lastValues!.join('  •  '),
                style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      fontSize: resultFontSize,
                    ) ??
                TextStyle(
                  fontSize: resultFontSize,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Total: ${state.lastTotal}',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  fontSize: totalFontSize,
                ),
              ),
            ],
          )
        else
          FilledButton.icon(
            onPressed: () {
              HapticFeedback.mediumImpact();
              onRoll();
            },
            icon: const Icon(Icons.casino),
            label: const Text('Roll'),
            style: FilledButton.styleFrom(
              minimumSize: Size(rollButtonMinWidth, 52),
              textStyle: const TextStyle(fontSize: 20),
            ),
          ),
      ],
    );
  }
}

class _PreviousRollsSection extends StatelessWidget {
  const _PreviousRollsSection({
    required this.rolls,
    required this.theme,
  });

  final List<RollRecord> rolls;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(
          alpha: 0.5,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Previous rolls',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          if (rolls.isEmpty)
            Text(
              'No rolls yet',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontStyle: FontStyle.italic,
              ),
            )
          else
            ...rolls.take(10).map(
                  (r) => Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      '${r.values.join(' + ')} = ${r.total}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
        ],
      ),
    );
  }
}
