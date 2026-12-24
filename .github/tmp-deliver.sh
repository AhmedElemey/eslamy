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
[ -z "$NEXT" ] && { adb logcat -d | grep -iE 'flutter|AndroidRuntime' | tail -60; echo "RESULT: nothing scheduled"; exit 1; }
T=$(date -u -d "$NEXT 20 seconds ago" +%m%d%H%M%Y.%S)
echo "next alert $NEXT, setting device clock to $T"
show(){ adb shell dumpsys notification --noredact > evidence/n.txt; echo "--- $1 at $(adb shell date)"; grep -A70 "NotificationRecord.*pkg=$P" evidence/n.txt | grep -E 'NotificationRecord|android.title=|android.text=|showChronometer|chronometerCountDown|timeout|when=' | cut -c1-170 | head -14; }
shot(){ adb shell cmd statusbar expand-notifications; sleep 2; adb exec-out screencap -p > evidence/$1.png; adb shell cmd statusbar collapse; echo "SHOT-$1 $(convert evidence/$1.png -resize 540x -quality 60 jpg:- | base64 -w0)"; }
adb shell date $T
sleep 35; show reminder; shot reminder
grep -q "android.title=.*اقترب وقت" evidence/n.txt && echo "RESULT reminder: DELIVERED" || { echo "RESULT reminder: NOT DELIVERED"; F=1; }
sleep 60
echo "AUDIO"; adb shell dumpsys audio | grep -iE "state:started|USAGE_ALARM" | cut -c1-260 | head -12
for i in 1 2; do adb shell dumpsys audio | grep -E "piid.*(state|usage)" | tail -8 | cut -c1-220; sleep 5; done
adb shell dumpsys audio | grep -A4 "STREAM_ALARM"
adb shell dumpsys notification --noredact | grep -A3 -E "mSound=.*adhan|sound=.*adhan" | cut -c1-300 | head -8
adb logcat -d -t 3000 | grep -E "05:1[56]:" | grep -iE "notificationservice|ringtone|mediaplayer[^l]|Extractor|audiotrack|AudioFlinger|eslamy|OMX|C2" | grep -v PACKAGE_CH | tail -40 | cut -c1-220
show adhan; shot adhan
grep -q "android.title=.*أذان —" evidence/n.txt && echo "RESULT adhan: DELIVERED" || { echo "RESULT adhan: NOT DELIVERED"; F=1; }
grep -q "NotificationRecord.*pkg=$P.*id=310" evidence/n.txt && echo "reminder still showing" || echo "reminder gone"
exit $F
