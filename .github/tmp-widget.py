import subprocess, time, re, sys, base64, json, html
import xml.etree.ElementTree as ET
P='com.ahmedelemey.eslamy'; tag=sys.argv[1]; loc=sys.argv[2]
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
        ns=nodes(); m=[b for t,b,_ in ns if any(l in t if '|' not in l else t.strip('|')==l.strip('|') for l in labels)]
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
def inst(f,*o):
    for _ in range(12):
        r=subprocess.run(['adb','install','-g',*o,f],capture_output=True,text=True); print(f,r.stdout,r.stderr,flush=True)
        if 'Success' in r.stdout: return
        time.sleep(10)
    sys.exit('install failed')
mode=sys.argv[3]; upgrade=mode=='up'
inst('old/app.apk' if upgrade else 'apk/app-release.apk')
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
    tap('متنوّع|','|متنوّع'); shot('pin-dialog'); tap(*ADD,tries=2,last=True); time.sleep(3)
    tap('مواقيت الصلاة|','|مواقيت الصلاة'); shot('pin-dialog-prayer'); tap(*ADD,tries=2,last=True); time.sleep(3)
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
    sh(f'monkey -p {P} -c android.intent.category.LAUNCHER 1'); time.sleep(5); tap('علامة التبويب 4 من 4',last=True); stap('الإعدادات'); time.sleep(2)
    for _ in range(4): sh(f'input swipe {W//2} {int(H*.35)} {W//2} {int(H*.8)} 300'); time.sleep(1)
    stap('الإنجليزية'); time.sleep(8); shot('en-settings')
    print('RTL',(timeline() or {}).get('rtl'),'CITY',re.findall(r'name="widget_city[^<]*',sh(f'cat /data/data/{P}/shared_prefs/HomeWidgetPreferences.xml')))
    home(); sh('cmd uimode night yes'); time.sleep(4)
def resize():
    m=[b for _,b,i in wnodes() if i.endswith('eslamy_widget_root')]; b=m[0]; x,y=(b[0]+b[2])//2,(b[1]+b[3])//2
    sh(f'input swipe {x} {y} {x} {y} 1200'); time.sleep(2); shot('resize-handles')
    sh(f'input swipe {x} {b[3]} {x} {b[1]+(b[3]-b[1])//2-20} 1200'); time.sleep(2); home(); widget('short')
    for k in range(3):
        for i in range(1,10): sh(f'am broadcast -n {P}/com.eslamy.eslamy.EslamyWidgetProvider -a com.eslamy.eslamy.widget.NEXT --ei appWidgetId {i}')
    time.sleep(3); widget('short-prayer')
def taps():
    m=[b for _,b,i in wnodes() if i.endswith('eslamy_widget_primary')]
    if m: tapb(m[0]); time.sleep(12); shot('opened')
def opens():
    for k in range(5):
        sh(f'am force-stop {P}'); time.sleep(2); print('OPEN',k,sh(f'am start -W -n {P}/com.eslamy.eslamy.MainActivity').replace('\n',' '),flush=True); time.sleep(12); print('ON SCREEN',[t for t,_,_ in nodes() if len(t)>1][:4],flush=True)
    shot('opens')
def upgraded():
    sh(f'monkey -p {P} -c android.intent.category.LAUNCHER 1'); time.sleep(40); shot('old'); print('OLD',sh(f'dumpsys package {P} | grep versionCode').strip())
    inst('apk/app-release.apk','-r'); print('NEW',sh(f'dumpsys package {P} | grep versionCode').strip(),flush=True)

KIND={'prayer':'الصلاة القادمة','ayah':'آية اليوم','dua':'دعاء اليوم','hijri':'التاريخ الهجري'}
def raw():
    for _ in range(3):
        sh('rm -f /sdcard/u.xml; uiautomator dump /sdcard/u.xml'); x=sh('cat /sdcard/u.xml')
        try: return list(ET.fromstring(x).iter('node'))
        except Exception: time.sleep(1)
    return []
def bb(n): return list(map(int,re.findall(r'\d+',n.get('bounds'))))
def app(): sh(f'monkey -p {P} -c android.intent.category.LAUNCHER 1'); time.sleep(3)
def switch(k):
    for _ in range(3): sh(f'input swipe {W//2} {int(H*.35)} {W//2} {int(H*.85)} 250')
    time.sleep(1.5)
    for _ in range(7):
        ns=raw(); sw=[bb(n) for n in ns if 'Switch' in (n.get('class') or '') or n.get('checkable')=='true']
        # the whole card is one switch for screen readers; the finger has to hit the switch itself
        for n in ns:
            b=bb(n); t=(n.get('content-desc') or '')+(n.get('text') or '')
            if n.get('checkable')=='true' and t.startswith(KIND[k]) and b[1]>290 and b[1]+130<H*.9:
                sh(f'input tap {b[0]+127} {b[1]+108}'); print('switched',k,b,n.get('checked'),flush=True); return True
        sh(f'input swipe {W//2} {int(H*.65)} {W//2} {int(H*.4)} 500'); time.sleep(1.2)
    print('NO SWITCH',k,[(n.get('content-desc'),n.get('class'),n.get('checkable')) for n in ns][:40],flush=True); shot('noswitch-'+k)
def prefs(): 
    print('  prefs',re.findall(r'widget_enabled_kinds">([^<]*)',sh(f'cat /data/data/{P}/shared_prefs/HomeWidgetPreferences.xml')),re.findall(r'name="([^"]*)"[^>]*>([^<]*)<',sh(f'cat /data/data/{P}/shared_prefs/eslamy_widget_rotation.xml')),flush=True)
def change(n,k,wait=1.2):
    app(); switch(k); time.sleep(wait)
    if wait: shot(n+'-app'); print('  switches',[((n_.get('content-desc') or n_.get('text') or '')[:12],n_.get('checked')) for n_ in raw() if 'Switch' in (n_.get('class') or '') or n_.get('checkable')=='true'],flush=True)
    sh('input keyevent HOME'); time.sleep(2.5); shot(n); print('##',n,flush=True); prefs()
def toggles():
    change('1-prayer-off','prayer'); change('2-ayah-off','ayah'); change('3-dua-off','dua'); change('4-last-kept','hijri')
    change('5-ayah-on','ayah'); change('6-prayer-on','prayer'); change('7-hijri-off','hijri'); change('8-dua-on','dua'); change('8b-quick','dua',0)
    app(); shot('settings-now'); sh('input keyevent HOME'); time.sleep(2); sh(f'am kill {P}'); print('killed',sh(f'pidof {P}'))
    for i in range(3): tapb(px(CHEV)); shot(f'9-next-{i}'); prefs()
def upnew():
    print('OLD',sh(f'dumpsys package {P} | grep versionCode').strip()); inst('apk/app-release.apk','-r'); print('NEW',sh(f'dumpsys package {P} | grep versionCode').strip(),flush=True)
    time.sleep(4); shot('upgraded')
    app(); time.sleep(8)
    tap('علامة التبويب 4 من 4',last=True); stap('الإعدادات'); stap('أداة الشاشة الرئيسية'); time.sleep(2)
D2=.267 if NEW else .277
def at(second,back,rtl=True):
    top=ROOT[1]*H+(D2*H if second else 0); y=top+24*2.75
    if second and NEW: # one row high: the arrows are on the two sides
        x=ROOT[0]*W+13*2.75 if back!=rtl else ROOT[2]*W-13*2.75
        return [int(x),int(top+45*2.75)]*2
    d=13+15+(30 if back==rtl else 0)
    x=ROOT[0]*W+d*2.75 if rtl else ROOT[2]*W-(13+15+(0 if back==rtl else 30))*2.75
    return [int(x),int(y),int(x),int(y)]
def arrows(rtl=True,n=''):
    shot(n+'arrows-start'); prefs()
    for w in (0,1):
        for i,back in enumerate((False,False,True,True,True)):
            tapb(at(w,back if rtl else back,rtl)); shot(f'{n}w{w+1}-{i}-'+('back' if back else 'next')); print('##',n,'widget',w+1,'back' if back else 'next',flush=True); prefs()
def gallery(n=''):
    app(); time.sleep(12)
    for p in range(3):
        sh(f'am start -S -n {P}/com.eslamy.eslamy.TmpGallery --ei page {p}'); time.sleep(3); shot(f'{n}gallery-{p}')
    home()
def live():
    sh(f'am kill {P}'); time.sleep(1); print('killed',sh(f'pidof {P}')); arrows()
def eng():
    english(); arrows(False,'en-'); gallery('en-dark-')
    print('SIZES',sh("dumpsys appwidget | grep -iE 'appWidgetMaxHeight|options' | head")[:600])
def en2():
    english(); gallery('en-dark-')

def frames(n,count,gap):
    """Both widgets every [gap] seconds, on one sheet, with the time of each."""
    t=time.time()
    for i in range(count):
        time.sleep(max(0,t+i*gap-time.time()))
        at=time.time()-t
        d=subprocess.run(['adb','exec-out','screencap','-p'],capture_output=True).stdout
        open(f'f{i:02}.png','wb').write(d)
        subprocess.run(f"convert f{i:02}.png -crop {W}x{int(H*.56)}+0+{int(H*.05)} +repage -resize 300x -gravity south -background white -splice 0x18 -pointsize 14 -annotate +0+1 '{at:.1f}s' f{i:02}.jpg",shell=True)
    j=subprocess.run('montage f??.jpg -tile 6x -geometry +4+4 -quality 75 jpg:-; rm -f f??.*',shell=True,capture_output=True).stdout
    print(f'SHOT-{tag}-{n} '+base64.b64encode(j).decode(),flush=True)
def choose(label,n):
    app(); time.sleep(1)
    for _ in range(3): sh(f'input swipe {W//2} {int(H*.35)} {W//2} {int(H*.85)} 250')
    time.sleep(1.5); ok=tap(label); shot('chosen-'+n)
    print('  saved',re.findall(r'widget_turn_seconds">([^<]*)',sh(f'cat /data/data/{P}/shared_prefs/HomeWidgetPreferences.xml')))
    sh('input keyevent HOME'); time.sleep(1)
def default30(): frames('default30',10,8)
def ten():
    choose('10 ثوانٍ','10'); sh(f'am kill {P}'); print('killed ['+sh(f'pidof {P}').strip()+']')
    frames('ten',18,3); print('pid afterwards ['+sh(f'pidof {P}').strip()+']'); prefs()
def arrow_then_turn():
    # after it has turned by itself: next and back must start from what is on screen
    for back in (False,True):
        n='back' if back else 'next'
        time.sleep(12); shot('before-'+n); tapb(at(0,back)); prefs(); frames('after-'+n,8,2)
def screen_off():
    sh('input keyevent SLEEP'); time.sleep(40); sh('input keyevent WAKEUP; wm dismiss-keyguard'); time.sleep(3); frames('after-sleep',8,4)
def off():
    choose('إيقاف','off'); frames('off',9,5); tapb(at(0,False)); prefs(); frames('off-after-next',6,4)
def minute(): choose('دقيقة','60'); frames('minute',10,8)
def single():
    choose('10 ثوانٍ','10b')
    app(); time.sleep(3)
    for k in ('prayer','dua','hijri'): switch(k); time.sleep(2)
    home(); prefs(); frames('single',12,2)
    app(); switch('dua'); time.sleep(1); home(); prefs(); frames('two',12,3)
def tapping():
    time.sleep(1); tapb(px([ROOT[0]+.3,ROOT[1]+.1,ROOT[2]-.3,ROOT[3]-.05])); time.sleep(8); shot('opened'); home()
def redraw():
    sh(f'am broadcast -n {P}/com.eslamy.eslamy.EslamyWidgetProvider -a com.eslamy.eslamy.widget.REFRESH'); frames('redraw',6,2)
def darkmode():
    sh('cmd uimode night yes'); time.sleep(4); frames('dark',9,8)
def nav():
    app(); time.sleep(10); tap('علامة التبويب 4 من 4',last=True); stap('الإعدادات'); stap('أداة الشاشة الرئيسية'); time.sleep(2); shot('nav')
t0=time.time()
for f in {'up':(add,upnew,default30,nav,ten,off,tapping),'new':(add,alarm,ten,arrow_then_turn,off,tapping)}[mode]: step(f)
print('CRASHES:', sh('logcat -d | grep -E "FATAL EXCEPTION|E flutter|Uncaught error|Widget sync failed|Couldn.t add widget|RemoteViews|ActionException|refresh failed" | cut -c1-300 | tail -30') or 'none',flush=True)
print('TRACES',sh('logcat -d -b crash | cut -c1-240 | head -120'),flush=True)
print('ANRS',sh('logcat -d | grep -A12 "ANR in" | cut -c1-240 | head -60'),flush=True)
