import 'package:hive_flutter/hive_flutter.dart';

import '../../../../core/utils/day_key.dart';

/// Stores daily water intake locally in Hive (no Firestore collection required).
class WaterTrackerService {
  WaterTrackerService(this._box, {this.targetCups = 8});

  final Box<dynamic> _box;
  final int targetCups;

  static const int mlPerCup = 250;

  String _key(String uid, DateTime date) => 'water_${uid}_${dayKey(date)}';

  int getCups(String uid, DateTime date) {
    final value = _box.get(_key(uid, date));
    if (value is int && value >= 0) return value;
    return 0;
  }

  Future<int> setCups(String uid, DateTime date, int cups) async {
    final clamped = cups.clamp(0, 30);
    await _box.put(_key(uid, date), clamped);
    return clamped;
  }

  Future<int> increment(String uid, DateTime date) =>
      setCups(uid, date, getCups(uid, date) + 1);

  Future<int> decrement(String uid, DateTime date) =>
      setCups(uid, date, getCups(uid, date) - 1);
}
