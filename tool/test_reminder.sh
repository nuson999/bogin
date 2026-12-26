#!/usr/bin/env bash
# Checks the daily reminder on a rooted emulator (.github/workflows/reminder.yml).
# Nothing else tests Reminder.kt. Usage: tool/test_reminder.sh app.apk outdir
set -u
APK=$1 OUT=$2 ID=io.github.nuson999.bogin.preview
mkdir -p "$OUT"
fail=0 shot=0
api=$(adb shell getprop ro.build.version.sdk | tr -d '\r')
say() { echo "[api $api] $*"; }
check() { if [ "$2" = "$3" ]; then say "ok   $1"; else say "FAIL $1: want $3, got $2"; fail=1; fi; }
picture() { shot=$((shot + 1)); adb exec-out screencap -p > "$OUT/$api-$shot-$1.png"; }
shown() { adb shell dumpsys notification --noredact | grep -c "NotificationRecord.*pkg=$ID " | sed 's/^[1-9].*/yes/; s/^0$/no/'; }
# The alarm that is still to come, as Android names it. "Removal history" lists cancelled ones too.
pending() { adb shell dumpsys alarm | sed '/Removal history/,$d' | grep -E "^ *(RTC|ELAPSED)[A-Z_]* #[0-9]+: Alarm\{.*$ID" | sed 's/.*Alarm{\([0-9a-f]*\).*/\1/' | head -1; }
alarm() { [ -n "$(pending)" ] && echo yes || echo no; }
clock() { adb shell "date $1" > /dev/null; sleep 2; }
wait_shown() { for _ in $(seq "$1"); do [ "$(shown)" = yes ] && break; sleep 3; done; shown; }
# Taps the thing whose text or description matches; Flutter exposes it to uiautomator.
tap() {
  for _ in 1 2 3 4 5 6; do
    adb shell uiautomator dump /sdcard/u.xml > /dev/null 2>&1
    at=$(adb shell cat /sdcard/u.xml | python3 -c '
import re, sys
for n in re.findall(r"<node [^>]*>", sys.stdin.read()):
    if re.search(sys.argv[1], n):
        a, b, c, d = map(int, re.search(r"bounds=\"\[(\d+),(\d+)\]\[(\d+),(\d+)\]", n).groups())
        print((a + c) // 2, (b + d) // 2); break' "$1")
    if [ -n "$at" ]; then adb shell input tap $at; sleep 2; return 0; fi
    sleep 2
  done
  say "FAIL nothing matches $1"; adb shell cat /sdcard/u.xml | grep -o 'text="[^"][^"]*"' | head -20; fail=1
}
crashes() { adb logcat -d -b main,system,crash | grep -E "(FATAL|AndroidRuntime|ANR in).*nuson999" && { say "FAIL the app crashed or froze"; fail=1; } }
open_app() { adb shell monkey -p $ID -c android.intent.category.LAUNCHER 1 > /dev/null 2>&1; sleep 8; }
# Puts saved progress in place: $1 = lessons JSON, reminder at 20:00.
seed() {
  adb shell am force-stop $ID
  dir=$(adb shell "find /data/data/$ID/app_flutter -maxdepth 0")
  echo "{\"version\":1,\"lessons\":$1,\"cards\":{},\"day\":\"\",\"newToday\":0,\"settings\":{\"fourButtons\":false,\"showRussian\":true,\"newPerDay\":10,\"reminderHour\":20}}" > /tmp/p.json
  adb push /tmp/p.json /data/local/tmp/p.json > /dev/null
  adb shell "cat /data/local/tmp/p.json > $dir/progress.json"
  open_app; adb shell input keyevent HOME; sleep 2
}

adb root > /dev/null; sleep 3; adb wait-for-device
adb shell settings put global auto_time 0
# A slow emulator reports its own launcher as frozen, over our app. Ours is caught at the end.
adb shell settings put global hide_error_dialogs 1
adb install -r "$APK" > /dev/null || exit 1
clock 030110002027.00

open_app
check "no alarm before it is turned on" "$(alarm)" no
tap 'content-desc="Sozlamalar"'
tap 'Kunlik eslatma'
if [ "$api" -ge 33 ]; then picture question; tap 'permission_allow_button"'; fi
picture settings
check "turning it on sets an alarm" "$(alarm)" yes
tap 'Kunlik eslatma'
check "turning it off removes the alarm" "$(alarm)" no
adb shell dumpsys alarm | grep -n "$ID\|Removal history" | head -12

seed '{}'
clock 030119592027.45
before=$(pending)
check "silent when no lesson is done" "$(wait_shown 25)" no
after=$(pending)
check "that alarm did go off and set the next" "$([ -n "$after" ] && [ "$after" != "$before" ] && echo yes || echo no)" yes

seed '{"h-01":"2027-03-01T09:00:00.000Z"}'
clock 030219592027.45
check "rings when cards wait" "$(wait_shown 40)" yes
adb shell cmd statusbar expand-notifications; sleep 3; picture shade; adb shell cmd statusbar collapse
adb shell date
open_app
check "opening the app clears it" "$(shown)" no
adb shell input keyevent HOME; sleep 2
clock 030319592027.45
check "rings again the next day, app not opened" "$(wait_shown 40)" yes

crashes # a restart empties the log
adb shell svc power reboot || adb reboot
sleep 15; adb wait-for-device
for _ in $(seq 60); do [ "$(adb shell getprop sys.boot_completed | tr -d '\r')" = 1 ] && break; sleep 2; done
for _ in $(seq 20); do [ "$(alarm)" = yes ] && break; sleep 3; done
check "a restart keeps the reminder" "$(alarm)" yes

if [ "$api" -ge 33 ]; then
  adb shell pm revoke $ID android.permission.POST_NOTIFICATIONS; sleep 2
  open_app; tap 'content-desc="Sozlamalar"'; picture blocked
fi
crashes
exit $fail
