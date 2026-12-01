/// 경기 규칙과 앱 환경설정.
class GameSettings {
  /// 앱에서 허용하는 점수의 절대 상한 (점수 범위 0~31).
  static const int hardMax = 31;

  /// 한 게임 승리 점수 (예: 21점 선취).
  final int targetScore;

  /// 최대 점수. 듀스가 켜져 있을 때 이 점수에 먼저 도달하면 무조건 승리.
  final int maxScore;

  /// 듀스 진행 여부.
  final bool deuce;

  /// 색상 테마 id ([ThemePreset.id]).
  final String themeId;

  /// 휴대폰을 빠르게 기울여 득점하는 기능 사용 여부.
  final bool motionEnabled;

  const GameSettings({
    this.targetScore = 21,
    this.maxScore = 30,
    this.deuce = true,
    this.themeId = 'classic',
    this.motionEnabled = true,
  });

  GameSettings copyWith({
    int? targetScore,
    int? maxScore,
    bool? deuce,
    String? themeId,
    bool? motionEnabled,
  }) {
    return GameSettings(
      targetScore: targetScore ?? this.targetScore,
      maxScore: maxScore ?? this.maxScore,
      deuce: deuce ?? this.deuce,
      themeId: themeId ?? this.themeId,
      motionEnabled: motionEnabled ?? this.motionEnabled,
    );
  }

  /// 승리 점수는 1~31, 최대 점수는 승리 점수~31 범위로 맞춘다.
  GameSettings normalized() {
    final t = _clampInt(targetScore, 1, hardMax);
    final m = _clampInt(maxScore, t, hardMax);
    return copyWith(targetScore: t, maxScore: m);
  }

  Map<String, dynamic> toJson() => {
        'targetScore': targetScore,
        'maxScore': maxScore,
        'deuce': deuce,
        'themeId': themeId,
        'motionEnabled': motionEnabled,
      };

  factory GameSettings.fromJson(Map<String, dynamic> json) {
    const d = GameSettings();
    return GameSettings(
      targetScore: (json['targetScore'] as num?)?.toInt() ?? d.targetScore,
      maxScore: (json['maxScore'] as num?)?.toInt() ?? d.maxScore,
      deuce: json['deuce'] as bool? ?? d.deuce,
      themeId: json['themeId'] as String? ?? d.themeId,
      motionEnabled: json['motionEnabled'] as bool? ?? d.motionEnabled,
    ).normalized();
  }
}

int _clampInt(int v, int lo, int hi) => v < lo ? lo : (v > hi ? hi : v);
