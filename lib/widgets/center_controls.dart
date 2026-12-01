import 'dart:async';

import 'package:flutter/material.dart';

import '../models/side.dart';
import '../models/theme_preset.dart';
import '../state/scoreboard_controller.dart';

/// 중앙 상단: [⏸/▶] 진행 시간 [↻]  +  아래 세트 점수 상자 두 개.
class TopCenterInfo extends StatelessWidget {
  const TopCenterInfo({
    super.key,
    required this.controller,
    required this.onResetTimer,
  });

  final ScoreboardController controller;
  final VoidCallback onResetTimer;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final t = c.theme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ElapsedTimerChip(controller: c, onReset: onResetTimer),
        const SizedBox(height: 6),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _SetBox(
              key: const ValueKey('set-left'),
              value: c.playerAt(Side.left).sets,
              color: c.colorOf(c.indexOf(Side.left)),
              theme: t,
            ),
            const SizedBox(width: 6),
            _SetBox(
              key: const ValueKey('set-right'),
              value: c.playerAt(Side.right).sets,
              color: c.colorOf(c.indexOf(Side.right)),
              theme: t,
            ),
          ],
        ),
        if (c.isDeuce && c.gameWinner == null) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
            decoration: BoxDecoration(
              color: Colors.amber,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Text(
              'DEUCE',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                letterSpacing: 2,
                fontSize: 13,
                color: Colors.black,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _SetBox extends StatelessWidget {
  const _SetBox({
    super.key,
    required this.value,
    required this.color,
    required this.theme,
  });

  final int value;
  final Color color;
  final ThemePreset theme;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 34),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: theme.chrome,
        borderRadius: BorderRadius.circular(6),
        boxShadow: _shadow,
      ),
      child: Text(
        '$value',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 22,
          height: 1.2,
          fontWeight: FontWeight.w800,
          color: _readable(color, theme.chrome),
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

/// 진행 시간 알약: [⏸/▶] 00:21:08 [↻]
class ElapsedTimerChip extends StatefulWidget {
  const ElapsedTimerChip({
    super.key,
    required this.controller,
    required this.onReset,
  });

  final ScoreboardController controller;
  final VoidCallback onReset;

  @override
  State<ElapsedTimerChip> createState() => _ElapsedTimerChipState();
}

class _ElapsedTimerChipState extends State<ElapsedTimerChip> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && widget.controller.timerRunning) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  static String format(Duration d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.inHours)}:${two(d.inMinutes.remainder(60))}:'
        '${two(d.inSeconds.remainder(60))}';
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final t = c.theme;
    final running = c.timerRunning;
    final fg = t.chromeIcon;

    return Container(
      height: 40,
      decoration: BoxDecoration(
        color: t.chrome,
        borderRadius: BorderRadius.circular(10),
        boxShadow: _shadow,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _SmallIconButton(
            tooltip: running ? '일시정지' : '시작',
            icon: running ? Icons.pause_rounded : Icons.play_arrow_rounded,
            color: fg,
            onPressed: c.toggleTimer,
          ),
          Text(
            format(c.elapsed),
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: running ? fg : fg.withValues(alpha: 0.55),
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          _SmallIconButton(
            tooltip: '진행 시간 초기화',
            icon: Icons.refresh_rounded,
            color: fg,
            onPressed: widget.onReset,
          ),
        ],
      ),
    );
  }
}

/// 중앙 하단 버튼 패널 (3 × 2)
///  🔊 음성   ⇄ 좌우 교환   ↶ 실행 취소
///  0 점수 초기화   세트 초기화   ⚙ 설정
class BottomControls extends StatelessWidget {
  const BottomControls({
    super.key,
    required this.controller,
    required this.onResetScores,
    required this.onResetSets,
    required this.onOpenSettings,
  });

  final ScoreboardController controller;
  final VoidCallback onResetScores;
  final VoidCallback onResetSets;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final t = c.theme;
    final fg = t.chromeIcon;

    Widget btn(String tip, IconData icon, VoidCallback? onTap,
            {Color? color}) =>
        _SmallIconButton(
          tooltip: tip,
          icon: icon,
          color: color ?? fg,
          onPressed: onTap,
          size: 44,
        );

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: t.chrome,
        borderRadius: BorderRadius.circular(12),
        boxShadow: _shadow,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              btn(
                c.voiceEnabled ? '음성 출력 끄기' : '음성 출력 켜기',
                c.voiceEnabled
                    ? Icons.volume_up_rounded
                    : Icons.volume_off_rounded,
                () => c.setVoiceEnabled(!c.voiceEnabled),
                color: c.voiceEnabled ? _readable(t.player1, t.chrome) : null,
              ),
              btn('좌우 교환', Icons.swap_horiz_rounded, c.swapSides),
              btn('실행 취소', Icons.undo_rounded, c.canUndo ? c.undo : null),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              btn('점수 초기화', Icons.exposure_zero_rounded, onResetScores),
              btn('세트 초기화', Icons.layers_clear_rounded, onResetSets),
              btn('환경 설정', Icons.settings_rounded, onOpenSettings),
            ],
          ),
        ],
      ),
    );
  }
}

class _SmallIconButton extends StatelessWidget {
  const _SmallIconButton({
    required this.tooltip,
    required this.icon,
    required this.color,
    required this.onPressed,
    this.size = 40,
  });

  final String tooltip;
  final IconData icon;
  final Color color;
  final VoidCallback? onPressed;
  final double size;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      padding: EdgeInsets.zero,
      constraints: BoxConstraints.tightFor(width: size, height: size),
      iconSize: 22,
      color: color,
      disabledColor: color.withValues(alpha: 0.3),
      icon: Icon(icon),
      onPressed: onPressed,
    );
  }
}

/// 게임 종료 카드.
class GameOverCard extends StatelessWidget {
  const GameOverCard({super.key, required this.controller});

  final ScoreboardController controller;

  @override
  Widget build(BuildContext context) {
    final w = controller.gameWinner;
    if (w == null) return const SizedBox.shrink();
    final t = controller.theme;
    final left = controller.playerAt(Side.left);
    final right = controller.playerAt(Side.right);
    final color = controller.colorOf(w);

    return Container(
      width: 300,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
      decoration: BoxDecoration(
        color: t.panel,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color, width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.emoji_events_rounded, color: color, size: 34),
          const SizedBox(height: 6),
          Text(
            '${controller.players[w].name} 승리!',
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 22, fontWeight: FontWeight.w700, color: t.text),
          ),
          const SizedBox(height: 4),
          Text(
            '세트  ${left.sets} : ${right.sets}',
            style: TextStyle(fontSize: 15, color: t.subText),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: controller.undoGameEnd,
                  child: Text('되돌리기', style: TextStyle(color: t.subText)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: color,
                    foregroundColor: controller.theme.onPlayer,
                  ),
                  onPressed: controller.nextGame,
                  child: const Text('다음 게임'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

const List<BoxShadow> _shadow = [
  BoxShadow(color: Color(0x33000000), blurRadius: 8, offset: Offset(0, 2)),
];

/// 배경 위에서 너무 흐린 플레이어 색(파스텔 등)은 진하게 보정.
Color _readable(Color color, Color background) {
  final diff = (color.computeLuminance() - background.computeLuminance()).abs();
  if (diff >= 0.25) return color;
  final hsl = HSLColor.fromColor(color);
  final dark = background.computeLuminance() > 0.5;
  return hsl
      .withLightness(dark ? 0.3 : 0.75)
      .withSaturation((hsl.saturation + 0.2).clamp(0.0, 1.0).toDouble())
      .toColor();
}
