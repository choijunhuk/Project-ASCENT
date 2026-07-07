#!/usr/bin/env bash
# Project ASCENT — Android/iOS 모바일 내보내기 사전점검 + 실행.
#
# 사용법:
#   tools/build_mobile.sh android [debug|release]
#   tools/build_mobile.sh ios [debug|release]
set -euo pipefail

GODOT="${GODOT:-godot}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

PLATFORM="${1:-android}"
MODE="${2:-debug}"

if ! command -v "$GODOT" >/dev/null 2>&1; then
	echo "Godot 실행 파일을 찾을 수 없음: $GODOT" >&2
	echo "README의 Godot CLI 설치/연결 안내를 참고하거나 GODOT=godot4처럼 지정하세요." >&2
	exit 127
fi

case "$PLATFORM" in
	android) PRESET="Android"; OUT="dist/mobile/project-ascent-$MODE.apk";;
	ios) PRESET="iOS"; OUT="dist/mobile/ProjectASCENT-iOS-$MODE.zip";;
	*) echo "알 수 없는 플랫폼: $PLATFORM (android|ios)" >&2; exit 2;;
esac

case "$MODE" in
	debug|release) ;;
	*) echo "알 수 없는 모드: $MODE (debug|release)" >&2; exit 2;;
esac

missing=0

if ! grep -q "name=\"$PRESET\"" export_presets.cfg; then
	echo "모바일 내보내기 프리셋 없음: $PRESET" >&2
	echo "Godot Editor > Project > Export에서 $PRESET 프리셋을 추가하세요." >&2
	missing=1
fi

TEMPLATE_DIR="${GODOT_EXPORT_TEMPLATES_DIR:-}"
if [ -z "$TEMPLATE_DIR" ]; then
	case "$(uname -s)" in
		Darwin) TEMPLATE_DIR="$HOME/Library/Application Support/Godot/export_templates";;
		*) TEMPLATE_DIR="$HOME/.local/share/godot/export_templates";;
	esac
fi
if [ ! -d "$TEMPLATE_DIR" ] || [ -z "$(ls -A "$TEMPLATE_DIR" 2>/dev/null)" ]; then
	echo "Godot 내보내기 템플릿을 찾을 수 없음: $TEMPLATE_DIR" >&2
	echo "Godot Editor > Manage Export Templates에서 설치하세요." >&2
	missing=1
fi

if [ "$PLATFORM" = "android" ]; then
	SDK_ROOT="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}"
	if [ -z "$SDK_ROOT" ] || [ ! -d "$SDK_ROOT" ]; then
		echo "Android SDK 경로가 없음. ANDROID_HOME 또는 ANDROID_SDK_ROOT를 설정하세요." >&2
		missing=1
	fi
	if ! command -v sdkmanager >/dev/null 2>&1 && [ ! -x "$SDK_ROOT/cmdline-tools/latest/bin/sdkmanager" ]; then
		echo "sdkmanager를 찾을 수 없음. Android Command-line Tools를 설치하세요." >&2
		missing=1
	fi
else
	if [ "$(uname -s)" != "Darwin" ]; then
		echo "iOS 내보내기는 macOS에서만 지원됩니다." >&2
		missing=1
	fi
	if ! command -v xcodebuild >/dev/null 2>&1; then
		echo "xcodebuild를 찾을 수 없음. Xcode를 설치하세요." >&2
		missing=1
	fi
fi

if [ "$missing" -ne 0 ]; then
	echo "모바일 빌드 사전점검 실패. 위 항목을 먼저 해결하세요." >&2
	exit 2
fi

mkdir -p "$(dirname "$OUT")"
echo "==> 리소스 임포트"
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true

if [ "$MODE" = "debug" ]; then
	echo "==> $PRESET debug 내보내기: $OUT"
	"$GODOT" --headless --path . --export-debug "$PRESET" "$OUT"
else
	echo "==> $PRESET release 내보내기: $OUT"
	"$GODOT" --headless --path . --export-release "$PRESET" "$OUT"
fi

echo "완료: $OUT"
