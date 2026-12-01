import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/side.dart';
import '../state/scoreboard_controller.dart';

/// 화면 절반을 색으로 채운 한 플레이어의 점수 영역.
///
/// - 더블 탭: 점수 +1
/// - 터치한 채 드래그: 점수 -1
/// - 이름 또는 모서리 연필 아이콘 탭: 이름 변경
class ScorePanel extends StatelessWidget {
  const ScorePanel({
    super.key,
    required this.side,
    required this.controller,
    required this.onEditName,
    required this.scoreMaxWidth,
    required this.nameMaxWidth,
    required this.nameFontSize,
    required this.topGap,
    required this.bottomGap,
    this.outerPad = 0,
  });

  final Side side;
  final ScoreboardController controller;
  final void Function(int playerIndex) onEditName;

  /// 중앙 컨트롤과 겹치지 않는 점수 최대 너비.
  final double scoreMaxWidth;
  final double nameMaxWidth;
  final double nameFontSize;
  final double topGap;
  final double bottomGap;

  /// 노치 등 시스템 영역을 피하기 위한 바깥쪽 여백.
  final double outerPad;

  @override
  Widget build(BuildContext context) {
    final t = controller.theme;
    final i = controller.indexOf(side);
    final p = controller.players[i];
    final isLeft = side == Side.left;
    final fg = t.onPlayer;

    return _PanelGestures(
      onDoubleTap: () {
        HapticFeedback.lightImpact();
        controller.addPoint(side);
      },
      onDragDecrease: () {
        HapticFeedback.selectionClick();
        controller.removePoint(side);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        color: controller.colorOf(i),
        child: Stack(
          children: [
            Padding(
              padding: EdgeInsets.only(
                left: isLeft ? outerPad : 0,
                right: isLeft ? 0 : outerPad,
              ),
              child: Column(
                children: [
                  SizedBox(height: topGap),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onEditName(i),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: nameMaxWidth),
                      child: Text(
                        p.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: nameFontSize,
                          fontWeight: FontWeight.w700,
                          color: fg,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, box) {
                        // 두 자리 숫자(예: 31)가 들어가는 최대 크기
                        final double size = math
                            .max(24.0,
                                math.min(box.maxHeight * 0.98, scoreMaxWidth / 1.15))
                            .toDouble();
                        return Center(
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 180),
                            transitionBuilder: (child, anim) => ScaleTransition(
                              scale: Tween<double>(begin: 0.85, end: 1)
                                  .animate(anim),
                              child: FadeTransition(opacity: anim, child: child),
                            ),
                            child: Text(
                              '${p.score}',
                              key: ValueKey('score-$i-${p.score}'),
                              maxLines: 1,
                              softWrap: false,
                              style: TextStyle(
                                fontSize: size,
                                height: 1.0,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -size * 0.03,
                                color: fg,
                                fontFeatures: const [
                                  FontFeature.tabularFigures()
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  SizedBox(height: bottomGap),
                ],
              ),
            ),
            // 모서리 연필(이름 편집) 아이콘
            Positioned(
              top: topGap - 34,
              left: isLeft ? outerPad + 4 : null,
              right: isLeft ? null : outerPad + 4,
              child: IconButton(
                tooltip: '이름 변경',
                icon: Icon(Icons.edit_rounded,
                    color: fg.withValues(alpha: 0.9), size: 22),
                onPressed: () => onEditName(i),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 더블 탭(+1)과 드래그(-1)를 함께 처리하는 제스처 레이어.
class _PanelGestures extends StatefulWidget {
  const _PanelGestures({
    required this.child,
    required this.onDoubleTap,
    required this.onDragDecrease,
  });

  final Widget child;
  final VoidCallback onDoubleTap;
  final VoidCallback onDragDecrease;

  @override
  State<_PanelGestures> createState() => _PanelGesturesState();
}

class _PanelGesturesState extends State<_PanelGestures> {
  /// 이 거리 이상 끌어야 감소로 인정 (실수 방지).
  static const double _minDragDistance = 48;
  Offset _dragDelta = Offset.zero;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onDoubleTap: widget.onDoubleTap,
      onPanStart: (_) => _dragDelta = Offset.zero,
      onPanUpdate: (d) => _dragDelta += d.delta,
      onPanEnd: (_) {
        if (_dragDelta.distance >= _minDragDistance) widget.onDragDecrease();
        _dragDelta = Offset.zero;
      },
      onPanCancel: () => _dragDelta = Offset.zero,
      child: widget.child,
    );
  }
}
