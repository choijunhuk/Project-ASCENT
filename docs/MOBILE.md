# 모바일 출시 준비

Project ASCENT는 마우스 클릭 입력이 모바일 터치 입력과 같은 경로를 타도록 구성되어 있어,
초기 모바일 빌드는 **가로 화면 전용**으로 준비하는 것이 안전하다. 현재 저장, 전투,
맵, 상점, 이벤트 UI는 16:9 캔버스 기준으로 동작한다.

## 공통 조건

- Godot 4 내보내기 템플릿 설치
- `export_presets.cfg`에 `Android` 또는 `iOS` 프리셋 추가
- 실제 기기에서 새 게임, 맵 이동, 전투, 보상, 저장/이어하기를 직접 확인

Godot 공식 문서:

- Android export: https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html
- iOS export: https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_ios.html
- Export templates: https://docs.godotengine.org/en/stable/tutorials/export/exporting_projects.html

## Android

Godot 4 stable 문서 기준으로 Android SDK Platform 35, Build-Tools 35.0.1,
Command-line Tools 최신 버전, CMake 3.10.2.4988404, Android NDK r28b 계열을
설치한다. SDK 위치는 `ANDROID_HOME` 또는 `ANDROID_SDK_ROOT`로 노출한다.

```bash
export ANDROID_HOME="$HOME/Library/Android/sdk"
tools/build_mobile.sh android debug
```

릴리스 APK/AAB는 Godot Editor의 Android 프리셋에 keystore 정보를 설정한 뒤
`tools/build_mobile.sh android release`로 내보낸다.

## iOS

iOS 내보내기는 macOS와 Xcode가 필요하다. Godot의 iOS 프리셋으로 Xcode 프로젝트
zip을 만든 뒤 Xcode에서 signing/team 설정, 실제 기기 실행, App Store Connect
업로드를 진행한다.

```bash
tools/build_mobile.sh ios debug
```

## 출시 전 체크리스트

- 가로 화면 고정 또는 세로 화면 별도 레이아웃 결정
- 모든 주요 버튼 터치 영역 44px 이상 유지
- 전투 하단 HUD가 노치/홈 인디케이터 영역과 겹치지 않는지 확인
- 저사양 Android에서 10분 이상 전투/맵 전환 반복
- 저장 파일 업그레이드와 이어하기 경로 확인
- Android back 버튼, iOS 앱 전환 후 복귀 동작 확인
