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
# MAIN
subprocess.run(['adb','install','-g','apk/app-release.apk'])
sh(f'appops set {P} SCHEDULE_EXACT_ALARM allow'); sh('locksettings set-disabled false'); sh('logcat -c'); launch(40)
def openq(name):
    tap('القرآن'); tap(name,tries=1) or (tap('إعادة المحاولة',tries=1),time.sleep(10),tap(name)); time.sleep(8)
if which=='timer':
    openq('Al-Baqara'); tap('تشغيل صوت السورة'); time.sleep(10); launch(3); tap('البقرة',last=True); tap('مؤقت النوم'); shot('sheet'); tap('بعد 15'); shot('on'); media('timer started'); sh('input keyevent SLEEP')
    time.sleep(13*60); media('~13.5 min (expect playing)'); time.sleep(150); media('~16 min (expect paused)'); sys.exit()
openq('Al-Baqara'); tap('تشغيل صوت السورة'); time.sleep(12); tap('البقرة',last=True); tap('سرعة التلاوة'); shot('speed'); tap('1.25'); time.sleep(4); media('speed 1.25'); shot('speed-on')
sh('input keyevent HOME'); time.sleep(4); shot('home'); sh('cmd statusbar expand-notifications'); time.sleep(4); shot('shade'); sh('cmd statusbar collapse'); media('final apk, at home')
key('pause'); media('paused from system'); key('play'); time.sleep(3); media('played from system')
print('CRASHES:', sh('logcat -d | grep -E "FATAL EXCEPTION|E flutter|icon resource" | cut -c1-300 | tail') or 'none')
