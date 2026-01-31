import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/voice_service.dart';

/// One saved roll: individual values and total.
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

const int _maxRecentRolls = 10;
const String _recentRollsKey = 'recent_rolls';

/// Selected dice as list of sides (e.g. [20, 20, 8] = 2d20 + 1d8).
class DiceState extends ChangeNotifier {
  DiceState({
    VoiceOutput? voiceOutput,
    SharedPreferences? prefs,
  })  : _voiceOutput = voiceOutput,
        _prefs = prefs {
    _loadRecentRolls();
  }

  VoiceOutput? _voiceOutput;
  VoiceOutput? get voiceOutput => _voiceOutput;
  set voiceOutput(VoiceOutput? v) {
    _voiceOutput = v;
    notifyListeners();
  }

  final SharedPreferences? _prefs;
  final List<RollRecord> _recentRolls = [];
  List<RollRecord> get recentRolls => List.unmodifiable(_recentRolls);

  void _loadRecentRolls() {
    if (_prefs == null) return;
    final raw = _prefs.getString(_recentRollsKey);
    if (raw == null) return;
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      _recentRolls.clear();
      for (final e in list) {
        _recentRolls.add(RollRecord.fromJson(e as Map<String, dynamic>));
      }
    } catch (_) {
      _recentRolls.clear();
    }
  }

  void _saveRecentRolls() {
    if (_prefs == null) return;
    final list = _recentRolls.map((r) => r.toJson()).toList();
    _prefs.setString(_recentRollsKey, jsonEncode(list));
  }

  final List<int> _selection = [];
  List<int> get selection => List.unmodifiable(_selection);

  bool _isRolling = false;
  bool get isRolling => _isRolling;

  List<int>? _lastValues;
  List<int>? get lastValues => _lastValues == null ? null : List.unmodifiable(_lastValues!);

  int? _lastTotal;
  int? get lastTotal => _lastTotal;

  static const List<int> _diceTypes = [4, 8, 10, 12, 20, 100];

  void addDie(int sides) {
    if (_diceTypes.contains(sides)) {
      _selection.add(sides);
      notifyListeners();
    }
  }

  void clear() {
    _selection.clear();
    notifyListeners();
  }

  void removeLastDie() {
    if (_selection.isNotEmpty) {
      _selection.removeLast();
      notifyListeners();
    }
  }

  /// Returns a description like "2d20 + 1d8".
  String get selectionDescription {
    if (_selection.isEmpty) return 'No dice';
    final counts = <int, int>{};
    for (final s in _selection) {
      counts[s] = (counts[s] ?? 0) + 1;
    }
    final parts = counts.entries
        .map((e) => e.value > 1 ? '${e.value}d${e.key}' : 'd${e.key}')
        .toList();
    return parts.join(' + ');
  }

  static final Random _rng = Random();

  /// Roll current selection; sets isRolling, then after [rollDuration] sets result and calls voice.
  Future<void> roll({Duration rollDuration = const Duration(milliseconds: 1800)}) async {
    if (_selection.isEmpty) return;
    _isRolling = true;
    _lastValues = null;
    _lastTotal = null;
    notifyListeners();

    await Future<void>.delayed(rollDuration);

    final values = <int>[];
    for (final sides in _selection) {
      if (sides == 100) {
        values.add(_rng.nextInt(100) + 1);
      } else {
        values.add(_rng.nextInt(sides) + 1);
      }
    }
    _lastValues = values;
    _lastTotal = values.fold<int>(0, (a, b) => a + b);
    _recentRolls.insert(0, RollRecord(values: List.from(values), total: _lastTotal!));
    while (_recentRolls.length > _maxRecentRolls) {
      _recentRolls.removeLast();
    }
    _saveRecentRolls();
    _isRolling = false;
    notifyListeners();

    _voiceOutput?.speakResult(values, _lastTotal!);
  }
}
