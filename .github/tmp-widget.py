import subprocess, time, re, sys, base64, json, html
import xml.etree.ElementTree as ET
P='com.eslamy.eslamy'; tag=sys.argv[1]; loc=sys.argv[2]
def sh(c):
    try: return subprocess.run(['adb','shell',c],capture_output=True,text=True,timeout=60).stdout
    except subprocess.TimeoutExpired: print('TIMEOUT',c[:80],flush=True); return ''
def shot(n):
    d=subprocess.run(['adb','exec-out','screencap','-p'],capture_output=True).stdout
    open('s.png','wb').write(d)
    j=subprocess.run('convert s.png -resize 720x -quality 80 jpg:-',shell=True,capture_output=True).stdout
    print(f'SHOT-{tag}-{n} '+base64.b64encode(j).decode(),flush=True)
NEW=tag=='api34'
ROOT,CHEV=([.075,.076,.965,.322],[.10,.09,.16,.115]) if NEW else ([.055,.048,.755,.304],[.09,.062,.15,.088])
def px(b): return [int(b[0]*W),int(b[1]*H),int(b[2]*W),int(b[3]*H)]
def wnodes():
    return [('',px(CHEV),'x/eslamy_widget_next'),('',px(ROOT),'x/eslamy_widget_root'),('',px(ROOT),'x/eslamy_widget_primary')]
def nodes():
    for _ in range(3):
        sh('rm -f /sdcard/u.xml; uiautomator dump /sdcard/u.xml'); x=sh('cat /sdcard/u.xml')
        try: root=ET.fromstring(x)
        except Exception: time.sleep(1); continue
        return [((n.get('content-desc') or '')+'|'+(n.get('text') or ''),list(map(int,re.findall(r'\d+',n.get('bounds')))),n.get('resource-id') or '') for n in root.iter('node')]
    return []
def tapb(b): sh(f'input tap {(b[0]+b[2])//2} {(b[1]+b[3])//2}'); time.sleep(3)
def tap(*labels,tries=3,last=False):
    ns=[]
    for _ in range(tries):
        ns=nodes(); m=[b for t,b,_ in ns if any(l in t for l in labels)]
        if m: tapb(m[-1] if last else m[0]); print('tapped',labels,flush=True); return True
        time.sleep(3)
    print('NOT FOUND',labels,[t.replace('\n','/') for t,_,_ in ns if len(t)>1][:40],flush=True); return False
W,H=map(int,re.search(r'(\d+)x(\d+)',sh('wm size')).groups())
def up(): sh(f'input swipe {W//2} {int(H*.7)} {W//2} {int(H*.35)} 400'); time.sleep(1.5)
def stap(label,n=8):
    for _ in range(n):
        if any(label in t for t,_,_ in nodes()): return tap(label)
        up()
    print('NOT FOUND after scroll',label,[t[:40] for t,_,_ in nodes() if len(t)>1][:30],flush=True)
def widget(n):
    ns=[(i.split('/')[-1],t.strip('|')) for t,_,i in wnodes() if 'eslamy_widget' in i and len(t)>1]
    print(f'## {n} @ {sh("date").strip()}:',ns,flush=True); shot(n)
def clock(ms): sh(f'date @{ms//1000}'); time.sleep(4)
def home(): sh('input keyevent HOME'); time.sleep(3)
def step(f):
    print('===',f.__name__,int(time.time()-t0),'s',flush=True)
    try: f()
    except Exception as e: print('SCRIPT ERROR',repr(e),flush=True)
subprocess.run(['adb','root']); time.sleep(5); subprocess.run(['adb','wait-for-device'])
sh('settings put global auto_time 0')
print('LOCALE',sh('getprop persist.sys.locale; getprop persist.sys.timezone; date'))
# Not the emulator's -change-locale: that restarts the system just as the runner uses it
if loc!='en-US':
    sh(f'setprop persist.sys.locale {loc}; stop; sleep 3; start'); time.sleep(40)
subprocess.run(['adb','emu','geo','fix','31.2357','30.0444'])
for _ in range(12):  # changing the locale restarts the system once after boot
    r=subprocess.run(['adb','install','-g','apk/app-release.apk'],capture_output=True,text=True); print(r,flush=True)
    if 'Success' in r.stdout: break
    time.sleep(10)
else: sys.exit('install failed')
time.sleep(10); print('LOCALE',sh('getprop persist.sys.locale'))
sh(f'appops set {P} SCHEDULE_EXACT_ALARM allow'); sh('logcat -c')
def timeline():
    x=html.unescape(sh(f'cat /data/data/{P}/shared_prefs/HomeWidgetPreferences.xml')); m=re.search(r'name="widget_timeline">(.*?)</string>',x,re.S)
    return json.loads(html.unescape(m[1])) if m else None
def add():
    print('TOP',sh('dumpsys activity activities | grep -m3 ResumedActivity'),flush=True)
    sh(f'monkey -p {P} -c android.intent.category.LAUNCHER 1'); time.sleep(40); tap('متابعة بدون إنترنت',tries=2); shot('launched'); print('TOP',sh('dumpsys activity activities | grep -m3 ResumedActivity'),flush=True)
    tap('علامة التبويب 4 من 4',last=True); stap('الإعدادات'); stap('أداة الشاشة الرئيسية'); time.sleep(2); shot('settings')
    ADD=('Add automatically','Add to home','إضافة تلقائي','إضافة إلى الشاشة')
    tap('متنوّع'); shot('pin-dialog'); tap(*ADD,tries=2,last=True); time.sleep(3)
    tap('مواقيت الصلاة'); shot('pin-dialog-prayer'); tap(*ADD,tries=2,last=True); time.sleep(3)
    print('CITY',re.findall(r'name="widget_city[^<]*',sh(f'cat /data/data/{P}/shared_prefs/HomeWidgetPreferences.xml')))
    home(); widget('home')
def nexts(pre=''):
    for k in ('ayah','dua','hijri','prayer'):
        m=[b for _,b,i in wnodes() if i.endswith('eslamy_widget_next')]
        print('next button',m); 
        if m: tapb(m[0])
        widget(pre+'after-next-'+k)
def alarm():
    global D
    D=timeline(); print('days',len(D['days']),D['days'][0]['day'],D['days'][-1]['day'])
    sh(f'am kill {P}'); print('process after kill: ['+sh(f'pidof {P}').strip()+']')
    print(sh(f'dumpsys alarm | grep -A3 "widget.REFRESH" | head -8'))
    now=int(sh('date +%s'))*1000; ts=sorted(t for d in D['days'] for t in d['times']); n=next(t for t in ts if t>now+90000)
    clock(n-25000); widget('before-prayer'); time.sleep(30); widget('after-prayer')
def night():
    day=D['days'][3]; isha=day['times'][4]
    clock(isha+3600_000); widget('after-isha')
def later():
    clock(D['days'][15]['times'][0]+4*3600_000); widget('two-weeks-later')
def dark():
    sh('cmd uimode night yes'); time.sleep(4); widget('dark')
    m=[b for _,b,i in wnodes() if i.endswith('eslamy_widget_next')]
    if m: tapb(m[0]); widget('dark-ayah')
    sh('cmd uimode night no'); time.sleep(3)
def darkall():
    sh('cmd uimode night yes'); time.sleep(5); widget('dark'); nexts()
    sh(f'monkey -p {P} -c android.intent.category.LAUNCHER 1'); time.sleep(6); shot('dark-settings'); home()
def light():
    sh('cmd uimode night no'); time.sleep(5); widget('light-again')
def english():
    global CHEV
    sh(f'monkey -p {P} -c android.intent.category.LAUNCHER 1'); time.sleep(5); sh('input keyevent BACK'); time.sleep(2)
    for _ in range(4): sh(f'input swipe {W//2} {int(H*.35)} {W//2} {int(H*.8)} 300'); time.sleep(1)
    stap('الإنجليزية'); time.sleep(8); shot('en-settings')
    print('RTL',(timeline() or {}).get('rtl'),'CITY',re.findall(r'name="widget_city[^<]*',sh(f'cat /data/data/{P}/shared_prefs/HomeWidgetPreferences.xml')))
    CHEV=[.84,.09,.90,.115] if NEW else [.67,.062,.72,.088]
    home(); widget('en-light'); nexts('en-'); sh('cmd uimode night yes'); time.sleep(5); widget('en-dark')
def resize():
    m=[b for _,b,i in wnodes() if i.endswith('eslamy_widget_root')]; b=m[0]; x,y=(b[0]+b[2])//2,(b[1]+b[3])//2
    sh(f'input swipe {x} {y} {x} {y} 1200'); time.sleep(2); shot('resize-handles')
    sh(f'input swipe {x} {b[3]} {x} {b[1]+(b[3]-b[1])//2-20} 1200'); time.sleep(2); home(); widget('short')
    for k in range(3):
        for i in range(1,10): sh(f'am broadcast -n {P}/.EslamyWidgetProvider -a com.eslamy.eslamy.widget.NEXT --ei appWidgetId {i}')
    time.sleep(3); widget('short-prayer')
def taps():
    m=[b for _,b,i in wnodes() if i.endswith('eslamy_widget_primary')]
    if m: tapb(m[0]); time.sleep(12); shot('opened')
t0=time.time()
for f in (add,darkall,light,english): step(f)
print('CRASHES:', sh('logcat -d | grep -E "FATAL EXCEPTION|E flutter|Uncaught error|Widget sync failed|Couldn.t add widget|RemoteViews|ActionException|refresh failed" | cut -c1-300 | tail -30') or 'none',flush=True)
print('TRACES',sh('logcat -d -b crash | cut -c1-240 | head -120'),flush=True)
print('ANRS',sh('logcat -d | grep -A12 "ANR in" | cut -c1-240 | head -60'),flush=True)
