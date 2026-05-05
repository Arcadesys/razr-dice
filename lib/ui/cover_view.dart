import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../state/dice_state.dart';
import 'widgets/dice_3d_widget.dart';

/// Solid blue used for the cover screen background.
const Color _coverBackgroundBlue = Color(0xFF1565C0);

/// Light text color on the blue cover background.
const Color _coverTextColor = Colors.white;

/// Cover (external) view: 3D dice rolling when rolling; result in large text when done; always shows previous rolls.
/// In landscape (laptop/tent mode, display facing audience), uses an audience-focused layout.
class CoverView extends StatelessWidget {
  const CoverView({super.key, required this.state, required this.onRoll});

  final DiceState state;
  final VoidCallback onRoll;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final size = MediaQuery.sizeOf(context);
    final isLaptopMode = size.width > size.height;

    if (isLaptopMode) {
      return _LaptopModeCover(
        state: state,
        onRoll: onRoll,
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

  final DiceState state;
  final VoidCallback onRoll;
  final ThemeData theme;
  final Size size;

  @override
  Widget build(BuildContext context) {
    final side = size.shortestSide;

    return ColoredBox(
      color: _coverBackgroundBlue,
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

/// Landscape layout for laptop/tent mode (external display facing audience).
class _LaptopModeCover extends StatelessWidget {
  const _LaptopModeCover({
    required this.state,
    required this.onRoll,
    required this.theme,
    required this.size,
  });

  final DiceState state;
  final VoidCallback onRoll;
  final ThemeData theme;
  final Size size;

  @override
  Widget build(BuildContext context) {
    final height = size.height;
    final width = size.width;
    final diceSize = height * 0.45;
    final diceContainerWidth = width * 0.35;
    final diceContainerHeight = height * 0.5;

    return ColoredBox(
      color: _coverBackgroundBlue,
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: _CoverMainContent(
                state: state,
                onRoll: onRoll,
                theme: theme,
                diceSize: diceSize,
                diceContainerWidth: diceContainerWidth,
                diceContainerHeight: diceContainerHeight,
                resultFontSize: 36,
                totalFontSize: 28,
                rollButtonMinWidth: width * 0.25,
              ),
            ),
            SizedBox(
              width: width * 0.35,
              child: _PreviousRollsSection(
                rolls: state.recentRolls,
                theme: theme,
                compact: true,
              ),
            ),
          ],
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

  final DiceState state;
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
            style: GoogleFonts.getFont(
              'Press Start 2P',
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: _coverTextColor,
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
            style: GoogleFonts.getFont(
              'Press Start 2P',
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: _coverTextColor,
            ),
          )
        else if (state.lastValues != null && state.lastTotal != null)
          Column(
            children: [
              Text(
                state.lastValues!.join('  •  '),
                style: GoogleFonts.getFont(
                  'Press Start 2P',
                  fontSize: resultFontSize * 0.6,
                  fontWeight: FontWeight.bold,
                  color: _coverTextColor,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Total: ${state.lastTotal}',
                style: GoogleFonts.getFont(
                  'Press Start 2P',
                  fontSize: totalFontSize * 0.6,
                  fontWeight: FontWeight.bold,
                  color: _coverTextColor,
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
            label: Text(
              'Roll',
              style: GoogleFonts.getFont(
                'Press Start 2P',
                fontSize: 12,
                color: _coverTextColor,
              ),
            ),
            style: FilledButton.styleFrom(
              minimumSize: Size(rollButtonMinWidth, 52),
              backgroundColor: const Color(0xFF0D47A1),
              foregroundColor: _coverTextColor,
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
    this.compact = false,
  });

  final List<RollRecord> rolls;
  final ThemeData theme;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 16,
        vertical: compact ? 8 : 12,
      ),
      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.12)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Previous rolls',
            style: GoogleFonts.getFont(
              'Press Start 2P',
              fontSize: compact ? 8 : 10,
              fontWeight: FontWeight.bold,
              color: _coverTextColor,
            ),
          ),
          SizedBox(height: compact ? 4 : 8),
          if (rolls.isEmpty)
            Text(
              'No rolls yet',
              style: GoogleFonts.getFont(
                'Press Start 2P',
                fontSize: compact ? 8 : 10,
                color: _coverTextColor.withValues(alpha: 0.8),
              ),
            )
          else
            ...rolls
                .take(compact ? 6 : 10)
                .map(
                  (r) => Padding(
                    padding: EdgeInsets.only(bottom: compact ? 2 : 4),
                    child: Text(
                      '${r.values.join(' + ')} = ${r.total}',
                      style: GoogleFonts.getFont(
                        'Press Start 2P',
                        fontSize: compact ? 8 : 10,
                        color: _coverTextColor,
                      ),
                    ),
                  ),
                ),
        ],
      ),
    );
  }
}
