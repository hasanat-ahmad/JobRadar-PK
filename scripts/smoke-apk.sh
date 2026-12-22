#!/bin/bash
set -eu
sdk="${ANDROID_HOME:-$HOME/Library/Android/sdk}"
adb="$sdk/platform-tools/adb"
dir=$(mktemp -d /tmp/jobradar-avd.XXXXXXXX)
"$sdk/emulator/emulator" -avd "${1:-Medium_Phone_API_36.1}" -read-only -no-snapshot -no-window -no-audio -no-boot-anim -gpu swiftshader_indirect -port 5682 -data "$dir/data.img" >"$dir/boot.log" 2>&1 &
pid=$!
trap 'kill "$pid" 2>/dev/null || true; wait "$pid" || true; python3 -c "import sys,shutil; shutil.rmtree(sys.argv[1])" "$dir"' EXIT
for i in {1..90}; do
 if ! kill -0 "$pid"; then tail -15 "$dir/boot.log"; exit 1; fi
 if [[ $("$adb" -s emulator-5682 shell getprop sys.boot_completed 2>/dev/null) == 1 ]]; then break; fi
 sleep 2
done
"$adb" -s emulator-5682 install mobile/build/app/outputs/flutter-apk/app-release.apk
"$adb" -s emulator-5682 shell am start -W pk.jobradar.jobradar/.MainActivity
for i in {1..6}; do
 sleep 5
 "$adb" -s emulator-5682 shell input keyevent KEYCODE_WAKEUP || continue
 "$adb" -s emulator-5682 shell wm dismiss-keyguard || continue
 "$adb" -s emulator-5682 shell uiautomator dump /data/local/tmp/radar.xml || continue
 "$adb" -s emulator-5682 shell cat /data/local/tmp/radar.xml > "$dir/ui.xml" || continue
 if grep -q 'Project URL' "$dir/ui.xml" && grep -q 'Publishable key' "$dir/ui.xml"; then
   test "${EXPECT_CONNECTED:-0}" != 1 || exit 1
   echo 'Verified setup screen and both configuration fields'
   exit 0
 fi
 if grep -q 'Sign in' "$dir/ui.xml" && grep -q 'Email' "$dir/ui.xml" && grep -q 'Password' "$dir/ui.xml"; then
   echo 'Verified connected app sign-in screen'
   exit 0
 fi
done
"$adb" -s emulator-5682 shell dumpsys activity activities | grep 'ResumedActivity'
exit 1
