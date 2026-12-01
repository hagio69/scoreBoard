import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'screens/scoreboard_screen.dart';
import 'services/voice_service.dart';
import 'state/scoreboard_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 스코어보드는 가로 화면 고정
  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  // 상태바·내비게이션바 숨김 (스와이프하면 잠시 나타남)
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

  final voice = VoiceService();
  unawaited(voice.init());

  final controller = ScoreboardController(announcer: voice.say);
  await controller.load();

  // 경기 중 화면 꺼짐 방지
  try {
    await WakelockPlus.enable();
  } catch (_) {
    // 지원하지 않는 기기에서는 무시
  }

  runApp(ScoreBoardApp(controller: controller));
}

class ScoreBoardApp extends StatelessWidget {
  const ScoreBoardApp({
    super.key,
    required this.controller,
    this.enableMotion = true,
  });

  final ScoreboardController controller;
  final bool enableMotion;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, child) => MaterialApp(
        title: 'ScoreBoard',
        debugShowCheckedModeBanner: false,
        theme: controller.theme.toThemeData(),
        home: child,
      ),
      child: ScoreboardScreen(
        controller: controller,
        enableMotion: enableMotion,
      ),
    );
  }
}
