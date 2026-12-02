import 'package:flutter_test/flutter_test.dart';
import 'package:scoreboard/models/game_rules.dart';
import 'package:scoreboard/models/game_settings.dart';
import 'package:scoreboard/models/side.dart';
import 'package:scoreboard/state/scoreboard_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('GameRules - 듀스 OFF', () {
    const s = GameSettings(targetScore: 21, maxScore: 30, deuce: false);

    test('승리 점수 먼저 도달하면 승리', () {
      expect(GameRules.winner(20, 20, s), isNull);
      expect(GameRules.winner(21, 20, s), 0);
      expect(GameRules.winner(5, 21, s), 1);
    });

    test('듀스 표시 없음', () {
      expect(GameRules.isDeuce(20, 20, s), isFalse);
    });
  });

  group('GameRules - 듀스 ON (21점 / 최대 30점)', () {
    const s = GameSettings(targetScore: 21, maxScore: 30, deuce: true);

    test('2점 차 미만이면 계속', () {
      expect(GameRules.winner(21, 20, s), isNull);
      expect(GameRules.winner(25, 24, s), isNull);
    });

    test('2점 차가 되면 승리', () {
      expect(GameRules.winner(21, 19, s), 0);
      expect(GameRules.winner(22, 20, s), 0);
      expect(GameRules.winner(24, 26, s), 1);
    });

    test('최대 점수 먼저 도달하면 1점 차여도 승리', () {
      expect(GameRules.winner(30, 29, s), 0);
      expect(GameRules.winner(29, 30, s), 1);
    });

    test('듀스 판정', () {
      expect(GameRules.isDeuce(20, 20, s), isTrue);
      expect(GameRules.isDeuce(23, 23, s), isTrue);
      expect(GameRules.isDeuce(19, 19, s), isFalse);
      expect(GameRules.isDeuce(21, 20, s), isFalse);
    });
  });

  test('설정 정규화: 점수 범위 0~31, 최대 점수 >= 승리 점수', () {
    final s = const GameSettings(targetScore: 40, maxScore: 10).normalized();
    expect(s.targetScore, 31);
    expect(s.maxScore, 31);
    final s2 = const GameSettings(targetScore: 15, maxScore: 10).normalized();
    expect(s2.maxScore, 15);
  });

  group('ScoreboardController', () {
    late ScoreboardController c;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      c = ScoreboardController();
    });

    test('득점 시 진행 시간 시작, 감소는 0 미만 불가', () {
      expect(c.timerStarted, isFalse);
      c.addPoint(Side.left);
      expect(c.players[0].score, 1);
      expect(c.timerStarted, isTrue);
      expect(c.timerRunning, isTrue);
      c.removePoint(Side.left);
      c.removePoint(Side.left);
      expect(c.players[0].score, 0);
    });

    test('진행 시간 일시정지·재개·초기화', () {
      c.addPoint(Side.left);
      c.toggleTimer();
      expect(c.timerRunning, isFalse);
      c.toggleTimer();
      expect(c.timerRunning, isTrue);
      // 정지 상태에서 어느 쪽이든 득점하면 다시 작동
      c.toggleTimer();
      expect(c.timerRunning, isFalse);
      c.addPoint(Side.right);
      expect(c.timerRunning, isTrue);
      c.resetTimer();
      expect(c.timerStarted, isFalse);
      expect(c.elapsed, Duration.zero);
      c.undo();
      expect(c.timerStarted, isTrue);
      c.resetTimer();
      c.addPoint(Side.left);
      expect(c.timerRunning, isTrue);
    });

    test('실행 취소는 마지막 변경부터 차례로', () {
      c.addPoint(Side.left);
      c.addPoint(Side.right);
      c.addPoint(Side.right);
      c.undo();
      expect(c.players[1].score, 1);
      c.undo();
      expect(c.players[1].score, 0);
      expect(c.players[0].score, 1);
    });

    test('좌우 교환 후에는 오른쪽이 Player1', () {
      c.swapSides();
      c.addPoint(Side.right);
      expect(c.players[0].score, 1);
      expect(c.players[1].score, 0);
    });

    test('게임 승리 → 세트 +1, 입력 잠금, 되돌리기, 다음 게임', () {
      c.updateSettings(
          const GameSettings(targetScore: 3, maxScore: 3, deuce: false));
      for (var i = 0; i < 3; i++) {
        c.addPoint(Side.right);
      }
      expect(c.gameWinner, 1);
      expect(c.players[1].sets, 1);

      c.addPoint(Side.left); // 잠금 상태라 무시
      expect(c.players[0].score, 0);

      c.undoGameEnd();
      expect(c.gameWinner, isNull);
      expect(c.players[1].sets, 0);
      expect(c.players[1].score, 2);

      c.addPoint(Side.right);
      c.nextGame();
      expect(c.players[1].score, 0);
      expect(c.players[1].sets, 1);
    });

    test('초기화 되돌리기', () {
      c.addPoint(Side.left);
      c.addPoint(Side.left);
      c.resetScores();
      expect(c.players[0].score, 0);
      c.undo();
      expect(c.players[0].score, 2);
    });

    test('점수는 31을 넘지 않음', () {
      c.updateSettings(
          const GameSettings(targetScore: 31, maxScore: 31, deuce: true));
      for (var i = 0; i < 40; i++) {
        c.addPoint(Side.left);
        if (c.gameWinner != null) break;
      }
      expect(c.players[0].score, 31);
    });

    test('게임(세트)이 끝나면 진행 시간 정지, 다음 득점 때 다시 작동', () {
      c.updateSettings(
          const GameSettings(targetScore: 2, maxScore: 2, deuce: false));
      c.addPoint(Side.left);
      expect(c.timerRunning, isTrue);
      c.addPoint(Side.left);
      expect(c.gameWinner, 0);
      expect(c.timerRunning, isFalse);
      c.nextGame();
      expect(c.timerRunning, isFalse);
      c.addPoint(Side.right);
      expect(c.timerRunning, isTrue);
    });

    test('세트 탭: 0→1→2→3→0 순환, 실행 취소 가능', () {
      c.cycleSet(Side.left);
      c.cycleSet(Side.left);
      c.cycleSet(Side.left);
      expect(c.players[0].sets, 3);
      c.cycleSet(Side.left);
      expect(c.players[0].sets, 0);
      c.undo();
      expect(c.players[0].sets, 3);
      c.swapSides();
      c.cycleSet(Side.left); // 교환 후 왼쪽은 Player2
      expect(c.players[1].sets, 1);
    });

    test('코트 전환 점수: 25→13, 21→11', () {
      expect(const GameSettings(targetScore: 25).courtChangeScore, 13);
      expect(const GameSettings(targetScore: 21).courtChangeScore, 11);
    });

    test('자동 코트 전환: 11점에서 한 번만, 실행 취소·다음 게임', () {
      final said = <String>[];
      final cc = ScoreboardController(announcer: said.add);
      cc.updateSettings(const GameSettings(
          targetScore: 21, maxScore: 30, autoCourtChange: true));
      for (var k = 0; k < 10; k++) {
        cc.addPoint(Side.left);
      }
      expect(cc.swapped, isFalse);
      cc.addPoint(Side.left); // Player1 11점
      expect(cc.swapped, isTrue);
      expect(cc.courtChangeEvents.value, 1);
      expect(said.last, contains('코트 체인지')); // 음성 버튼 꺼져 있어도 안내

      // 실행 취소하면 좌우도 원래대로
      cc.undo();
      expect(cc.swapped, isFalse);
      expect(cc.players[0].score, 10);
      cc.addPoint(Side.left);
      expect(cc.swapped, isTrue);

      // 같은 게임에서 상대가 11점이 되어도 다시 바뀌지 않음
      for (var k = 0; k < 11; k++) {
        cc.addPoint(Side.left); // 교환 후 왼쪽 = Player2
      }
      expect(cc.players[1].score, 11);
      expect(cc.swapped, isTrue);
      expect(cc.courtChangeEvents.value, 2);

      // 다음 게임에서는 다시 전환
      cc.nextGame();
      for (var k = 0; k < 11; k++) {
        cc.addPoint(Side.right);
      }
      expect(cc.swapped, isFalse);
    });

    test('자동 코트 전환 꺼져 있으면 바뀌지 않음', () {
      for (var k = 0; k < 11; k++) {
        c.addPoint(Side.left);
      }
      expect(c.swapped, isFalse);
    });

    test('빈 이름은 기본값으로', () {
      c.renamePlayer(0, '  ');
      expect(c.players[0].name, 'Player1');
      c.renamePlayer(1, '서윤');
      expect(c.players[1].name, '서윤');
    });

    test('저장 후 다시 불러오기', () async {
      c.renamePlayer(0, 'A');
      c.addPoint(Side.left);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      final c2 = ScoreboardController();
      await c2.load();
      expect(c2.players[0].name, 'A');
      expect(c2.players[0].score, 1);
    });
  });
}
