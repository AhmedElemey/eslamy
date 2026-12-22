#!/bin/bash
# Installs the APK, lets it schedule prayer alerts, leaves the app, moves the
# clock to just before the next one, and checks that Android posts it.
P=com.eslamy.eslamy
mkdir -p evidence
adb root; sleep 5; adb wait-for-device
adb shell settings put global auto_time 0
adb shell setprop persist.sys.timezone Africa/Cairo
adb emu geo fix 31.2357 30.0444
adb install -g apk/app-release.apk
adb shell appops set $P SCHEDULE_EXACT_ALARM allow
adb logcat -c
adb shell monkey -p $P -c android.intent.category.LAUNCHER 1
sleep 60
adb exec-out screencap -p > evidence/1-app.png
adb shell input keyevent HOME; sleep 5
adb shell am kill $P; sleep 3
echo "process after kill: [$(adb shell pidof $P)]"
adb shell dumpsys alarm > evidence/alarms.txt
adb shell cat /data/data/$P/shared_prefs/scheduled_notifications.xml > evidence/scheduled.xml
echo "scheduled entries: $(grep -o 'scheduledDateTime' evidence/scheduled.xml | wc -l)"
grep -o 'scheduledDateTime&quot;:&quot;[^&]*' evidence/scheduled.xml | sed 's/.*;//' | sort | tee evidence/times.txt
NEXT=$(head -1 evidence/times.txt)
[ -z "$NEXT" ] && { adb logcat -d | grep -iE 'flutter|AndroidRuntime|ComponentDiscovery|FirebaseInit|WM-|NoSuchMethod' | tail -120; echo "RESULT: nothing scheduled"; exit 1; }
T=$(date -u -d "$NEXT 20 seconds ago" +%m%d%H%M%Y.%S)
echo "next alert $NEXT, setting device clock to $T"
adb shell date $T
sleep 90
adb shell date
adb shell dumpsys notification --noredact > evidence/notifications.txt
adb shell cmd statusbar expand-notifications; sleep 3
adb exec-out screencap -p > evidence/2-shade.png
adb logcat -d > evidence/logcat.txt
grep -A25 'FATAL EXCEPTION' evidence/logcat.txt | head -40
grep -A60 "NotificationRecord.*pkg=$P" evidence/notifications.txt | grep -E 'NotificationRecord|android.title|android.text=|channel=|sound' | head -12
if grep -q "NotificationRecord.*pkg=$P" evidence/notifications.txt; then echo "RESULT: DELIVERED"; else echo "RESULT: NOT DELIVERED"; exit 1; fi
