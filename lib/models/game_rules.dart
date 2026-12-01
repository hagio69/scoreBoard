import 'game_settings.dart';

/// 승패 판정 규칙 (UI와 분리된 순수 로직).
///
/// - 듀스 OFF: 승리 점수에 먼저 도달한 쪽이 승리.
/// - 듀스 ON : 승리 점수에 도달했더라도 점수 차가 1점이면 경기가 계속되며,
///             2점 차가 되거나 최대 점수에 먼저 도달한 쪽이 승리.
///             (예: 21점/최대 30점 → 20:20 듀스, 22:20 승리, 29:29 이후 30점 선취 승리)
class GameRules {
  const GameRules._();

  /// 승자의 플레이어 인덱스(0 또는 1). 아직 승부가 안 났으면 null.
  static int? winner(int a, int b, GameSettings s) {
    if (!s.deuce) {
      if (a >= s.targetScore) return 0;
      if (b >= s.targetScore) return 1;
      return null;
    }
    if (a >= s.maxScore) return 0;
    if (b >= s.maxScore) return 1;
    if (a >= s.targetScore && a - b >= 2) return 0;
    if (b >= s.targetScore && b - a >= 2) return 1;
    return null;
  }

  /// 현재 듀스 상황인지 (동점이고 둘 다 승리 점수 1점 전 이상).
  static bool isDeuce(int a, int b, GameSettings s) {
    return s.deuce &&
        s.targetScore > 1 &&
        s.maxScore > s.targetScore &&
        a == b &&
        a >= s.targetScore - 1;
  }
}
