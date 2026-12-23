import subprocess, time, re, sys, base64
import xml.etree.ElementTree as ET
P='com.eslamy.eslamy'; which=sys.argv[1]
def sh(c): return subprocess.run(['adb','shell',c],capture_output=True,text=True).stdout
def shot(n):
    d=subprocess.run(['adb','exec-out','screencap','-p'],capture_output=True).stdout
    open('s.png','wb').write(d)
    j=subprocess.run('convert s.png -resize 640x -quality 70 jpg:-',shell=True,capture_output=True).stdout
    print(f'SHOT-{which}-{n} '+base64.b64encode(j).decode(),flush=True)
def playing():
    d=sh('dumpsys media_session'); i=d.find('package='+P); return i>=0 and 'state=PLAYING' in d[i:i+3500]
def nodes():
    # uiautomator needs an idle screen, which the running seek bar never gives: pause while reading it
    was=playing()
    if was: sh('cmd media_session dispatch pause'); time.sleep(1.5)
    try: return _nodes()
    finally:
        if was: sh('cmd media_session dispatch play'); time.sleep(.5)
def _nodes():
    for _ in range(2):
        sh('rm -f /sdcard/u.xml; uiautomator dump /sdcard/u.xml'); x=sh('cat /sdcard/u.xml')
        try: root=ET.fromstring(x)
        except Exception: time.sleep(1); continue
        return [((n.get('content-desc') or '')+'|'+(n.get('text') or ''),list(map(int,re.findall(r'\d+',n.get('bounds')))),n.get('class') or '') for n in root.iter('node')]
    return []
def tapb(b): sh(f'input tap {(b[0]+b[2])//2} {(b[1]+b[3])//2}'); time.sleep(3)
def tap(label,tries=3,last=False):
    ns=[]
    for _ in range(tries):
        ns=nodes(); m=[b for t,b,c in ns if label in t]
        if m: tapb(m[-1] if last else m[0]); print('tapped',label,flush=True); return True
        time.sleep(3)
    print('NOT FOUND',label,[t.replace('\n','/') for t,_,_ in ns if len(t)>1][:40],flush=True); return False
def seek(frac):
    m=[b for _,b,c in nodes() if 'SeekBar' in c]
    if not m: print('NO SLIDER'); return
    b=m[-1]; pad=24 
    x=int(b[0]+pad+(b[2]-b[0]-2*pad)*frac); sh(f'input tap {x} {(b[1]+b[3])//2}'); time.sleep(3)
def state():
    d=sh('dumpsys media_session'); i=d.find('package='+P)
    seg=d[i:i+3500]; st=re.search(r'state=(\w+\(\d\)|\d), position=(-?\d+).*?speed=([\d.]+)',seg); md=re.search(r'metadata:.*',seg)
    return (st.groups() if st else None, md[0][:160] if md else None)
def media(tag):
    n=sh('dumpsys notification --noredact')
    yes=any('com.eslamy.eslamy.audio' in l and 'NotificationRecord' in l or 'channel=com.eslamy.eslamy.audio' in l for l in n.split('\n'))
    s=sh('dumpsys activity services '+P); s=s[s.find('audioservice.AudioService'):]
    print(f'--- {tag}:',state(),'| NOTIF','YES' if yes else 'no','|',re.findall(r'isForeground=\w+',s)[:1],flush=True)
def launch(w): sh(f'monkey -p {P} -c android.intent.category.LAUNCHER 1'); time.sleep(w)
def key(k): sh('cmd media_session dispatch '+k); time.sleep(3)
BAD=re.compile(r'خطأ|فشل|تعذ|Exception|RenderFlex|لا يوجد اتصال|حاول مرة')
def look(n):
    ns=[t.replace('\n','/').strip('|') for t,_,_ in nodes() if len(t)>1]
    bad=[t for t in ns if BAD.search(t)]
    print(f'## {n}: {len(ns)} items', 'PROBLEM '+str(bad) if bad else 'ok', [t[:70] for t in ns[:16]],flush=True); shot(n)
def back(): sh('input keyevent BACK'); time.sleep(2)
def swipe(): sh('input swipe 160 480 160 180 300'); time.sleep(2)
def tabs(): return any(t.startswith(('الرئيسية','Home\nTab')) for t,_,_ in nodes())
def front(): return P in sh('dumpsys activity activities | grep -m1 topResumedActivity')
def root():
    for _ in range(6):
        if not front(): print('-- relaunch'); launch(12); continue
        if tabs(): return True
        back()
    print('!! NO TAB BAR'); return False
def stap(label,wait=5,n=6,last=False):
    for i in range(n):
        if any(label in t for t,_,_ in nodes()): r=tap(label,last=last); time.sleep(wait); return r
        swipe()
    print('NOT FOUND after scroll',label,[t[:40] for t,_,_ in nodes() if len(t)>1][:20],flush=True); return False
def more(label): root(); tap('المزيد',last=True); sh('input swipe 160 200 160 500 200'); time.sleep(1); return stap(label,7,3,last=True)
def step(n,f):
    print('=== '+n,flush=True)
    try: f()
    except Exception as e: print('SCRIPT ERROR',n,repr(e),flush=True)
def crashes(): print('CRASHES:', sh('logcat -d | grep -E "FATAL EXCEPTION|E flutter|Uncaught error|overflowed|ANR in com.eslamy" | cut -c1-300 | tail -30') or 'none',flush=True)

subprocess.run(['adb','root']); time.sleep(5); subprocess.run(['adb','wait-for-device'])
subprocess.run(['adb','install','-g','apk/app-release.apk'])
sh(f'appops set {P} SCHEDULE_EXACT_ALARM allow'); subprocess.run(['adb','emu','geo','fix','31.2357','30.0444']); sh('logcat -c'); launch(45)
def values(): return {t.split('|')[-1] for t,_,_ in nodes()}
def azkar():
    more('الأدعية والأذكار'); look('azkar-list'); stap('أذكار الصباح',4); look('morning'); back(); stap('أذكار المساء',4); swipe(); swipe(); look('evening')
def names(): more('أسماء الله'); look('names'); swipe(); look('names2')
def edit(i,v):
    b=[b for _,b,c in nodes() if 'EditText' in c][i]; tapb(b); sh('input text '+v); time.sleep(1)
def zakat():
    more('حاسبة الزكاة'); look('zakat0'); edit(0,'5800'); sh('input keyevent BACK'); time.sleep(1); look('zakat1'); swipe(); edit(-1,'1'); sh('input keyevent BACK'); time.sleep(1); look('zakat2')
def backup():
    more('الإعدادات'); stap('داكن',2)
    stap('النسخة الاحتياطية',4); look('backup'); tap('حفظ ملف'); time.sleep(5); look('share-sheet')
    print('TOP',sh('dumpsys activity activities | grep -m1 topResumedActivity'))
    sh('mkdir -p /sdcard/Download; cp $(ls /data/data/'+P+'/cache/eslamy-backup-*.json | head -1) /sdcard/Download/eslamy-backup.json; chmod 666 /sdcard/Download/eslamy-backup.json')
    print('FILE',sh('ls -la /sdcard/Download; cat /sdcard/Download/eslamy-backup.json')[:1800])
    sh('content call --uri content://media --method scan_volume --arg external_primary'); time.sleep(3)
    back()
    more('الإعدادات'); stap('فاتح',2); look('settings-light')
    stap('النسخة الاحتياطية',4); tap('اختيار ملف'); time.sleep(6); look('picker')
    if not tap('eslamy-backup',tries=2):
        tap('Show roots'); tap('Downloads',last=True); look('picker-downloads'); tap('eslamy-backup')
    time.sleep(3); look('confirm'); tap('استبدال',last=True); time.sleep(3); look('restored')
    print('THEME ROW',sh('sqlite3 /data/data/'+P+"/databases/settings.db \"select * from app_settings\""))
    root(); look('home-after')
for f in (azkar,names,zakat,backup): step(f.__name__,f)
crashes()
