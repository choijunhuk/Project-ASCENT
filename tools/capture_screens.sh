#!/usr/bin/env bash
# Project ASCENT — real-render screenshot capture helper.
#
# Godot's --headless display server is for tests/servers and cannot provide a
# readable viewport texture for PNG screenshots. This wrapper selects a display
# driver that can render a real viewport.
set -euo pipefail

GODOT="${GODOT:-godot}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

if ! command -v "$GODOT" >/dev/null 2>&1; then
	echo "Godot 실행 파일을 찾을 수 없음: $GODOT" >&2
	echo "README의 Godot CLI 설치/연결 안내를 참고하거나 GODOT=godot4처럼 지정하세요." >&2
	exit 127
fi

SCRIPT_ARGS=(--path . --script res://tools/capture_screens.gd)
CAPTURE_TIMEOUT_SECONDS="${CAPTURE_TIMEOUT_SECONDS:-60}"


run_with_timeout() {
	local log_file status_file pid elapsed status
	log_file="$(mktemp -t project-ascent-capture.XXXXXX.log)"
	status_file="$(mktemp -t project-ascent-capture.XXXXXX.status)"
	rm -f "$status_file"
	("$@" >"$log_file" 2>&1; printf '%s' "$?" >"$status_file") &
	pid=$!
	elapsed=0
	while [ "$elapsed" -lt "$CAPTURE_TIMEOUT_SECONDS" ]; do
		if [ -f "$status_file" ]; then
			wait "$pid" 2>/dev/null || true
			status="$(cat "$status_file")"
			cat "$log_file"
			rm -f "$log_file" "$status_file"
			return "$status"
		fi
		sleep 1
		elapsed=$((elapsed + 1))
	done
	kill "$pid" 2>/dev/null || true
	wait "$pid" 2>/dev/null || true
	cat "$log_file" >&2
	rm -f "$log_file" "$status_file"
	echo "스크린샷 캡처가 ${CAPTURE_TIMEOUT_SECONDS}초 안에 끝나지 않았습니다. GUI 세션 권한을 확인하거나 Linux에서는 xvfb-run을 사용하세요." >&2
	return 124
}

if [ -n "${GODOT_DISPLAY_DRIVER:-}" ]; then
	run_with_timeout "$GODOT" --display-driver "$GODOT_DISPLAY_DRIVER" "${SCRIPT_ARGS[@]}"
	exit $?
fi

case "$(uname -s)" in
	Darwin)
		run_with_timeout "$GODOT" --display-driver macos "${SCRIPT_ARGS[@]}"
		exit $?
		;;
	Linux)
		if command -v xvfb-run >/dev/null 2>&1; then
			run_with_timeout xvfb-run -a -s "-screen 0 1920x1080x24" "$GODOT" "${SCRIPT_ARGS[@]}"
			exit $?
		fi
		if [ -n "${DISPLAY:-}" ] || [ -n "${WAYLAND_DISPLAY:-}" ]; then
			run_with_timeout "$GODOT" "${SCRIPT_ARGS[@]}"
			exit $?
		fi
		echo "스크린샷 캡처에는 실제 렌더러가 필요합니다. Linux CI/서버에서는 xvfb-run을 설치하세요." >&2
		exit 2
		;;
	*)
		run_with_timeout "$GODOT" "${SCRIPT_ARGS[@]}"
		exit $?
		;;
esac
