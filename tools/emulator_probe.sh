#!/usr/bin/env bash
# Installs the APK on the running emulator, launches it, and saves screenshots at the
# given offsets (seconds after launch) plus the relevant log lines into probe/.
# Usage: emulator_probe.sh <apk> <package> <wait_first> [extra offsets...]
set -u
mkdir -p probe
APK="$1"
PKG="$2"
FIRST="${3:-45}"
shift 3 || true
adb wait-for-device
adb shell settings put global hide_error_dialogs 1 || true
adb logcat -G 16M || true
adb logcat -c
if [ "${PROBE_ORIENTATION:-portrait}" = "landscape" ]; then
  adb shell settings put system accelerometer_rotation 0 || true
  adb shell settings put system user_rotation 1 || true
  adb shell wm size "${PROBE_SIZE:-2340x1080}" || true
fi
if [ -n "${PROBE_DENSITY:-}" ]; then
  adb shell wm density "$PROBE_DENSITY" || true
fi
adb install -r "$APK" > probe/install.txt 2>&1
adb shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1 > probe/launch.txt 2>&1
for _ in $(seq 1 60); do
  if adb logcat -d | grep -q "SPIKE clips"; then break; fi
  sleep 5
done
if [ "${PROBE_SYNC:-0}" = "1" ]; then
  # One screenshot per "SPIKE shot:" log line, until "SPIKE flow: done" (or 25 minutes).
  # A screen recording in 170-second pieces, so a kick can be looked at frame by frame.
  (
    r=0
    while [ ! -f probe/stop_recording ]; do
      r=$((r + 1))
      adb shell screenrecord --time-limit 170 --bit-rate 1500000 "/sdcard/rec${r}.mp4" || true
      adb pull "/sdcard/rec${r}.mp4" "probe/rec${r}.mp4" || true
    done
  ) &
  REC_PID=$!
  n=0
  last=""
  : > probe/shots.txt
  for _ in $(seq 1 1500); do
    log="$(adb logcat -d -v time -s flutter:I 2>/dev/null | grep -E 'SPIKE shot:|SPIKE flow: done|APPERR' || true)"
    cur="$(printf '%s\n' "$log" | grep 'SPIKE shot:' | tail -1)"
    if [ -n "$cur" ] && [ "$cur" != "$last" ]; then
      last="$cur"
      n=$((n + 1))
      adb exec-out screencap -p > "probe/screen${n}.png"
      printf '%s %s\n' "$n" "$(printf '%s\n' "$cur" | sed 's/.*SPIKE shot: //')" >> probe/shots.txt
      case "$cur" in
        *"SPIKE shot: ad-"*) sleep 10; adb shell input tap 1012 201 || true ;;
      esac
    fi
    if printf '%s\n' "$log" | grep -q 'SPIKE flow: done'; then break; fi
    sleep 1
  done
  touch probe/stop_recording
  adb shell pkill -INT screenrecord || true
  wait "$REC_PID" || true
  rm -f probe/stop_recording
  set --
else
sleep "$FIRST"
n=1
adb exec-out screencap -p > "probe/screen${n}.png"
for gap in "$@"; do
  sleep "$gap"
  n=$((n + 1))
  adb exec-out screencap -p > "probe/screen${n}.png"
done
fi
adb logcat -d -v time > probe/logcat_full.txt
adb logcat -d -v time -s flutter:I | grep -A30 APPERR | head -200 > probe/errors.txt || true
[ -s probe/errors.txt ] || echo "no APPERR lines" > probe/errors.txt
{
  echo "--- frames skipped and ANR lines"
  grep -E "Skipped [0-9]+ frames|ANR in|am_anr|Application Not Responding" probe/logcat_full.txt | head -60
  echo "--- gfxinfo"
  adb shell dumpsys "gfxinfo" "$PKG" | grep -E "Total frames|Janky|percentile" | head -10
} > probe/frames.txt 2>&1
PID="$(adb shell pidof "$PKG" | tr -d '\r' | awk '{print $1}')"
echo "pid=$PID" > probe/pid.txt
if [ -n "$PID" ]; then
  adb logcat -d -v time --pid="$PID" | head -400 > probe/logcat_app.txt
else
  grep -E "AndroidRuntime|FATAL|$PKG|flutter|SPIKE" probe/logcat_full.txt | tail -300 > probe/logcat_app.txt
fi
grep -E "SPIKE|Impeller|Vulkan|flutter_gpu|FlutterGPU" probe/logcat_full.txt | head -80 > probe/spike_lines.txt
adb shell dumpsys activity activities | grep -E "mResumedActivity|topResumedActivity" > probe/activity.txt 2>&1
exit 0
