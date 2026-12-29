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
for i in range(3):
    r=subprocess.run(['adb','install','-r','-g','apk/app-release.apk'],capture_output=True,text=True); print('INSTALL',(r.stdout+r.stderr)[-200:].strip(),flush=True)
    if 'Success' in r.stdout: break
    time.sleep(20)
sh(f'appops set {P} SCHEDULE_EXACT_ALARM allow; appops set {P} SYSTEM_ALERT_WINDOW ignore; settings put global hide_error_dialogs 1')
# skip Chrome's first-run screens
sh('am set-debug-app --persistent com.android.chrome'); sh("echo 'chrome --disable-fre --no-first-run --no-default-browser-check' > /data/local/tmp/chrome-command-line")
sh('logcat -c'); launch(40)
if not sh('pidof '+P).strip():
    print('APP NOT RUNNING:',top(),sh('logcat -d | grep -E "FATAL|AndroidRuntime|com.ahmedelemey.eslamy" | cut -c1-250 | tail -25'),flush=True); launch(40)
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
media('just after opening the radio (expect PAUSED)'); print('ON TOP (expect eslamy):',top(),flush=True); time.sleep(20)
import json, urllib.request, websocket
JS="""JSON.stringify({url:location.href,y:scrollY,media:[...document.querySelectorAll('video,audio')].map(v=>({tag:v.tagName,src:(v.currentSrc||'').slice(0,120),paused:v.paused,muted:v.muted,t:v.currentTime,ready:v.readyState,err:v.error&&v.error.message})),frames:[...document.querySelectorAll('iframe')].map(f=>(f.src||'').slice(0,120))})"""
def web(js=JS,gesture=False):
    out=[]
    try:
        sock=re.findall(r'@(webview_devtools_remote_\d+)',sh('cat /proc/net/unix'))
        if not sock: return ['no webview']
        subprocess.run(['adb','forward','tcp:9333','localabstract:'+sock[0]],capture_output=True)
        for t in json.load(urllib.request.urlopen('http://127.0.0.1:9333/json',timeout=8)):
            if t['type'] not in ('page','iframe'): continue
            w=websocket.create_connection(f"ws://127.0.0.1:9333/devtools/page/{t['id']}",timeout=8,suppress_origin=True)
            w.send(json.dumps({'id':1,'method':'Runtime.evaluate','params':{'expression':js,'userGesture':gesture}}))
            while True:
                r=json.loads(w.recv())
                if r.get('id')==1: break
            out.append((t['type'],r.get('result',{}).get('result',{}).get('value'))); w.close()
    except Exception as e: out.append(repr(e))
    return out
def audio(): return [l.strip()[:200] for l in sh('dumpsys audio').split('\n') if 'AudioPlaybackConfiguration' in l and 'state:started' in l][:4]
shot('radio'); print('WEB on opening:',web(),audio(),flush=True)
time.sleep(8); print('WEB 8s later:',web(),flush=True)
if not audio():
    print('TAPPING PLAY',flush=True)
    m=[b for t,b,_ in _nodes() if re.search(r'(?i)^(play|تشغيل)',t.strip('|'))]
    print('buttons',m); tapb(m[0] if m else [530,1160,550,1180]); time.sleep(15); print('WEB after tapping:',web(),audio(),flush=True); shot('radio-play')
sh('input keyevent HOME'); time.sleep(20); print('WEB after 20s on the home screen:',web(),audio(),flush=True)
launch(8); print('WEB after returning to the app (sound back?):',audio(),flush=True); shot('returned')
time.sleep(10); print('WEB 10s after returning:',audio(),'app uid',sh(f'pm list packages -U {P}').strip(),flush=True)
sh('cmd media_session dispatch play'); time.sleep(6); media('surah resumed from outside (expect PLAYING, radio closed)'); print('WEB then:',web()[:1],audio(),flush=True); shot('surah-resumed'); sh('cmd media_session dispatch pause'); time.sleep(2)
tapb(card); time.sleep(20); print('WEB radio again:',audio(),flush=True)
back(); time.sleep(4); print('WEB after leaving the page (expect silence):',web(),audio(),flush=True); shot('left')
tap('المزيد',last=True); look('more')
print('CRASHES:', sh('logcat -d | grep -E "FATAL EXCEPTION|E flutter|Uncaught error|overflowed|ANR in com.ahmedelemey.eslamy" | cut -c1-300 | tail -30') or 'none',flush=True)
