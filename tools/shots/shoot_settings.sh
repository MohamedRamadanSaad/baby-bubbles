#!/usr/bin/env bash
# Store screenshots of the parents' settings: brightness, who speaks the names,
# and recording Dad's and Mom's voices.
set -u
OUT=shots
mkdir -p "$OUT"
PKG=com.mramadan.babybubbles.app

tap_text() {
  adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1
  adb pull /sdcard/ui.xml ui.xml >/dev/null 2>&1
  python3 tools/shots/find.py ui.xml "$1" | while read -r x y; do
    adb shell input tap "$x" "$y"
  done
  sleep 1.2
}
shot() { adb exec-out screencap -p > "$OUT/$1.png"; echo "shot $1"; }
dump() { adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1; adb pull /sdcard/ui.xml "$OUT/$1.xml" >/dev/null 2>&1; }

adb shell settings put global window_animation_scale 0
adb shell settings put global transition_animation_scale 0
adb shell cmd uimode night no || true
# -g grants the phone and microphone permissions so no system dialog covers the screens.
adb install -r -g baby-bubbles.apk

# A few recordings already made, so the screens show what a parent sees after recording.
ffmpeg -loglevel error -y -f lavfi -i anullsrc=r=44100:cl=mono -t 1 -c:a aac seed.m4a
adb push seed.m4a /data/local/tmp/seed.m4a >/dev/null
adb shell chmod 644 /data/local/tmp/seed.m4a
seed() { # parent file...
  local who=$1; shift
  for f in "$@"; do
    adb shell "run-as $PKG sh -c 'mkdir -p files/voices/$who && cp /data/local/tmp/seed.m4a files/voices/$who/$f.m4a'"
  done
}
seed dad animals_0 animals_1 animals_2 animals_3 animals_4 animals_6 animals_7 colors_0 colors_1 colors_2
seed mom animals_0 animals_1 animals_5

adb shell am force-stop $PKG
adb logcat -c || true
adb shell am start -W -n $PKG/com.mramadan.babybubbles.MainActivity > "$OUT/start.txt" 2>&1
sleep 6
shot s0_after_launch
adb shell dumpsys activity activities | grep -E "mResumedActivity|topResumedActivity" > "$OUT/resumed.txt" 2>&1
adb logcat -d -b crash > "$OUT/crash.txt" 2>&1
adb logcat -d | grep -iE "babybubbles|AndroidRuntime|FATAL" | tail -200 > "$OUT/log.txt" 2>&1
tap_text "لا تُظهر هذا التنبيه مرة أخرى"
tap_text "فهمت"
sleep 1

tap_text "الإعدادات"; sleep 1.5
dump s_top
shot s1_settings_top
for i in 1 2 3 4 5; do
  adb shell input swipe 540 1700 540 1250 400; sleep 1
  shot "s2_settings_scroll$i"
done
# Choose Dad's voice so the fallback order is explained on screen.
tap_text "بابا"; sleep 1
shot s3_dad_selected
adb shell input swipe 540 1500 540 1300 300; sleep 1
shot s3_dad_selected_b
dump s_dad

tap_text "تسجيل صوت بابا وماما"; sleep 1.5
shot s4_record_home_dad
tap_text "صوت ماما"; sleep 1
shot s5_record_home_mom
tap_text "صوت بابا"; sleep 1
tap_text "الحيوانات"; sleep 2
shot s6_record_animals_dad
dump s_items
adb shell input keyevent KEYCODE_BACK; sleep 1
tap_text "صوت ماما"; sleep 1
tap_text "الحيوانات"; sleep 2
shot s7_record_animals_mom
adb logcat -d -b crash > "$OUT/crash_end.txt" 2>&1
ls -la "$OUT"
