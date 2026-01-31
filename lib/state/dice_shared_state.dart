import 'dice_state.dart';
import 'dice_state_view.dart';
import 'package:sub_screen/shared_state_manager.dart';

/// Snapshot of dice state shared between main and cover display.
/// [rollRequested] is set by the cover display to ask the main app to roll.
class DiceStateSnapshot implements DiceStateView {
  const DiceStateSnapshot({
    required this.selection,
    required this.isRolling,
    this.lastValues,
    this.lastTotal,
    required this.recentRolls,
    this.rollRequested = false,
  });

  @override
  final List<int> selection;
  @override
  final bool isRolling;
  @override
  final List<int>? lastValues;
  @override
  final int? lastTotal;
  @override
  final List<RollRecord> recentRolls;
  final bool rollRequested;

  DiceStateSnapshot copyWith({
    List<int>? selection,
    bool? isRolling,
    List<int>? lastValues,
    int? lastTotal,
    List<RollRecord>? recentRolls,
    bool? rollRequested,
  }) {
    return DiceStateSnapshot(
      selection: selection ?? this.selection,
      isRolling: isRolling ?? this.isRolling,
      lastValues: lastValues ?? this.lastValues,
      lastTotal: lastTotal ?? this.lastTotal,
      recentRolls: recentRolls ?? this.recentRolls,
      rollRequested: rollRequested ?? this.rollRequested,
    );
  }

  static DiceStateSnapshot fromDiceState(DiceState state) {
    return DiceStateSnapshot(
      selection: List<int>.from(state.selection),
      isRolling: state.isRolling,
      lastValues: state.lastValues != null ? List<int>.from(state.lastValues!) : null,
      lastTotal: state.lastTotal,
      recentRolls: List<RollRecord>.from(state.recentRolls),
      rollRequested: false,
    );
  }

  static DiceStateSnapshot fromJson(Map<String, dynamic> json) {
    final selection = (json['s'] as List<dynamic>?)?.cast<int>() ?? [];
    final recentRaw = json['r'] as List<dynamic>? ?? [];
    final recentRolls = recentRaw
        .map((e) => RollRecord.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    final lastV = json['lv'] as List<dynamic>?;
    return DiceStateSnapshot(
      selection: selection,
      isRolling: json['rolling'] as bool? ?? false,
      lastValues: lastV?.cast<int>(),
      lastTotal: json['lt'] as int?,
      recentRolls: recentRolls,
      rollRequested: json['req'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      's': selection,
      'rolling': isRolling,
      'lv': lastValues,
      'lt': lastTotal,
      'r': recentRolls.map((e) => e.toJson()).toList(),
      'req': rollRequested,
    };
  }
}

/// Shared state for dice snapshot; syncs between main and cover Flutter engines.
class DiceStateSharedState extends SharedState<DiceStateSnapshot> {
  @override
  DiceStateSnapshot fromJson(Map<String, dynamic> json) {
    return DiceStateSnapshot.fromJson(json);
  }

  @override
  Map<String, dynamic>? toJson(DiceStateSnapshot? data) {
    return data?.toJson();
  }

  /// Request a roll from the cover display. Main app will see [rollRequested] and call roll().
  void requestRoll() {
    final current = state;
    if (current == null || current.selection.isEmpty || current.isRolling) return;
    setState(current.copyWith(rollRequested: true));
  }

  /// Clear roll request after main app has started the roll.
  void clearRollRequest() {
    final current = state;
    if (current?.rollRequested != true) return;
    setState(current!.copyWith(rollRequested: false));
  }
}
