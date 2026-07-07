#!/usr/bin/env bash
# Project ASCENT — 데모 빌드 스크립트 (18단계)
#
# 내보내기 템플릿(1.3GB) 없이도 동작하도록 --export-pack 으로 .pck 만 굽는다.
# 템플릿이 설치돼 있으면 --export-release 로 실행 파일까지 만들 수 있다.
#
# 사용법:
#   tools/build_demo.sh              # PCK 만 생성 (템플릿 불필요)
#   GODOT=godot4 tools/build_demo.sh # Godot 실행 파일명 지정
set -euo pipefail

GODOT="${GODOT:-godot}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

if ! command -v "$GODOT" >/dev/null 2>&1; then
	echo "Godot 실행 파일을 찾을 수 없음: $GODOT" >&2
	echo "README의 Godot CLI 설치/연결 안내를 참고하거나 GODOT=godot4처럼 지정하세요." >&2
	exit 127
fi

VERSION="$(sed -n 's/^config\/version="\([^"]*\)".*/\1/p' project.godot | head -n 1)"
OUT_DIR="build"
DIST_DIR="dist"
PCK="$OUT_DIR/project-ascent.pck"

mkdir -p "$OUT_DIR" "$DIST_DIR"

echo "==> 리소스 임포트 (최초 1회 캐시 생성)"
"$GODOT" --headless --path . --import

echo "==> PCK 내보내기: $PCK"
"$GODOT" --headless --export-pack "Linux/X11" "$PCK"

echo "==> 스모크 테스트 (부팅 확인)"
set +e
BOOT_OUTPUT="$("$GODOT" --headless --main-pack "$PCK" --quit-after 8 2>&1)"
BOOT_STATUS=$?
set -e
if [ "$BOOT_STATUS" -ne 0 ] || grep -qiE "SCRIPT ERROR|Resource file not found|Failed loading" <<<"$BOOT_OUTPUT"; then
  echo "!! 부팅 중 오류 발견 — 빌드 중단" >&2
  echo "$BOOT_OUTPUT" >&2
  exit 1
fi
echo "   부팅 OK (오류 없음)"

echo "==> itch.io 배포용 zip 생성"
ZIP="$DIST_DIR/project-ascent-${VERSION}.zip"
rm -f "$ZIP"
# PCK + 실행 안내를 함께 압축. (실제 실행 파일은 템플릿 설치 후 --export-release)
cp README.md "$OUT_DIR/README.txt" 2>/dev/null || true
( cd "$OUT_DIR" && zip -q -r "../$ZIP" project-ascent.pck README.txt )
rm -f "$OUT_DIR/README.txt"

echo ""
echo "완료:"
echo "  PCK : $PCK"
echo "  ZIP : $ZIP"
echo ""
echo "실행: godot --main-pack $PCK"
