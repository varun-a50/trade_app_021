import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../trading/domain/repositories/portfolio_repository.dart';
import '../models/portfolio_snapshot_dto.dart';

/// [PortfolioRepository] persisted in [SharedPreferences] with a reactive
/// [ValueNotifier] snapshot shared across Trading and Holdings features.
class LocalPortfolioRepository implements PortfolioRepository {
  LocalPortfolioRepository({required SharedPreferences preferences})
      : _preferences = preferences,
        _snapshotNotifier = ValueNotifier(PortfolioSnapshot.initial());

  static const String _storageKey = 'portfolio_snapshot_v1';

  final SharedPreferences _preferences;
  final ValueNotifier<PortfolioSnapshot> _snapshotNotifier;

  @override
  ValueListenable<PortfolioSnapshot> get snapshotListenable =>
      _snapshotNotifier;

  @override
  PortfolioSnapshot get currentSnapshot => _snapshotNotifier.value;

  @override
  Future<void> load() async {
    final raw = _preferences.getString(_storageKey);
    if (raw == null || raw.isEmpty) {
      final initial = PortfolioSnapshot.initial();
      _snapshotNotifier.value = initial;
      await saveSnapshot(initial);
      return;
    }

    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      _snapshotNotifier.value = PortfolioSnapshotDto.fromJson(decoded);
    } catch (_) {
      final initial = PortfolioSnapshot.initial();
      _snapshotNotifier.value = initial;
      await saveSnapshot(initial);
    }
  }

  @override
  Future<void> saveSnapshot(PortfolioSnapshot snapshot) async {
    _snapshotNotifier.value = snapshot;
    final encoded = jsonEncode(PortfolioSnapshotDto.toJson(snapshot));
    await _preferences.setString(_storageKey, encoded);
  }

  @override
  Future<void> resetAccount() async {
    await saveSnapshot(PortfolioSnapshot.initial());
  }
}
