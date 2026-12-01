import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// 점수 음성 출력 (한국어 TTS).
class VoiceService {
  final FlutterTts _tts = FlutterTts();
  bool _ready = false;

  Future<void> init() async {
    try {
      await _tts.setLanguage('ko-KR');
      await _tts.setSpeechRate(0.5);
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        await _tts.setSharedInstance(true);
        // 무음 스위치가 켜져 있어도 소리가 나도록 playback 카테고리 사용
        await _tts.setIosAudioCategory(
          IosTextToSpeechAudioCategory.playback,
          [
            IosTextToSpeechAudioCategoryOptions.mixWithOthers,
            IosTextToSpeechAudioCategoryOptions.duckOthers,
          ],
        );
      }
      _ready = true;
    } catch (e) {
      debugPrint('TTS 초기화 실패: $e');
    }
  }

  /// 이전 안내를 끊고 새 문장을 읽는다 (빠른 연속 득점 대응).
  Future<void> say(String text) async {
    if (!_ready) return;
    try {
      await _tts.stop();
      await _tts.speak(text);
    } catch (e) {
      debugPrint('TTS 출력 실패: $e');
    }
  }
}
