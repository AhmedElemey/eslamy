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

def look(n):
    ns=[t.replace('\n','/').strip('|') for t,_,_ in nodes() if len(t)>1]
    print(f'## {n}: {len(ns)}',[t[:80] for t in ns[:24]],flush=True); shot(n)
def back(k=1):
    for _ in range(k): sh('input keyevent BACK'); time.sleep(1.5)
def up(): sh('input swipe 160 480 160 200 300'); time.sleep(1.5)
def front(): return P in sh('dumpsys activity activities | grep -m1 topResumedActivity')
def tab(i):
    for _ in range(6):
        if not front(): print('!! LEFT THE APP',flush=True); launch(12); tap('متابعة بدون إنترنت',tries=1)
        m=[b for t,b,_ in nodes() if f'علامة التبويب {i} من 4' in t]
        if m: tapb(m[-1]); return
        back()
    print('NO TAB BAR',i,flush=True)
def stap(label,wait=3,n=6,last=False):
    for _ in range(n):
        if any(label in t for t,_,_ in nodes()): r=tap(label,last=last); time.sleep(wait); return r
        up()
    print('NOT FOUND after scroll',label,[t[:40] for t,_,_ in nodes() if len(t)>1][:24],flush=True); return False
def more(label):
    tab(4)
    for _ in range(3): sh('input swipe 160 200 160 500 200')
    time.sleep(1); return stap(label)
def exact(label):
    m=[b for t,b,_ in nodes() if label in re.split(r'[|\n]',t)]; print('exact',label,len(m),flush=True)
    if m: tapb(m[0])
def step(n,f):
    print('=== '+n,flush=True)
    try: f()
    except Exception as e: print('SCRIPT ERROR',n,repr(e),flush=True)
def crashes(): print('CRASHES:', sh('logcat -d | grep -E "FATAL EXCEPTION|E flutter|Uncaught error|overflowed|Adhan scheduling failed|ANR in com.eslamy" | cut -c1-300 | tail -30') or 'none',flush=True)
def start(): launch(35); tap('متابعة بدون إنترنت',tries=3); time.sleep(2)
subprocess.run(['adb','root']); time.sleep(5); subprocess.run(['adb','wait-for-device'])
subprocess.run(['adb','install','-g','old/app.apk'])
sh(f'appops set {P} SCHEDULE_EXACT_ALARM allow'); subprocess.run(['adb','emu','geo','fix','31.2357','30.0444'])
sh('logcat -c'); launch(45); look('old-home'); more('الحفظ'); time.sleep(8); look('old-hifz')
m=[b for _,b,c in nodes() if 'CheckBox' in c]; print(len(m),'checkboxes'); [tapb(b) for b in m[:1]]; look('old-hifz-marked')
print('OLD',sh('dumpsys package '+P+' | grep versionCode').strip())
print('UPGRADE',subprocess.run(['adb','install','-r','-g','apk/app-release.apk'],capture_output=True,text=True))
print('NEW',sh('dumpsys package '+P+' | grep versionCode').strip(),flush=True)
sh('svc wifi disable; svc data disable'); time.sleep(4); start(); look('home'); more('الحفظ'); look('hifz-carried-over')
def scheduled(): return len(re.findall('scheduledDateTime&quot;',sh(f'cat /data/data/{P}/shared_prefs/scheduled_notifications.xml')))
print('SCHEDULED ALERTS',scheduled(),flush=True)
def prayers():
    tab(1); tap('الفجر',last=True); look('home-marked'); tap('صلوات',tries=1); time.sleep(2); look('tracker'); tap('فاتتني',tries=1); up(); look('tracker2'); up(); look('tracker3')
def khatma():
    tab(1); stap('الختمة'); up(); tap('ابدأ الختمة'); tap('اقرأ ورد اليوم'); time.sleep(3); sh('input swipe 60 350 280 350 200'); time.sleep(2); sh('input swipe 60 350 280 350 200'); time.sleep(2); back(); look('khatma')
def hifz():
    more('الحفظ'); tap('ٱلْفَاتِحَةِ'); m=[b for _,b,c in nodes() if 'CheckBox' in c]; [tapb(b) for b in m[:2]]; back(); look('hifz')
def bookmark():
    tab(2); exact('صفحة'); exact('2'); time.sleep(2); tap('ٱلْكِتَٰبُ'); time.sleep(3); tap('حفظ علامة'); look('bookmark'); tab(2); tap('الآيات المحفوظة'); look('bookmarks')
def pages():
    more('أسماء الله'); look('names'); more('حاسبة الزكاة'); look('zakat'); more('رمضان والإمساكية'); look('ramadan'); more('الأدعية'); look('azkar'); tab(4); look('more'); tab(3); look('prayer')
def backup():
    more('الإعدادات'); stap('النسخة الاحتياطية'); look('backup'); tap('حفظ ملف'); time.sleep(5)
    sh('mkdir -p /sdcard/Download; cp $(ls /data/data/'+P+'/cache/eslamy-backup-*.json | head -1) /sdcard/Download/eslamy-backup.json; chmod 666 /sdcard/Download/eslamy-backup.json')
    print('FILE',sh('cat /sdcard/Download/eslamy-backup.json')[:2500],flush=True)
    sh('content call --uri content://media --method scan_volume --arg external_primary'); time.sleep(2)
    # a fresh phone: wipe the app, then bring the file back
    print('CLEAR',sh('pm clear '+P)); [sh(f'pm grant {P} android.permission.{x}') for x in ('ACCESS_FINE_LOCATION','ACCESS_COARSE_LOCATION','POST_NOTIFICATIONS')]
    sh(f'appops set {P} SCHEDULE_EXACT_ALARM allow'); start(); look('fresh-home')
    more('الإعدادات'); stap('النسخة الاحتياطية'); tap('اختيار ملف'); time.sleep(5)
    if not tap('eslamy-backup',tries=2): tap('Show roots'); tap('Downloads',last=True); tap('eslamy-backup')
    time.sleep(3); look('confirm'); tap('استبدال',last=True); time.sleep(4); look('restored')
    tab(1); look('home-restored'); tab(2); tap('الآيات المحفوظة'); look('bookmarks-restored'); more('الحفظ'); look('hifz-restored')
    print('SCHEDULED ALERTS',scheduled(),flush=True)
for f in (prayers,khatma,bookmark,pages,backup): step(f.__name__,f)
crashes()
