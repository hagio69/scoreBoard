import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/side.dart';
import '../state/scoreboard_controller.dart';

/// 화면 절반을 색으로 채운 한 플레이어의 점수 영역.
///
/// - 더블 탭: 점수 +1
/// - 터치한 채 드래그: 점수 -1
/// - 이름 또는 옆의 연필 아이콘 탭: 이름 변경
///
/// 배치
/// ┌────────────────────────────┐
/// │      Player1 ✎      (상단 띠: 가운데 타이머 피함)
/// │ ┌──────────────────────┐   │
/// │ │                      │   │ ← 점수 영역: 가운데 하단 버튼 패널만 피하고
/// │ │          3           │   │   나머지 공간을 꽉 채운다
/// │ └──────────────────────┘   │
/// └────────────────────────────┘
class ScorePanel extends StatelessWidget {
  const ScorePanel({
    super.key,
    required this.side,
    required this.controller,
    required this.onEditName,
    required this.topBand,
    required this.innerTop,
    required this.innerBottom,
    required this.nameFontSize,
    this.outerPad = 0,
    this.bottomPad = 0,
  });

  final Side side;
  final ScoreboardController controller;
  final void Function(int playerIndex) onEditName;

  /// 이름이 놓이는 상단 띠 높이 (가운데 타이머·세트 표시와 같은 높이).
  final double topBand;

  /// 상단 띠에서 화면 가운데 쪽으로 비워 둘 폭 (타이머 영역).
  final double innerTop;

  /// 점수 영역에서 화면 가운데 쪽으로 비워 둘 폭 (하단 버튼 패널).
  final double innerBottom;

  final double nameFontSize;

  /// 노치 등 시스템 영역을 피하기 위한 바깥쪽 여백.
  final double outerPad;
  final double bottomPad;

  @override
  Widget build(BuildContext context) {
    final t = controller.theme;
    final i = controller.indexOf(side);
    final p = controller.players[i];
    final isLeft = side == Side.left;
    final fg = t.onPlayer;
    const margin = 10.0;

    EdgeInsets horizontal(double inner) => EdgeInsets.only(
          left: isLeft ? outerPad + margin : inner,
          right: isLeft ? inner : outerPad + margin,
        );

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
            // 이름 + 연필 아이콘
            Positioned(
              top: 0,
              height: topBand,
              left: 0,
              right: 0,
              child: Padding(
                padding: horizontal(innerTop),
                child: Center(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onEditName(i),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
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
                        const SizedBox(width: 8),
                        Icon(Icons.edit_rounded,
                            size: nameFontSize * 0.8,
                            color: fg.withValues(alpha: 0.85)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // 점수: 남은 영역을 꽉 채움
            Positioned(
              top: topBand,
              bottom: bottomPad + 6,
              left: 0,
              right: 0,
              child: Padding(
                padding: horizontal(innerBottom),
                child: _BigScore(
                  score: p.score,
                  keyPrefix: 'score-$i',
                  color: fg,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 주어진 영역을 최대한 채우는 점수 숫자.
///
/// 보이지 않는 "88"로 상자 크기를 고정해 두고 FittedBox로 영역에 맞춘다.
/// → 0~31 어떤 점수든 글자 크기가 같고, 기기·폰트가 달라도 넘치지 않는다.
class _BigScore extends StatelessWidget {
  const _BigScore({
    required this.score,
    required this.keyPrefix,
    required this.color,
  });

  final int score;
  final String keyPrefix;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: 200,
      // 줄 높이를 숫자 높이에 가깝게 잘라 위아래 빈 공간을 없앤다
      height: 0.75,
      leadingDistribution: TextLeadingDistribution.even,
      fontWeight: FontWeight.w800,
      color: color,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return FittedBox(
      fit: BoxFit.contain,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Opacity(opacity: 0, child: Text('88', style: style)),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            transitionBuilder: (child, anim) => ScaleTransition(
              scale: Tween<double>(begin: 0.85, end: 1).animate(anim),
              child: FadeTransition(opacity: anim, child: child),
            ),
            child: Text(
              '$score',
              key: ValueKey('$keyPrefix-$score'),
              maxLines: 1,
              softWrap: false,
              style: style,
            ),
          ),
        ],
      ),
    );
  }
}

/// 더블 탭(+1)과 드래그(-1)를 처리하는 제스처 레이어.
///
/// GestureDetector의 제스처 경쟁(arena)을 거치지 않도록 포인터 이벤트를
/// 직접 해석한다. 그래서 다른 제스처와 엉키지 않고 더블 탭이 확실히 인식된다.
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
  /// 이 거리 이상 끌면 감소 (실수 방지).
  static const double _dragDistance = 48;

  /// 이 거리 안에서 손을 떼면 '탭'.
  static const double _tapSlop = 20;

  /// 두 번째 탭이 이 시간·거리 안이면 더블 탭.
  static const Duration _doubleTapTime = Duration(milliseconds: 400);
  static const double _doubleTapSlop = 100;

  int? _pointer;
  Offset _downPos = Offset.zero;
  bool _dragged = false;
  double _maxDistance = 0;

  Duration? _lastTapTime;
  Offset? _lastTapPos;

  void _onDown(PointerDownEvent e) {
    // 두 손가락 이상은 무시
    if (_pointer != null) return;
    _pointer = e.pointer;
    _downPos = e.position;
    _dragged = false;
    _maxDistance = 0;
  }

  void _onMove(PointerMoveEvent e) {
    if (e.pointer != _pointer) return;
    final d = (e.position - _downPos).distance;
    if (d > _maxDistance) _maxDistance = d;
    if (!_dragged && d >= _dragDistance) {
      _dragged = true;
      _lastTapTime = null;
      widget.onDragDecrease();
    }
  }

  void _onUp(PointerUpEvent e) {
    if (e.pointer != _pointer) return;
    _pointer = null;
    if (_dragged || _maxDistance > _tapSlop) return;

    final last = _lastTapTime;
    final lastPos = _lastTapPos;
    if (last != null &&
        lastPos != null &&
        e.timeStamp - last <= _doubleTapTime &&
        (e.position - lastPos).distance <= _doubleTapSlop) {
      _lastTapTime = null;
      _lastTapPos = null;
      widget.onDoubleTap();
    } else {
      _lastTapTime = e.timeStamp;
      _lastTapPos = e.position;
    }
  }

  void _onCancel(PointerCancelEvent e) {
    if (e.pointer == _pointer) _pointer = null;
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: _onDown,
      onPointerMove: _onMove,
      onPointerUp: _onUp,
      onPointerCancel: _onCancel,
      child: widget.child,
    );
  }
}
