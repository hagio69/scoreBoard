import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/side.dart';
import '../services/tilt_score_detector.dart';
import '../state/scoreboard_controller.dart';
import '../widgets/center_controls.dart';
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
  }

  @override
  void dispose() {
    _tilt?.stop();
    super.dispose();
  }

  void _onTilt(Side side) {
    if (!mounted || !c.settings.motionEnabled) return;
    // 설정 화면·대화상자가 위에 떠 있으면 무시
    if (ModalRoute.of(context)?.isCurrent != true) return;
    HapticFeedback.mediumImpact();
    c.addPoint(side);
  }

  Future<void> _editName(int index) async {
    final edit = TextEditingController(text: c.players[index].name);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('플레이어 ${index + 1} 이름'),
        content: TextField(
          controller: edit,
          autofocus: true,
          maxLength: 16,
          textInputAction: TextInputAction.done,
          decoration: const InputDecoration(hintText: '이름 입력'),
          onSubmitted: (v) => Navigator.pop(ctx, v),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('취소')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, edit.text),
              child: const Text('저장')),
        ],
      ),
    );
    // 닫힘 애니메이션 중에도 TextField가 컨트롤러를 쓰므로 여기서 dispose하지 않는다.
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
              final halfW = box.maxWidth / 2;

              // 가운데 컨트롤(상단 타이머·하단 버튼 패널)이 각 반쪽 안쪽을
              // 차지하는 너비. 점수·이름이 이 영역과 겹치지 않게 한다.
              const innerReserve = 84.0;
              final topGap = pad.top + 44;
              final bottomGap = pad.bottom + 12;
              final nameFontSize =
                  (box.maxHeight * 0.075).clamp(16.0, 32.0).toDouble();

              ScorePanel panel(Side side) {
                final outer = side == Side.left ? pad.left : pad.right;
                final usable = halfW - outer;
                return ScorePanel(
                  key: ValueKey('panel-${side.name}'),
                  side: side,
                  controller: c,
                  onEditName: _editName,
                  outerPad: outer,
                  topGap: topGap,
                  bottomGap: bottomGap,
                  nameFontSize: nameFontSize,
                  // 반쪽 가운데 정렬이므로 양쪽에서 innerReserve만큼 비운다
                  scoreMaxWidth: math.max(60.0, usable - innerReserve * 2),
                  nameMaxWidth: math.max(60.0, usable - (innerReserve + 12) * 2),
                );
              }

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
