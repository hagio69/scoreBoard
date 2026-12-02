import 'package:flutter/material.dart';

import '../models/game_settings.dart';
import '../models/theme_preset.dart';
import '../state/scoreboard_controller.dart';

/// 환경설정: 승리 점수 / 최대 점수 / 듀스 / 색상 테마 / 기울여 득점
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.controller});

  final ScoreboardController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final s = controller.settings;
        final t = controller.theme;

        void update(GameSettings v) => controller.updateSettings(v);

        return Scaffold(
          appBar: AppBar(title: const Text('환경 설정')),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
              children: [
                _SectionTitle('경기 규칙', t),
                _Card(
                  theme: t,
                  children: [
                    _NumberStepper(
                      label: '한 게임 승리 점수',
                      value: s.targetScore,
                      min: 1,
                      max: GameSettings.hardMax,
                      theme: t,
                      onChanged: (v) {
                        // 승리 점수를 올리면 최대 점수도 최소한 같이 올라간다
                        final max = v > s.maxScore ? v : s.maxScore;
                        update(s.copyWith(targetScore: v, maxScore: max));
                      },
                    ),
                    const Divider(height: 1),
                    _NumberStepper(
                      label: '최대 점수',
                      helper: s.deuce ? null : '듀스를 켜면 적용됩니다',
                      value: s.maxScore,
                      min: s.targetScore,
                      max: GameSettings.hardMax,
                      enabled: s.deuce,
                      theme: t,
                      onChanged: (v) => update(s.copyWith(maxScore: v)),
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                      title: const Text('듀스 진행'),
                      subtitle: Text(
                        '승리 점수에 도달해도 1점 차이면 계속 진행하고, '
                        '2점 차가 되거나 최대 점수에 먼저 도달하면 승리',
                        style: TextStyle(color: t.subText, fontSize: 12),
                      ),
                      value: s.deuce,
                      onChanged: (v) => update(s.copyWith(deuce: v)),
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                      title: const Text('자동 코트 전환'),
                      subtitle: Text(
                        '한 게임에서 한쪽이 ${s.courtChangeScore}점'
                        '(승리 점수 ${s.targetScore}점의 절반 초과)에 도달하면 '
                        '좌우를 바꾸고 "코트 체인지"라고 알려 줌',
                        style: TextStyle(color: t.subText, fontSize: 12),
                      ),
                      value: s.autoCourtChange,
                      onChanged: (v) =>
                          update(s.copyWith(autoCourtChange: v)),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 10, 8, 0),
                  child: Text(
                    _ruleSummary(s),
                    style: TextStyle(color: t.subText, fontSize: 13),
                  ),
                ),
                const SizedBox(height: 24),
                _SectionTitle('조작', t),
                _Card(
                  theme: t,
                  children: [
                    SwitchListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                      title: const Text('기울여서 득점'),
                      subtitle: Text(
                        '휴대폰을 빠르게 돌려 한쪽을 아래로 내리면 그쪽 점수 +1',
                        style: TextStyle(color: t.subText, fontSize: 12),
                      ),
                      value: s.motionEnabled,
                      onChanged: (v) => update(s.copyWith(motionEnabled: v)),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                _SectionTitle('색상 테마', t),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (final preset in ThemePreset.all)
                      _ThemeTile(
                        preset: preset,
                        selected: preset.id == s.themeId,
                        onTap: () => update(s.copyWith(themeId: preset.id)),
                      ),
                  ],
                ),
                const SizedBox(height: 24),
                _SectionTitle('사용법', t),
                _Card(
                  theme: t,
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        '• 화면 좌우 더블 탭: 점수 +1\n'
                        '• 화면을 터치한 채 끌기: 점수 -1\n'
                        '• 이름 또는 옆의 연필 아이콘 탭: 이름 변경\n'
                        '• 세트: 원이 채워진 개수 = 이긴 세트 수, 원을 탭하면 +1 (3 다음은 0)\n'
                        '• 타이머 ⏸/▶: 진행 시간 일시정지·재개, ↻: 초기화\n'
                        '• 하단 ⇄: 좌우 교환, ↶: 실행 취소, 0: 점수 초기화, SET: 세트 초기화',
                        style: TextStyle(color: t.text, height: 1.6),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  static String _ruleSummary(GameSettings s) {
    if (!s.deuce) return '${s.targetScore}점을 먼저 얻으면 승리합니다.';
    if (s.maxScore == s.targetScore) {
      return '${s.targetScore}점을 먼저 얻으면 승리합니다. (최대 점수 = 승리 점수라 듀스 없음)';
    }
    final d = s.targetScore - 1;
    return '${s.targetScore}점 선취 승리 · $d:$d부터 듀스 → '
        '2점 차 또는 ${s.maxScore}점 선취 시 승리';
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text, this.theme);

  final String text;
  final ThemePreset theme;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 10),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
          color: theme.subText,
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.theme, required this.children});

  final ThemePreset theme;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: theme.panel,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(children: children),
    );
  }
}

class _NumberStepper extends StatelessWidget {
  const _NumberStepper({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    required this.theme,
    this.helper,
    this.enabled = true,
  });

  final String label;
  final String? helper;
  final int value;
  final int min;
  final int max;
  final bool enabled;
  final ThemePreset theme;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final color = enabled ? theme.text : theme.subText;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(fontSize: 16, color: color)),
                if (helper != null)
                  Text(helper!,
                      style: TextStyle(fontSize: 12, color: theme.subText)),
              ],
            ),
          ),
          IconButton.filledTonal(
            icon: const Icon(Icons.remove),
            onPressed:
                enabled && value > min ? () => onChanged(value - 1) : null,
          ),
          SizedBox(
            width: 56,
            child: Text(
              '$value',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: color,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          IconButton.filledTonal(
            icon: const Icon(Icons.add),
            onPressed:
                enabled && value < max ? () => onChanged(value + 1) : null,
          ),
        ],
      ),
    );
  }
}

class _ThemeTile extends StatelessWidget {
  const _ThemeTile({
    required this.preset,
    required this.selected,
    required this.onTap,
  });

  final ThemePreset preset;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    Widget half(Color color, String digit) => Expanded(
          child: ColoredBox(
            color: color,
            child: Center(
              child: Text(
                digit,
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  color: preset.onPlayer,
                ),
              ),
            ),
          ),
        );

    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 140,
            height: 72,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected ? preset.chromeIcon : Colors.transparent,
                width: 3,
              ),
            ),
            child: Row(children: [half(preset.player1, '3'), half(preset.player2, '0')]),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (selected) ...[
                Icon(Icons.check_circle,
                    size: 16, color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 4),
              ],
              Text(preset.name,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: Theme.of(context).colorScheme.onSurface,
                  )),
            ],
          ),
        ],
      ),
    );
  }
}
