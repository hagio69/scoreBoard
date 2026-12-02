import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/side.dart';
import '../services/tilt_score_detector.dart';
import '../state/scoreboard_controller.dart';
import '../widgets/center_controls.dart';
import '../widgets/name_edit_dialog.dart';
import '../widgets/score_panel.dart';
import 'settings_screen.dart';

class ScoreboardScreen extends StatefulWidget {
  const ScoreboardScreen({
    super.key,
    required this.controller,
    this.enableMotion = true,
  });

  final ScoreboardController controller;

  /// 테스트 환경처럼 센서가 없는 곳에서는 false.
  final bool enableMotion;

  @override
  State<ScoreboardScreen> createState() => _ScoreboardScreenState();
}

class _ScoreboardScreenState extends State<ScoreboardScreen> {
  TiltScoreDetector? _tilt;

  ScoreboardController get c => widget.controller;

  @override
  void initState() {
    super.initState();
    if (widget.enableMotion) {
      _tilt = TiltScoreDetector(onTilt: _onTilt)..start();
    }
    c.courtChangeEvents.addListener(_onCourtChange);
  }

  @override
  void dispose() {
    c.courtChangeEvents.removeListener(_onCourtChange);
    _tilt?.stop();
    super.dispose();
  }

  /// 자동 코트 전환 알림.
  void _onCourtChange() {
    if (!mounted) return;
    HapticFeedback.heavyImpact();
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.swap_horiz_rounded, color: Colors.white),
            SizedBox(width: 10),
            Text('코트 체인지! 좌우가 바뀌었어요',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          ],
        ),
        behavior: SnackBarBehavior.floating,
        width: 380,
        duration: const Duration(seconds: 3),
        action: SnackBarAction(label: '되돌리기', onPressed: c.undo),
      ),
    );
  }

  void _onTilt(Side side) {
    if (!mounted || !c.settings.motionEnabled) return;
    // 설정 화면·대화상자가 위에 떠 있으면 무시
    if (ModalRoute.of(context)?.isCurrent != true) return;
    HapticFeedback.mediumImpact();
    c.addPoint(side);
  }

  Future<void> _editName(int index) async {
    final result = await showDialog<String>(
      context: context,
      builder: (_) => NameEditDialog(controller: c, playerIndex: index),
    );
    if (result != null) c.renamePlayer(index, result);
  }

  void _resetWithUndo(VoidCallback reset, String message) {
    reset();
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        width: 340,
        duration: const Duration(seconds: 3),
        action: SnackBarAction(label: '되돌리기', onPressed: c.undo),
      ),
    );
  }

  Future<void> _openSettings() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => SettingsScreen(controller: c)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final t = c.theme;
        return Scaffold(
          backgroundColor: t.background,
          body: LayoutBuilder(
            builder: (context, box) {
              final pad = MediaQuery.paddingOf(context);

              // 가운데 위: 타이머(40) + 세트 원(30) → 이 높이까지가 이름 띠
              final topBand = pad.top + 92;
              // 가운데 위 컨트롤 폭의 절반 + 여유 (이름이 피해야 할 폭)
              const innerTop = 96.0;
              // 가운데 아래 버튼 패널 폭(96)의 절반 + 여유 (점수가 피해야 할 폭)
              const innerBottom = 58.0;
              final nameFontSize =
                  (box.maxHeight * 0.075).clamp(18.0, 34.0).toDouble();

              ScorePanel panel(Side side) => ScorePanel(
                    key: ValueKey('panel-${side.name}'),
                    side: side,
                    controller: c,
                    onEditName: _editName,
                    outerPad: side == Side.left ? pad.left : pad.right,
                    bottomPad: pad.bottom,
                    topBand: topBand,
                    innerTop: innerTop,
                    innerBottom: innerBottom,
                    nameFontSize: nameFontSize,
                  );

              return Stack(
                children: [
                  Row(
                    children: [
                      Expanded(child: panel(Side.left)),
                      Expanded(child: panel(Side.right)),
                    ],
                  ),
                  // 중앙 상단: 진행 시간 + 세트 점수
                  Positioned(
                    top: pad.top + 8,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: TopCenterInfo(
                        controller: c,
                        onResetTimer: () =>
                            _resetWithUndo(c.resetTimer, '진행 시간을 초기화했어요'),
                      ),
                    ),
                  ),
                  // 중앙 하단: 버튼 패널
                  Positioned(
                    bottom: pad.bottom + 8,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: BottomControls(
                        controller: c,
                        onResetScores: () =>
                            _resetWithUndo(c.resetScores, '점수를 초기화했어요'),
                        onResetSets: () =>
                            _resetWithUndo(c.resetSets, '세트를 초기화했어요'),
                        onOpenSettings: _openSettings,
                      ),
                    ),
                  ),
                  // 게임 종료 카드
                  if (c.gameWinner != null)
                    Center(child: GameOverCard(controller: c)),
                ],
              );
            },
          ),
        );
      },
    );
  }
}
