/// One saved roll: individual values and total.
/// Lives here so [DiceStateView] can reference it without circular imports.
class RollRecord {
  const RollRecord({required this.values, required this.total});
  final List<int> values;
  final int total;

  Map<String, dynamic> toJson() => {'v': values, 't': total};
  static RollRecord fromJson(Map<String, dynamic> json) => RollRecord(
        values: List<int>.from(json['v'] as List),
        total: json['t'] as int,
      );
}

/// Read-only view of dice state used by [CoverView].
/// Implemented by [DiceState] and [DiceStateSnapshot] so both main and cover display can use the same UI.
abstract class DiceStateView {
  List<int> get selection;
  bool get isRolling;
  List<int>? get lastValues;
  int? get lastTotal;
  List<RollRecord> get recentRolls;
}
