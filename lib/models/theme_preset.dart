import 'package:flutter/material.dart';

/// 색상 테마 프리셋.
///
/// 스코어 화면: 좌우 반쪽을 [player1]/[player2]로 채우고 글자는 [onPlayer].
/// 가운데 컨트롤(타이머·세트·버튼 패널)은 [chrome] 바탕에 [chromeIcon].
/// 설정 화면은 [background]/[panel]/[text]/[subText] 사용.
class ThemePreset {
  final String id;
  final String name;
  final Brightness brightness;
  final Color player1;
  final Color player2;
  final Color onPlayer;
  final Color chrome;
  final Color chromeIcon;
  final Color background;
  final Color panel;
  final Color text;
  final Color subText;

  const ThemePreset({
    required this.id,
    required this.name,
    required this.brightness,
    required this.player1,
    required this.player2,
    required this.onPlayer,
    required this.chrome,
    required this.chromeIcon,
    required this.background,
    required this.panel,
    required this.text,
    required this.subText,
  });

  static const List<ThemePreset> all = [
    ThemePreset(
      id: 'classic',
      name: '클래식',
      brightness: Brightness.light,
      player1: Color(0xFF5BA8F0),
      player2: Color(0xFFF2766B),
      onPlayer: Colors.white,
      chrome: Colors.white,
      chromeIcon: Color(0xFF37474F),
      background: Color(0xFFF4F5F7),
      panel: Colors.white,
      text: Color(0xFF1F2933),
      subText: Color(0xFF6B7280),
    ),
    ThemePreset(
      id: 'dark',
      name: '다크',
      brightness: Brightness.dark,
      player1: Color(0xFF1F3B63),
      player2: Color(0xFF5E2330),
      onPlayer: Color(0xFFF5F7FA),
      chrome: Color(0xFF1C2029),
      chromeIcon: Color(0xFFE4E7EC),
      background: Color(0xFF0E1116),
      panel: Color(0xFF1A1F27),
      text: Color(0xFFF5F7FA),
      subText: Color(0xFF8A93A3),
    ),
    ThemePreset(
      id: 'neon',
      name: '네온',
      brightness: Brightness.dark,
      player1: Color(0xFF00B8A0),
      player2: Color(0xFFD9418C),
      onPlayer: Colors.white,
      chrome: Color(0xFF15151F),
      chromeIcon: Colors.white,
      background: Color(0xFF07070C),
      panel: Color(0xFF15151F),
      text: Colors.white,
      subText: Color(0xFF8A8AA8),
    ),
    ThemePreset(
      id: 'court',
      name: '코트',
      brightness: Brightness.light,
      player1: Color(0xFF2E7D5B),
      player2: Color(0xFFE09A2D),
      onPlayer: Colors.white,
      chrome: Colors.white,
      chromeIcon: Color(0xFF263238),
      background: Color(0xFFF2F5F1),
      panel: Colors.white,
      text: Color(0xFF1B2A22),
      subText: Color(0xFF66766C),
    ),
    ThemePreset(
      id: 'pastel',
      name: '파스텔',
      brightness: Brightness.light,
      player1: Color(0xFFA9C9EC),
      player2: Color(0xFFF5B7C3),
      onPlayer: Color(0xFF2D2D3A),
      chrome: Colors.white,
      chromeIcon: Color(0xFF2D2D3A),
      background: Color(0xFFF7F5FA),
      panel: Colors.white,
      text: Color(0xFF2D2D3A),
      subText: Color(0xFF77738A),
    ),
  ];

  static ThemePreset byId(String id) =>
      all.firstWhere((t) => t.id == id, orElse: () => all.first);

  ThemeData toThemeData() {
    final scheme = ColorScheme.fromSeed(
      seedColor: player1,
      brightness: brightness,
    ).copyWith(surface: panel, onSurface: text);
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: text,
        elevation: 0,
      ),
    );
  }
}
