#!/usr/bin/env bash
# Installs the debug APK on the running emulator, launches the app, waits, then saves
# a screenshot and the relevant log lines into probe/.
set -u
mkdir -p probe
APK="$1"
adb wait-for-device
adb logcat -c
adb install -r "$APK" > probe/install.txt 2>&1
adb shell monkey -p com.zdmgold.tehillah -c android.intent.category.LAUNCHER 1 > probe/launch.txt 2>&1
sleep "${2:-45}"
adb exec-out screencap -p > probe/screen1.png
{
  echo "--- frames skipped and ANR lines (whole log)"
  grep -E "Skipped [0-9]+ frames|ANR in|am_anr|Application Not Responding" probe/logcat_full.txt | grep -i -E "tehillah|Choreographer|ANR" | head -60
  echo "--- gfxinfo"
  adb shell dumpsys gfxinfo com.zdmgold.tehillah | grep -E "Total frames|Janky|percentile" | head -10
} > probe/frames.txt 2>&1
adb logcat -d -v time > probe/logcat_full.txt
PID="$(adb shell pidof com.zdmgold.tehillah | tr -d '\r' | awk '{print $1}')"
echo "pid=$PID" > probe/pid.txt
if [ -n "$PID" ]; then
  adb logcat -d -v time --pid="$PID" | head -300 > probe/logcat_app.txt
else
  grep -E "AndroidRuntime|FATAL|tehillah|flutter" probe/logcat_full.txt | tail -200 > probe/logcat_app.txt
fi
adb shell dumpsys activity activities | grep -E "mResumedActivity|topResumedActivity" > probe/activity.txt 2>&1
exit 0
