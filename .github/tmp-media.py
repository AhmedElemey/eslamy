import subprocess, time, re, sys, base64
import xml.etree.ElementTree as ET
P='com.eslamy.eslamy'; which=sys.argv[1]
def sh(c):
    return subprocess.run(['adb','shell',c],capture_output=True,text=True).stdout
def shot(n):
    d=subprocess.run(['adb','exec-out','screencap','-p'],capture_output=True).stdout
    open('s.png','wb').write(d)
    j=subprocess.run('convert s.png -resize 480x -quality 60 jpg:-',shell=True,capture_output=True).stdout
    print(f'SHOT-{which}-{n} '+base64.b64encode(j).decode(),flush=True)
def nodes():
    for _ in range(4):
        sh('uiautomator dump /sdcard/u.xml'); x=sh('cat /sdcard/u.xml')
        try: root=ET.fromstring(x)
        except Exception: time.sleep(2); continue
        out=[]
        for n in root.iter('node'):
            t=(n.get('content-desc') or '')+'|'+(n.get('text') or '')
            b=list(map(int,re.findall(r'\d+',n.get('bounds'))))
            out.append((t,b))
        return out
    return []
def tap(label,exact=False,tries=5):
    for _ in range(tries):
        ns=nodes()
        for t,b in ns:
            parts=[q.strip() for q in re.split(r'[|\n]',t)]
            if (label in parts) if exact else (label in t):
                sh(f'input tap {(b[0]+b[2])//2} {(b[1]+b[3])//2}'); print('tapped',label,b,flush=True); time.sleep(3); return True
        time.sleep(3)
    print('NOT FOUND',label,[t.replace('\n','/') for t,_ in ns if len(t)>1][:60],flush=True); return False
def media(tag):
    d=sh('dumpsys media_session'); i=d.find('package='+P)
    print(f'--- {tag}: session',[l.strip()[:220] for l in d[i:i+3000].split('\n') if re.search(r'state=Playback|metadata|active=',l)][:4] if i>=0 else 'NONE')
    n=sh('dumpsys notification --noredact')
    rec=[l.strip()[:200] for l in n.split('\n') if 'NotificationRecord' in l and P in l]
    print('notifications:',rec); print('MEDIA NOTIFICATION:', 'YES' if any('com.eslamy.eslamy.audio' in l for l in n.split('\n') if 'NotificationRecord' in l or 'channel=' in l) else 'no',flush=True)
    s=sh('dumpsys activity services '+P); print('AudioService foreground:',re.findall(r'isForeground=\S+',s[s.find('AudioService'):])[:1],flush=True)
subprocess.run(['adb','install','-g','apk/app-release.apk'])
sh(f'appops set {P} SCHEDULE_EXACT_ALARM allow')
sh('settings put global heads_up_notifications_enabled 0'); sh('locksettings set-disabled false')
sh('logcat -c'); sh(f'monkey -p {P} -c android.intent.category.LAUNCHER 1'); time.sleep(40)
shot('home')
print('NET',sh('ping -c1 -W3 8.8.8.8 | tail -2; ping -c1 -W3 api.alquran.cloud | tail -2; getprop net.dns1'))
print('HOME',[t.replace('\n','/') for t,_ in nodes() if len(t)>1][:50])
tap('القرآن') ; shot('quran')
tap('البقرة',tries=1) or [tap('إعادة المحاولة',tries=1),time.sleep(10),tap('البقرة')]; time.sleep(8); shot('surah')
tap('تشغيل'); time.sleep(8); tap('ليس الآن',tries=2); time.sleep(12); shot('playing'); media('playing')
sh('input keyevent HOME'); time.sleep(4); media('after home'); 
sh('cmd statusbar expand-notifications'); time.sleep(4); shot('shade'); sh('cmd statusbar collapse')
sh('input keyevent SLEEP'); time.sleep(3); sh('input keyevent WAKEUP'); time.sleep(3); shot('lock'); media('locked')
sh('wm dismiss-keyguard'); time.sleep(2)
if which=='fixed':
    sh('cmd media_session dispatch pause'); time.sleep(3); media('paused by media button')
    sh('cmd media_session dispatch play'); time.sleep(4); media('resumed by media button')
    sh(f'monkey -p {P} -c android.intent.category.LAUNCHER 1'); time.sleep(4)
    shot('mini'); tap('سورة البقرة',exact=True,tries=1) or tap('البقرة',tries=1); time.sleep(2); shot('nowplaying')
    # seek forward, then switch reciter: must continue near the same place
    w,h=map(int,re.findall(r'(\d+)x(\d+)',sh('wm size'))[-1])
    s=[b for t,b in nodes() if '%' in t]; print('slider',s)
    if s: b=s[0]; sh(f'input tap {(b[0]+b[2])//2} {(b[1]+b[3])//2}')
    time.sleep(12); media('seeked to middle'); shot('seeked')
    tap('تغيير القارئ'); shot('picker'); tap('مشاري راشد العفاسي'); time.sleep(20); media('new reciter while playing'); shot('newreciter')
    sh('cmd media_session dispatch pause'); time.sleep(2)
    tap('تغيير القارئ'); shot('picker2'); tap('سعد الغامدي'); time.sleep(6); media('new reciter while paused')
    sh('cmd media_session dispatch play'); time.sleep(20); media('played after paused change'); shot('final')
if which=='fixed':
    tap('سرعة التلاوة',tries=2); shot('speed'); tap('1.25×',tries=2); time.sleep(3); media('speed 1.25')
    tap('مؤقت النوم',tries=2); shot('sleep'); tap('بعد 15',tries=2); time.sleep(2); shot('options-on')
    sh('input keyevent BACK'); time.sleep(2); shot('back'); sh('cmd media_session dispatch pause'); time.sleep(3)
    sh(f'am force-stop {P}'); sh(f'monkey -p {P} -c android.intent.category.LAUNCHER 1'); time.sleep(15); shot('relaunch')
    tap('كمّل الاستماع',tries=3); time.sleep(20); media('resumed after restart'); shot('resumed')
print(sh('logcat -d | grep -iE "flutter |E AndroidRuntime|IllegalArg|icon resource" | tail -40'))
