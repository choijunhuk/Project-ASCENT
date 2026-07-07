#!/usr/bin/env bash
# Project ASCENT — 단독 실행(설치 불필요) 패키지 빌드.
#
# 두 가지 경로:
#  (A) 내보내기 템플릿이 설치돼 있으면 --export-release 로 "진짜 단일 실행 파일"
#      (.x86_64 / .exe, 엔진 내장)을 만든다. → 가장 깔끔.
#  (B) 템플릿이 없으면(이 개발 환경처럼 다운로드가 막힌 경우) 엔진 바이너리 + PCK +
#      런처를 한 폴더에 묶는다. PCK가 엔진 바이너리와 같은 이름이면 자동 로드되고,
#      런처 스크립트는 --main-pack 으로 확실히 실행한다. → 사용자가 Godot을 따로
#      설치할 필요 없음.
#
# 사용법: tools/build_standalone.sh [linux|windows]
set -euo pipefail

GODOT="${GODOT:-godot}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
PLATFORM="${1:-linux}"
if ! command -v "$GODOT" >/dev/null 2>&1; then
	echo "Godot 실행 파일을 찾을 수 없음: $GODOT" >&2
	echo "README의 Godot CLI 설치/연결 안내를 참고하거나 GODOT=godot4처럼 지정하세요." >&2
	exit 127
fi

VERSION="$(sed -n 's/^config\/version="\([^"]*\)".*/\1/p' project.godot | head -n 1)"
DIST="dist"
mkdir -p "$DIST"

case "$PLATFORM" in
	linux)   PRESET="Linux/X11";      BIN="project-ascent.x86_64";;
	windows) PRESET="Windows Desktop"; BIN="project-ascent.exe";;
	*) echo "알 수 없는 플랫폼: $PLATFORM (linux|windows)"; exit 1;;
esac

# 템플릿 설치 여부 확인
TEMPLATE_DIR="$HOME/.local/share/godot/export_templates"
HAS_TEMPLATES="no"
[ -d "$TEMPLATE_DIR" ] && [ -n "$(ls -A "$TEMPLATE_DIR" 2>/dev/null)" ] && HAS_TEMPLATES="yes"

echo "==> 리소스 임포트"
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true

if [ "$HAS_TEMPLATES" = "yes" ]; then
	# (A) 진짜 단일 실행 파일
	OUT="$DIST/$BIN"
	echo "==> 내보내기 템플릿 발견 → --export-release ($PRESET)"
	"$GODOT" --headless --path . --export-release "$PRESET" "$OUT"
	echo "완료(단일 실행 파일): $OUT"
	exit 0
fi

# (B) 엔진 + PCK + 런처 번들 (템플릿 불필요)
echo "==> 템플릿 없음 → 엔진+PCK 번들 방식 ($PLATFORM)"
PKG="$DIST/ProjectASCENT-$PLATFORM"
rm -rf "$PKG"; mkdir -p "$PKG"

echo "   PCK 내보내기"
"$GODOT" --headless --export-pack "$PRESET" "$PKG/project-ascent.pck"

if [ "$PLATFORM" = "linux" ]; then
	# 현재 실행 중인 Godot 바이너리를 PCK와 같은 이름으로 복사(자동 로드)
	ENGINE="$(readlink -f "$(command -v "$GODOT")")"
	cp "$ENGINE" "$PKG/project-ascent.x86_64"
	chmod +x "$PKG/project-ascent.x86_64"
	cat > "$PKG/run.sh" <<'SH'
#!/usr/bin/env bash
# Project ASCENT 실행 — Godot 설치 불필요(엔진 내장).
cd "$(dirname "$0")"
exec ./project-ascent.x86_64 --main-pack project-ascent.pck "$@"
SH
	chmod +x "$PKG/run.sh"
	LAUNCH="./run.sh (또는 ./project-ascent.x86_64)"
else
	# Windows: 엔진(godot.exe)을 여기서 받을 수 없으므로 안내만 넣는다.
	cat > "$PKG/WINDOWS-엔진-넣기.txt" <<'TXT'
Windows 단독 실행 만들기 (엔진 바이너리를 이 개발 환경에서 받을 수 없어 자동 포함 못 함):
 1) godotengine.org 에서 Godot 4.5.2-stable Windows 표준 빌드(Godot_v4.5.2-stable_win64.exe)를 받는다.
 2) 그 exe 를 이 폴더에 "project-ascent.exe" 로 이름을 바꿔 넣는다.
 3) project-ascent.exe 를 더블클릭하면 옆의 project-ascent.pck 를 자동 로드해 게임이 실행된다.
    (또는 run.bat 실행)
TXT
	cat > "$PKG/run.bat" <<'BAT'
@echo off
cd /d "%~dp0"
project-ascent.exe --main-pack project-ascent.pck %*
BAT
	LAUNCH="project-ascent.exe (엔진 exe 를 넣은 뒤) 또는 run.bat"
fi

cat > "$PKG/README.txt" <<TXT
Project ASCENT v$VERSION — 단독 실행 패키지 ($PLATFORM)
실행: $LAUNCH
Godot 을 따로 설치하지 않아도 됩니다(엔진이 포함/명시 로드됨).
TXT

ZIP="$DIST/ProjectASCENT-$PLATFORM-$VERSION.zip"
rm -f "$ZIP"
( cd "$DIST" && zip -q -r "$(basename "$ZIP")" "ProjectASCENT-$PLATFORM" )
echo ""
echo "완료(번들): $PKG"
echo "  ZIP: $ZIP"
echo "  실행: $LAUNCH"
