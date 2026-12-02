import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/game_rules.dart';
import '../models/game_settings.dart';
import '../models/side.dart';
import '../models/theme_preset.dart';

/// 한 플레이어의 상태.
class PlayerState {
  String name;
  int score;
  int sets;

  PlayerState(this.name, {this.score = 0, this.sets = 0});

  Map<String, dynamic> toJson() => {'name': name, 'score': score, 'sets': sets};

  factory PlayerState.fromJson(Map<String, dynamic> j, String fallbackName) {
    return PlayerState(
      (j['name'] as String?)?.trim().isNotEmpty == true
          ? j['name'] as String
          : fallbackName,
      score: _clamp((j['score'] as num?)?.toInt() ?? 0),
      sets: (j['sets'] as num?)?.toInt() ?? 0,
    );
  }

  static int _clamp(int v) =>
      v < 0 ? 0 : (v > GameSettings.hardMax ? GameSettings.hardMax : v);
}

/// 진행 시간 상태.
class _TimerState {
  final Duration accumulated;
  final DateTime? runningSince;
  final bool started;

  const _TimerState(this.accumulated, this.runningSince, this.started);
}

/// 실행 취소용 스냅샷.
class _Snapshot {
  final List<int> scores;
  final List<int> sets;
  final int? gameWinner;

  /// 진행 시간 초기화를 취소할 때만 기록된다.
  final _TimerState? timer;

  /// 이 동작 직후 자동 코트 전환이 일어났는지 (실행 취소 시 되돌림).
  bool autoSwapped = false;

  /// 이 동작 전의 '이번 게임 코트 전환 완료' 상태.
  final bool courtChangedBefore;

  _Snapshot(this.scores, this.sets, this.gameWinner, this.timer,
      this.courtChangedBefore);
}

/// 스코어보드 전체 상태와 규칙을 관리한다. (UI와 분리)
class ScoreboardController extends ChangeNotifier {
  ScoreboardController({this.announcer});

  /// 음성 출력 함수. null이면 음성을 내지 않는다(테스트 등).
  final void Function(String text)? announcer;

  static const String _prefsKey = 'scoreboard_state_v1';
  static const List<String> defaultNames = ['Player1', 'Player2'];
  static const int _maxHistory = 100;

  final List<PlayerState> players = [
    PlayerState(defaultNames[0]),
    PlayerState(defaultNames[1]),
  ];

  GameSettings settings = const GameSettings();

  /// true면 Player2가 왼쪽, Player1이 오른쪽에 표시된다.
  bool swapped = false;

  bool voiceEnabled = false;

  /// 게임이 끝났을 때 승자 인덱스. '다음 게임'을 누르기 전까지 득점이 잠긴다.
  int? gameWinner;

  // 진행 시간
  Duration _accumulated = Duration.zero;
  DateTime? _runningSince;

  /// 득점(또는 ▶ 버튼)으로 시간이 한 번이라도 시작되었는지.
  bool timerStarted = false;

  /// 이번 게임에서 자동 코트 전환을 이미 했는지 (한 게임에 한 번).
  bool courtChangedThisGame = false;

  /// 자동 코트 전환이 일어날 때마다 1씩 증가 (화면에서 알림 표시용).
  final ValueNotifier<int> courtChangeEvents = ValueNotifier<int>(0);

  final List<_Snapshot> _history = [];
  SharedPreferences? _prefs;

  // ───────────────────────── 조회 ─────────────────────────

  ThemePreset get theme => ThemePreset.byId(settings.themeId);

  /// 해당 화면 위치에 표시되는 플레이어 인덱스.
  int indexOf(Side side) => (side == Side.left) != swapped ? 0 : 1;

  Side sideOf(int playerIndex) =>
      indexOf(Side.left) == playerIndex ? Side.left : Side.right;

  PlayerState playerAt(Side side) => players[indexOf(side)];

  /// 플레이어 고유 색상 (좌우를 바꿔도 플레이어를 따라간다).
  Color colorOf(int playerIndex) =>
      playerIndex == 0 ? theme.player1 : theme.player2;

  bool get isDeuce =>
      GameRules.isDeuce(players[0].score, players[1].score, settings);

  bool get canUndo => _history.isNotEmpty;

  bool get timerRunning => _runningSince != null;

  Duration get elapsed {
    final since = _runningSince;
    final running =
        since == null ? Duration.zero : DateTime.now().difference(since);
    final total = _accumulated + running;
    return total.isNegative ? Duration.zero : total;
  }

  // ───────────────────────── 점수 ─────────────────────────

  /// [side] 쪽 플레이어 점수 +1.
  void addPoint(Side side) {
    if (gameWinner != null) return;
    final i = indexOf(side);
    final p = players[i];
    final o = players[1 - i];
    if (p.score >= GameSettings.hardMax) return;

    _pushHistory();
    p.score++;
    _resumeTimerOnScore();

    final w = GameRules.winner(players[0].score, players[1].score, settings);
    if (w != null) {
      players[w].sets++;
      gameWinner = w;
      // 한 게임(세트)이 끝나면 진행 시간을 멈춘다. 다음 득점 때 다시 작동.
      _pauseTimer();
      _say('${players[w].name} 승리. '
          '세트 스코어 ${players[w].sets} 대 ${players[1 - w].sets}');
    } else {
      final scoreText = isDeuce
          ? '${p.score} 대 ${o.score}, 듀스'
          : '${p.score} 대 ${o.score}';
      if (_shouldAutoCourtChange(p.score)) {
        _doAutoCourtChange(scoreText);
      } else {
        _say(scoreText);
      }
    }
    _changed();
  }

  bool _shouldAutoCourtChange(int scorerScore) =>
      settings.autoCourtChange &&
      !courtChangedThisGame &&
      scorerScore == settings.courtChangeScore;

  void _doAutoCourtChange(String scoreText) {
    swapped = !swapped;
    courtChangedThisGame = true;
    if (_history.isNotEmpty) _history.last.autoSwapped = true;
    // 음성 출력 버튼이 꺼져 있어도 '코트 체인지'는 알려 준다.
    announcer?.call(voiceEnabled ? '$scoreText. 코트 체인지' : '코트 체인지');
    courtChangeEvents.value++;
  }

  /// 좌우 세트 표시를 탭: 세트 +1, 3을 넘으면 0으로 순환 (0→1→2→3→0).
  void cycleSet(Side side) {
    final p = playerAt(side);
    _pushHistory();
    p.sets = p.sets >= 3 ? 0 : p.sets + 1;
    _say('${p.name} 세트 ${p.sets}');
    _changed();
  }

  /// [side] 쪽 플레이어 점수 -1.
  /// 게임이 끝난 상태에서 승자 쪽을 감소시키면 승리(세트 +1)도 함께 취소된다.
  void removePoint(Side side) {
    final i = indexOf(side);
    final p = players[i];
    if (gameWinner != null && gameWinner != i) return;
    if (p.score <= 0) return;

    _pushHistory();
    if (gameWinner == i) {
      if (p.sets > 0) p.sets--;
      gameWinner = null;
    }
    p.score--;
    _say('${p.score} 대 ${players[1 - i].score}');
    _changed();
  }

  /// 게임 종료 카드의 '되돌리기': 마지막 득점과 승리를 취소.
  void undoGameEnd() {
    final w = gameWinner;
    if (w == null) return;
    removePoint(sideOf(w));
  }

  /// 다음 게임 시작: 점수만 0으로 (세트·진행 시간 유지).
  void nextGame() {
    _pushHistory();
    for (final p in players) {
      p.score = 0;
    }
    gameWinner = null;
    courtChangedThisGame = false;
    _say('다음 게임');
    _changed();
  }

  // ───────────────────────── 초기화 ─────────────────────────

  void resetScores() {
    _pushHistory();
    for (final p in players) {
      p.score = 0;
    }
    gameWinner = null;
    courtChangedThisGame = false;
    _say('점수 초기화');
    _changed();
  }

  void resetSets() {
    _pushHistory();
    for (final p in players) {
      p.sets = 0;
    }
    _say('세트 초기화');
    _changed();
  }

  /// 진행 시간 0으로. 다음 득점(또는 ▶)부터 다시 시작한다.
  void resetTimer() {
    _pushHistory(includeTimer: true);
    _accumulated = Duration.zero;
    _runningSince = null;
    timerStarted = false;
    _changed();
  }

  /// 진행 시간 일시정지 / 재개 (시작 전이면 지금부터 시작).
  void toggleTimer() {
    if (_runningSince != null) {
      _pauseTimer();
    } else {
      timerStarted = true;
      _runningSince = DateTime.now();
    }
    _changed();
  }

  void _pauseTimer() {
    if (_runningSince == null) return;
    _accumulated = elapsed;
    _runningSince = null;
  }

  /// 득점하면 진행 시간이 흐르게 한다.
  /// 시작 전이면 시작하고, 일시정지 중이거나 초기화된 상태면 다시 작동시킨다.
  void _resumeTimerOnScore() {
    if (_runningSince != null) return;
    timerStarted = true;
    _runningSince = DateTime.now();
  }

  // ───────────────────────── 실행 취소 ─────────────────────────

  /// 마지막 점수 변경·초기화를 취소.
  void undo() {
    if (_history.isEmpty) return;
    final s = _history.removeLast();
    for (var i = 0; i < 2; i++) {
      players[i].score = s.scores[i];
      players[i].sets = s.sets[i];
    }
    gameWinner = s.gameWinner;
    courtChangedThisGame = s.courtChangedBefore;
    if (s.autoSwapped) swapped = !swapped;
    final t = s.timer;
    if (t != null) {
      _accumulated = t.accumulated;
      _runningSince = t.runningSince;
      timerStarted = t.started;
    }
    _say('${playerAt(Side.left).score} 대 ${playerAt(Side.right).score}');
    _changed();
  }

  void _pushHistory({bool includeTimer = false}) {
    _history.add(_Snapshot(
      players.map((p) => p.score).toList(),
      players.map((p) => p.sets).toList(),
      gameWinner,
      includeTimer
          ? _TimerState(_accumulated, _runningSince, timerStarted)
          : null,
      courtChangedThisGame,
    ));
    if (_history.length > _maxHistory) _history.removeAt(0);
  }

  // ───────────────────────── 기타 ─────────────────────────

  void swapSides() {
    swapped = !swapped;
    _changed();
  }

  void renamePlayer(int index, String name) {
    final trimmed = name.trim();
    players[index].name = trimmed.isEmpty ? defaultNames[index] : trimmed;
    _changed();
  }

  void setVoiceEnabled(bool value) {
    voiceEnabled = value;
    if (value) _say('음성 안내를 켭니다');
    _changed();
  }

  void updateSettings(GameSettings value) {
    settings = value.normalized();
    _changed();
  }

  void _say(String text) {
    if (voiceEnabled) announcer?.call(text);
  }

  // ───────────────────────── 저장 ─────────────────────────

  Future<void> load() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      final raw = _prefs!.getString(_prefsKey);
      if (raw == null) return;
      final j = jsonDecode(raw) as Map<String, dynamic>;
      final ps = (j['players'] as List?) ?? const [];
      for (var i = 0; i < 2 && i < ps.length; i++) {
        players[i] = PlayerState.fromJson(
            Map<String, dynamic>.from(ps[i] as Map), defaultNames[i]);
      }
      if (j['settings'] is Map) {
        settings = GameSettings.fromJson(
            Map<String, dynamic>.from(j['settings'] as Map));
      }
      swapped = j['swapped'] as bool? ?? false;
      voiceEnabled = j['voiceEnabled'] as bool? ?? false;
      timerStarted = j['timerStarted'] as bool? ?? false;
      _accumulated =
          Duration(milliseconds: (j['timerAccumMs'] as num?)?.toInt() ?? 0);
      final since = (j['timerRunningSince'] as num?)?.toInt();
      _runningSince =
          since == null ? null : DateTime.fromMillisecondsSinceEpoch(since);
      final w = (j['gameWinner'] as num?)?.toInt();
      gameWinner = (w == 0 || w == 1) ? w : null;
      courtChangedThisGame = j['courtChangedThisGame'] as bool? ?? false;
    } catch (_) {
      // 저장된 데이터가 손상되었으면 기본값으로 시작한다.
    }
    notifyListeners();
  }

  Future<void> _save() async {
    try {
      _prefs ??= await SharedPreferences.getInstance();
      await _prefs!.setString(
        _prefsKey,
        jsonEncode({
          'players': players.map((p) => p.toJson()).toList(),
          'settings': settings.toJson(),
          'swapped': swapped,
          'voiceEnabled': voiceEnabled,
          'timerStarted': timerStarted,
          'timerAccumMs': _accumulated.inMilliseconds,
          'timerRunningSince': _runningSince?.millisecondsSinceEpoch,
          'gameWinner': gameWinner,
          'courtChangedThisGame': courtChangedThisGame,
        }),
      );
    } catch (_) {
      // 저장 실패는 앱 사용에 지장이 없으므로 무시.
    }
  }

  @override
  void dispose() {
    courtChangeEvents.dispose();
    super.dispose();
  }

  void _changed() {
    notifyListeners();
    _save();
  }
}
