import 'dart:async';

import 'package:sensors_plus/sensors_plus.dart';

import '../models/side.dart';

/// 휴대폰을 빠르게 회전시켜 한쪽을 아래로 내리는 동작을 감지한다.
///
/// 동작 원리
/// - 세워서 든 상태(가로 화면): 화면에 수직인 축(z)의 회전 방향으로 판단.
///   z축 반시계 회전(+) = 화면 왼쪽이 내려감.
/// - 바닥에 눕힌 상태: 화면 세로 방향 축의 회전으로 판단.
///   가로 화면에서 화면 세로축은 기기 x축이며, 가로 방향(왼쪽/오른쪽 눕힘)에 따라
///   부호가 바뀌므로 가속도계로 마지막으로 세워졌던 방향을 기억해 보정한다.
/// - 두 자세 사이 각도에서는 중력 방향(가속도계)에 따라 두 값을 섞어 쓴다.
/// - 원위치로 돌아오는 반대 방향 회전이 다시 감지되지 않도록 쿨다운을 둔다.
class TiltScoreDetector {
  TiltScoreDetector({
    required this.onTilt,
    this.threshold = 5.0,
    this.cooldown = const Duration(milliseconds: 900),
  });

  /// 아래로 내려간 쪽.
  final void Function(Side side) onTilt;

  /// 회전 속도 임계값 (rad/s). 5 rad/s ≈ 초당 290°의 빠른 손목 회전.
  final double threshold;

  final Duration cooldown;

  StreamSubscription<AccelerometerEvent>? _accSub;
  StreamSubscription<GyroscopeEvent>? _gyroSub;

  // 저역통과 필터를 거친 중력 성분
  double _gx = 0;
  double _gz = 9.81;

  /// +1: 기기 윗부분이 화면 왼쪽에 있는 가로 방향, -1: 반대.
  int _orientationSign = 1;

  DateTime _lastFire = DateTime.fromMillisecondsSinceEpoch(0);

  bool get isRunning => _gyroSub != null;

  void start() {
    stop();
    _accSub = accelerometerEventStream(
      samplingPeriod: SensorInterval.gameInterval,
    ).listen(_onAccel, onError: (Object _) {}, cancelOnError: false);
    _gyroSub = gyroscopeEventStream(
      samplingPeriod: SensorInterval.gameInterval,
    ).listen(_onGyro, onError: (Object _) {}, cancelOnError: false);
  }

  void stop() {
    _accSub?.cancel();
    _gyroSub?.cancel();
    _accSub = null;
    _gyroSub = null;
  }

  void _onAccel(AccelerometerEvent e) {
    const a = 0.15;
    _gx = _gx * (1 - a) + e.x * a;
    _gz = _gz * (1 - a) + e.z * a;
    // 세워져 있을 때만 가로 방향(왼쪽/오른쪽) 판정
    if (_gx.abs() > 6) _orientationSign = _gx > 0 ? 1 : -1;
  }

  void _onGyro(GyroscopeEvent e) {
    final now = DateTime.now();
    if (now.difference(_lastFire) < cooldown) return;

    // 0 = 세워짐, 1 = 바닥에 눕힘
    final flatness = (_gz.abs() / 9.81).clamp(0.0, 1.0).toDouble();
    final uprightLeftDown = e.z;
    final flatLeftDown = -_orientationSign * e.x;
    final leftDown =
        (1 - flatness) * uprightLeftDown + flatness * flatLeftDown;

    if (leftDown.abs() < threshold) return;
    _lastFire = now;
    onTilt(leftDown > 0 ? Side.left : Side.right);
  }
}
