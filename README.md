# ScoreBoard

iOS/Android용 로컬 스코어보드 앱 (Flutter, Null-safety).

## 화면 구성 (가로 고정)

```
┌───────────────────────────┬───────────────────────────┐
│     Player1 ✎       [⏸ 00:21:08 ↻]       Player2 ✎     │
│                    [●○○ | ○○○]  ← 세트                │
│ ┌───────────────────┐     │     ┌───────────────────┐ │
│ │                   │     │     │                   │ │
│ │         3         │     │     │         0         │ │
│ │                   │  [🔊 ⇄]   │                   │ │
│ │                   │  [↶ ⚙]    │                   │ │
│ └───────────────────┘  [0 SET]  └───────────────────┘ │
└───────────────────────────┴───────────────────────────┘
  점수는 가운데 버튼 패널만 피해서 남은 공간을 꽉 채웁니다.
```

| 조작 | 동작 |
|---|---|
| 좌/우 영역 **더블 탭** | 해당 플레이어 +1 |
| 좌/우 영역 **터치한 채 끌기**(48px 이상) | 해당 플레이어 -1 |
| 휴대폰을 **빠르게 돌려 한쪽을 아래로** | 내려간 쪽 +1 |
| 이름 또는 옆의 ✎ 탭 | 이름 변경 |
| 타이머 ⏸/▶ · ↻ | 일시정지·재개 · 초기화. **게임(세트)이 끝나면 자동 정지**, 정지 중이어도 득점하면 다시 작동 |
| 세트 원 ●○○ | 채워진 원 개수 = 이긴 세트 수. **탭하면 +1** (0→1→2→3→0 순환) |
| 하단 패널 | 🔊 음성 · ⇄ 좌우 교환 · ↶ 실행 취소 · ⚙ 설정 · 0 점수 초기화 · SET 세트 초기화 |

- 실행 취소(↶)로 득점·감점·초기화를 최근 것부터 되돌릴 수 있습니다. 초기화 직후 알림의 **되돌리기**도 같은 기능입니다.
- 게임이 끝나면 승리 카드가 뜨고 세트가 +1 됩니다. 실수였다면 **되돌리기**(또는 승자 쪽을 끌어서 -1)로 취소됩니다.
- 점수·세트·이름·설정은 자동 저장되어 앱을 다시 켜도 유지됩니다.
- 경기 중 화면이 꺼지지 않습니다.

## 자동 코트 전환 (설정 → 경기 규칙)

켜 두면 한 게임에서 어느 한쪽이 **승리 점수의 절반을 넘는 첫 점수**(25점 → 13점, 21점 → 11점)에
도달하는 순간 좌우가 자동으로 바뀌고 "코트 체인지"라고 음성 안내합니다.
- 한 게임에 한 번만 전환되고, 다음 게임에서 다시 적용됩니다.
- 음성 출력 버튼이 꺼져 있어도 "코트 체인지"는 안내합니다.
- 실행 취소(↶)나 알림의 '되돌리기'를 누르면 점수와 좌우가 함께 원래대로 돌아갑니다.

## 승리 규칙

- **듀스 OFF**: 승리 점수에 먼저 도달하면 승리.
- **듀스 ON**: 승리 점수에 도달해도 점수 차가 1점이면 계속 진행.
  2점 차가 되거나 **최대 점수**에 먼저 도달하면 승리.
  예) 21점 / 최대 30점 → 20:20 듀스, 22:20 승리, 29:29 이후 30점 선취 승리.
- 점수 범위는 0~31 (승리 점수·최대 점수도 31 이하).

## 폴더 구조

```
lib/
  main.dart                      앱 시작, 가로 고정, 화면 꺼짐 방지
  models/
    game_rules.dart              승패·듀스 판정 (순수 로직)
    game_settings.dart           설정 모델
    theme_preset.dart            색상 테마 5종 (클래식·다크·네온·코트·파스텔)
    side.dart                    좌/우
  state/scoreboard_controller.dart  상태 관리 + 저장
  services/
    voice_service.dart           한국어 TTS
    tilt_score_detector.dart     기울여 득점 (자이로+가속도)
  screens/
    scoreboard_screen.dart       메인 화면
    settings_screen.dart         환경설정
  widgets/
    score_panel.dart             좌/우 점수 영역 + 제스처
    center_controls.dart         타이머·세트 원, 하단 버튼 패널, 승리 카드
    name_edit_dialog.dart        이름 변경 대화상자
test/                            규칙·컨트롤러·위젯 테스트
assets/icon/                     앱 아이콘(점수판 그림) 원본
tool/setup_platforms.sh          android/ios 폴더 생성 + 플랫폼 설정 + 앱 아이콘 적용
.github/workflows/build-apk.yml  GitHub Actions APK 빌드
```

## 실행 방법

### GitHub Actions로 APK 빌드
1. 이 폴더를 GitHub 저장소에 push (main 브랜치).
2. Actions → **Build APK** 실행 (push 시 자동 실행).
3. 분석·테스트·빌드가 끝나면 Artifacts의 `ScoreBoard-apk`에서 APK 다운로드.

### 로컬에서 실행
```bash
bash tool/setup_platforms.sh   # android/, ios/ 폴더 생성 + 설정 (최초 1회)
flutter pub get
flutter test
flutter run
```
> Windows에서는 Git Bash로 스크립트를 실행하거나, `flutter create --platforms=android,ios --project-name scoreboard .` 후
> `android/app/src/main/AndroidManifest.xml`의 `<queries>` 안에
> `<intent><action android:name="android.intent.action.TTS_SERVICE" /></intent>`를 직접 추가하세요.

### iOS
`bash tool/setup_platforms.sh` 후 `cd ios && pod install`, Xcode에서 서명 팀을 지정하고 실행합니다.
iPad에서 가로 고정이 되게 하려면 Xcode의 *Requires full screen*을 체크하세요.

## 기울여 득점 동작 방식
- 세워서 들고 있을 때: 화면에 수직인 축의 회전 방향으로 판단.
- 바닥에 눕혀 두었을 때: 화면 세로축 회전 방향으로 판단 (가로 방향 좌/우는 가속도계로 자동 보정).
- 회전 속도 약 290°/s 이상에서만 반응하고, 0.9초 쿨다운으로 원위치 동작은 무시합니다.
- 민감도는 `TiltScoreDetector`의 `threshold`(기본 5.0 rad/s)로 조절합니다. 설정에서 기능을 끌 수 있습니다.
