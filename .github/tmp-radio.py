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
# find the card while paused, resume, then tap it without reading the screen again
sh('cmd media_session dispatch pause'); time.sleep(2)
card=[b for t,b,_ in nodes() if 'إذاعة القرآن الكريم' in t][0]
for k in ('play','play-pause','play'):
    sh('cmd media_session dispatch '+k); time.sleep(4)
    if playing(): break
media('just before the radio (expect PLAYING)'); tapb(card); time.sleep(3)
media('just after opening the radio (expect PAUSED)'); print('RADIO OPENED:',top(),flush=True); time.sleep(20)
tap('No thanks',tries=2); time.sleep(5); look('radio')
def chrome():
    d=sh('dumpsys media_session'); i=d.find('package=com.android.chrome'); m=re.search(r'state=PlaybackState \{state=(\w+\(\d\)|\d)',d[i:i+3000]) if i>=0 else None
    return m[1] if m else None
def audio(): return re.findall(r'AudioPlaybackConfiguration.*?state:started.*',sh('dumpsys audio'))[:4]
print('CHROME before tapping play:',chrome(),audio(),flush=True)
m=[b for t,b,_ in nodes() if re.search(r'(?i)^(play|تشغيل)( video)?$',t.strip('|').split('|')[0])]
W,H=map(int,re.findall(r'(\d+)x(\d+)',sh('wm size'))[-1])
tapb(m[0] if m else [W//2-20,int(H*.83)-20,W//2+20,int(H*.83)+20]); time.sleep(15)
shot('radio-play'); print('CHROME after tapping play:',chrome(),audio(),'button found:',bool(m),flush=True)
sh('input keyevent HOME'); time.sleep(15); print('CHROME after leaving to the home screen:',chrome(),audio(),flush=True); shot('left')
launch(6); tap('المزيد',last=True); look('more')
print('CRASHES:', sh('logcat -d | grep -E "FATAL EXCEPTION|E flutter|Uncaught error|overflowed|ANR in com.eslamy" | cut -c1-300 | tail -30') or 'none',flush=True)
