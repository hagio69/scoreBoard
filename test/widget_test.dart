import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scoreboard/main.dart';
import 'package:scoreboard/state/scoreboard_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('더블 탭 +1, 드래그 -1, 기본 이름 표시', (tester) async {
    tester.view.physicalSize = const Size(2400, 1080);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({});
    final c = ScoreboardController();
    await tester.pumpWidget(ScoreBoardApp(controller: c, enableMotion: false));

    expect(find.text('Player1'), findsOneWidget);
    expect(find.text('Player2'), findsOneWidget);

    final left = find.byKey(const ValueKey('panel-left'));
    // 패널 위쪽 1/3 지점 (중앙 버튼 피해서)
    final pos = tester.getTopLeft(left) + const Offset(60, 150);

    await tester.tapAt(pos);
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tapAt(pos);
    await tester.pump(const Duration(milliseconds: 400));
    expect(c.players[0].score, 1);

    // 한 번만 탭하면 증가하지 않음
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tapAt(pos);
    await tester.pump(const Duration(milliseconds: 600));
    expect(c.players[0].score, 1);

    // 오른쪽 더블 탭
    final right = find.byKey(const ValueKey('panel-right'));
    final rpos = tester.getCenter(right) + const Offset(40, 40);
    await tester.tapAt(rpos);
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tapAt(rpos);
    await tester.pump(const Duration(milliseconds: 400));
    expect(c.players[1].score, 1);

    await tester.dragFrom(pos, const Offset(0, 120));
    await tester.pump(const Duration(milliseconds: 400));
    expect(c.players[0].score, 0);

    // 타이머 정리
    await tester.pumpWidget(const SizedBox());
  });
}
