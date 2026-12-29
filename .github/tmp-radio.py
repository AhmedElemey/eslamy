exec(open('.github/tmp-media.py').read().split('# MAIN')[0])
def back(): sh('input keyevent BACK'); time.sleep(2.5)
def swipe(a=1700,b=700): sh(f'input swipe 540 {a} 540 {b} 600'); time.sleep(2)
def look(n): print('##',n,[t.replace('\n','/').strip('|')[:60] for t,_,_ in nodes() if len(t)>1][:30],flush=True); shot(n)
def find(label,n=6):
    for _ in range(n):
        if any(label in t for t,_,_ in nodes()): return tap(label)
        swipe()
    print('NOT FOUND after scroll',label,flush=True); return False
def top(): return sh('dumpsys activity activities | grep -m4 -E "topResumedActivity|dat=http"').strip()
def sessions(): return re.findall(r'package=(\S+)|state=PlaybackState \{state=(\w+)',sh('dumpsys media_session'))
subprocess.run(['adb','install','-g','apk/app-release.apk'])
sh(f'appops set {P} SCHEDULE_EXACT_ALARM allow; appops set {P} SYSTEM_ALERT_WINDOW ignore; settings put global hide_error_dialogs 1')
# skip Chrome's first-run screens
sh('am set-debug-app --persistent com.android.chrome'); sh("echo 'chrome --disable-fre --no-first-run --no-default-browser-check' > /data/local/tmp/chrome-command-line")
sh('logcat -c'); launch(40)
swipe(1500,900); look('home')
# a surah is playing when the radio opens: it must pause
find('الشيوخ'); time.sleep(3); tap('العفاسي'); time.sleep(3); tap('تشغيل الفاتحة'); time.sleep(20); tap('ليس الآن',tries=1); media('surah playing before the radio')
for _ in range(4):
    if any('علامة التبويب 1 من 4' in t for t,_,_ in nodes()): break
    back()
sh('cmd media_session dispatch play'); time.sleep(3); media('still playing on the home page')
find('إذاعة القرآن الكريم'); time.sleep(25)
print('RADIO OPENED:',top(),flush=True); media('app after opening the radio (expect paused)'); look('radio')
if any('Accept' in t or 'Use without' in t for t,_,_ in nodes()): tap('Use without',tries=1) or tap('Accept',tries=1); tap('No thanks',tries=1); time.sleep(15); look('radio-after-fre')
b=[b for t,b,_ in nodes() if re.search(r'^(play|تشغيل)|\b[Pp]lay\b',t.strip('|'))]
if b: tapb(b[0]); time.sleep(15)
shot('radio-play'); print('SESSIONS:',sessions(),flush=True)
sh('input keyevent HOME'); time.sleep(10); print('SESSIONS after leaving:',sessions(),flush=True)
launch(6); tap('المزيد',last=True); look('more')
print('CRASHES:', sh('logcat -d | grep -E "FATAL EXCEPTION|E flutter|Uncaught error|overflowed|ANR in com.eslamy" | cut -c1-300 | tail -30') or 'none',flush=True)
