import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/models/portfolio.dart';

/// Persists the whole portfolio (wallet + holdings + orders) as ONE JSON blob.
/// A single write means a crash can never leave the balance deducted but the
/// holding missing (or vice versa).
class PortfolioRepository {
  PortfolioRepository(this._prefs);

  static const _key = 'portfolio_v1';
  final SharedPreferences _prefs;

  Portfolio load() {
    final raw = _prefs.getString(_key);
    if (raw == null) return Portfolio.initial();
    try {
      return Portfolio.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (e) {
      // Corrupt or incompatible data: start fresh rather than crash on launch.
      debugPrint('PortfolioRepository: could not read saved portfolio ($e)');
      return Portfolio.initial();
    }
  }

  Future<void> save(Portfolio portfolio) async {
    final ok = await _prefs.setString(_key, jsonEncode(portfolio.toJson()));
    if (!ok) throw StateError('Failed to persist portfolio');
  }
}
