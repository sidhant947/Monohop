import 'package:shared_preferences/shared_preferences.dart';

abstract class ScoreStorage {
  Future<int> loadHighScore();
  Future<void> saveHighScore(int score);
}

class SharedPreferencesScoreStorage implements ScoreStorage {
  static const String _highScoreKey = 'monohop_high_score';

  @override
  Future<int> loadHighScore() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_highScoreKey) ?? 0;
  }

  @override
  Future<void> saveHighScore(int score) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_highScoreKey, score);
  }
}

class InMemoryScoreStorage implements ScoreStorage {
  int _highScore = 0;

  @override
  Future<int> loadHighScore() async => _highScore;

  @override
  Future<void> saveHighScore(int score) async {
    _highScore = score;
  }
}
