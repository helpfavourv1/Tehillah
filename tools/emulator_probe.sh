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
adb logcat -d -v time > probe/logcat_full.txt
grep -E "flutter|AndroidRuntime|FATAL|tehillah|DartVM|Dart_|E/" probe/logcat_full.txt | grep -v "chatty" | tail -400 > probe/logcat_app.txt
adb shell dumpsys activity activities | grep -E "mResumedActivity|topResumedActivity" > probe/activity.txt 2>&1
exit 0
