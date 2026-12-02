#!/usr/bin/env bash
# android/ios 폴더가 없으면 생성하고, 앱에 필요한 플랫폼 설정을 적용한다.
# 로컬(맥/리눅스/Git Bash)과 GitHub Actions 모두에서 사용.
set -euo pipefail
cd "$(dirname "$0")/.."

if [ ! -d android ] || [ ! -d ios ]; then
  # 기존 lib/, test/, pubspec.yaml 은 덮어쓰지 않는다
  flutter create --platforms=android,ios --project-name scoreboard --org com.hagio .
fi

MANIFEST=android/app/src/main/AndroidManifest.xml

# 1) Android 11+ 에서 TTS 엔진을 찾을 수 있도록 <queries> 에 TTS_SERVICE 추가 (flutter_tts 요구사항)
if ! grep -q "android.intent.action.TTS_SERVICE" "$MANIFEST"; then
  python3 - "$MANIFEST" <<'PY'
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
tts = ('        <intent>\n'
       '            <action android:name="android.intent.action.TTS_SERVICE" />\n'
       '        </intent>\n')
if "<queries>" in s:
    s = s.replace("<queries>\n", "<queries>\n" + tts, 1)
else:
    s = s.replace("</manifest>", "    <queries>\n" + tts + "    </queries>\n</manifest>", 1)
open(p, "w", encoding="utf-8").write(s)
PY
fi

# 2) 앱 이름 표시: ScoreBoard
python3 - "$MANIFEST" <<'PY'
import re, sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
s = re.sub(r'android:label="[^"]*"', 'android:label="ScoreBoard"', s, count=1)
open(p, "w", encoding="utf-8").write(s)
PY

PLIST=ios/Runner/Info.plist
if [ -f "$PLIST" ]; then
  python3 - "$PLIST" <<'PY'
import re, sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
s = re.sub(r'(<key>CFBundleDisplayName</key>\s*<string>)[^<]*(</string>)', r'\1ScoreBoard\2', s, count=1)
open(p, "w", encoding="utf-8").write(s)
PY
fi

# 3) 앱 아이콘(점수판 그림) 생성 → android/ios 아이콘 파일 교체
flutter pub get
dart run flutter_launcher_icons

echo "플랫폼 설정 완료"
