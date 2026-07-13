import 'package:shared_preferences/shared_preferences.dart';

/// Lightweight persistent storage for player progress.
/// Everything is stored locally so the app works fully offline.
class GameStorage {
  GameStorage._(this._prefs);

  final SharedPreferences _prefs;

  static const String _kCoins = 'total_coins';
  static const String _kBestScore = 'best_score';
  static const String _kBestStreak = 'best_streak';
  static const String _kTotalSorted = 'total_sorted';
  static const String _kRounds = 'rounds_played';

  static Future<GameStorage> create() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return GameStorage._(prefs);
  }

  int get coins => _prefs.getInt(_kCoins) ?? 0;
  int get bestScore => _prefs.getInt(_kBestScore) ?? 0;
  int get bestStreak => _prefs.getInt(_kBestStreak) ?? 0;
  int get totalSorted => _prefs.getInt(_kTotalSorted) ?? 0;
  int get roundsPlayed => _prefs.getInt(_kRounds) ?? 0;

  Future<void> addCoins(int value) async {
    await _prefs.setInt(_kCoins, coins + value);
  }

  Future<void> addSorted(int value) async {
    await _prefs.setInt(_kTotalSorted, totalSorted + value);
  }

  Future<void> incrementRounds() async {
    await _prefs.setInt(_kRounds, roundsPlayed + 1);
  }

  Future<void> updateBestScore(int value) async {
    if (value > bestScore) {
      await _prefs.setInt(_kBestScore, value);
    }
  }

  Future<void> updateBestStreak(int value) async {
    if (value > bestStreak) {
      await _prefs.setInt(_kBestStreak, value);
    }
  }
}
