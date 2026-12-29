import sys; sys.argv=['x','voices']
exec(open('.github/tmp-media.py').read().split('# MAIN')[0])
import datetime as dt, json, html, os, hashlib
def adb(*a): return subprocess.run(['adb',*a],capture_output=True,text=True).stdout
def root(): adb('root'); time.sleep(5); adb('wait-for-device')
root(); sh('settings put global auto_time 0'); sh('setprop persist.sys.timezone Africa/Cairo')
print(adb('install','-g','apk/app-release.apk'))
sh(f'appops set {P} SCHEDULE_EXACT_ALARM allow'); sh(f'appops set {P} SYSTEM_ALERT_WINDOW allow'); sh('settings put secure location_mode 3')
adb('emu','geo','fix','31.2357','30.0444'); sh('logcat -c')
def look(n): print('##',n,[t.replace('\n','/').strip('|')[:70] for t,_,_ in nodes() if len(t)>1][:40],flush=True); shot(n)
def back(): sh('input keyevent BACK'); time.sleep(2)
def crashes(): print('CRASHES:', sh('logcat -d | grep -E "FATAL EXCEPTION|E flutter|overflowed|Adhan (scheduling|download|preview) failed|ANR in com.ahmedelemey.eslamy" | cut -c1-300 | tail -30') or 'none',flush=True)
def files(): return sh(f'ls -l /data/data/{P}/files/adhan')
def sched():
    x=html.unescape(sh(f'cat /data/data/{P}/shared_prefs/scheduled_notifications.xml')); i=x.find('[{'); 
    try: return json.JSONDecoder().raw_decode(x[i:])[0]
    except Exception as e: print('PARSE',e,x[:300]); return []
def adhans(): return sorted([(a['scheduledDateTime'][:19],a['id'],a['channelId'],a.get('sound')) for a in sched() if 3000<=a['id']<3100])
def channels(): return sorted(set(re.findall(r"mId='(adhan_[^']*)'.*?mName=([^,]*),.*?mSound=([^,]*).*?(mDeleted=\w+)",sh('dumpsys notification --noredact'))))
def setclock(t): sh('date '+t.strftime('%m%d%H%M%Y.%S')); sh('am broadcast -a android.intent.action.TIME_SET'); print('clock',sh('date').strip(),flush=True)
def sounding():
    d=sh('dumpsys audio'); i=d.find('PlaybackActivityMonitor'); 
    return [l.strip()[:230] for l in d[i:].split('\n') if 'state:started' in l and 'USAGE_ALARM' in l]
def fire(tag,entry,checks):
    t=dt.datetime.fromisoformat(entry[0]); print('=== FIRE',tag,entry,flush=True); sh('logcat -c')
    setclock(t-dt.timedelta(seconds=12)); t0=time.time(); 
    for c in checks:
        time.sleep(max(0,12+c-(time.time()-t0))); print(f'  +{c}s',sh('date +%T').strip(),'SOUNDING' if sounding() else 'silent',sounding()[:1],flush=True)
    print('  posted:',sh("dumpsys notification --noredact | grep -E 'NotificationRecord.*"+P+"' | cut -c1-220").strip(),flush=True)
    print('  errors:',sh('logcat -d | grep -iE "RingtonePlayer|AdhanSoundProvider|FileNotFound|SecurityException|Failed to (open|play)" | cut -c1-260 | tail -8').strip() or 'none',flush=True)
    sh('service call notification 1'); sh('cmd statusbar expand-notifications'); time.sleep(2); shot('shade-'+tag); sh('cmd statusbar collapse')
launch(45); look('first-open'); print('PROMPT ON OPEN?',any('أصوات المؤذنين' in t for t,_,_ in nodes()),flush=True); tap('الصلاة',last=True); tap('إشعارات الصلاة'); look('page')

def low(label,last=False):
    # the card is one node: its link is at the bottom
    m=[b for t,b,_ in nodes() if label in t]
    if not m: print('NOT FOUND',label,flush=True); return
    b=(m[-1] if last else m[0]); sh(f'input tap {(b[0]+b[2])//2} {b[3]-30}'); time.sleep(3)
def pick(label):
    for _ in range(3):
        m=[b for t,b,_ in nodes() if label in t]
        if m and m[0][3]-m[0][1]>30: x=(m[0][0]+m[0][2])//2; sh(f'input tap {x} {(m[0][1]+m[0][3])//2}'); time.sleep(3); print('picked',label,flush=True); return
        sh('input swipe 160 560 160 400 300'); time.sleep(1.5)
    print('NOT FOUND',label,[(t[:30],b) for t,b,_ in nodes() if len(t)>1],flush=True)
low('صوت الأذان'); look('sheet'); print([(t[:40],b) for t,b,_ in nodes() if len(t)>1],flush=True)
pick('منصور الزهراني'); look('asks'); tap('ليس الآن'); look('refused'); print('files after no:',files() or 'none',flush=True)
pick('منصور الزهراني'); m=[b for t,b,_ in nodes() if t.strip('|')=='تنزيل']; print('agree',m); tapb(m[0]); time.sleep(40); look('chosen'); print('files after yes:',files(),flush=True)
subprocess.run(['adb','pull',f'/data/data/{P}/files/adhan','pulled'])
pick('مشاري العفاسي (٢)'); look('second-no-question')
def started(): return [l.strip()[:160] for l in sh('dumpsys audio').split('\n') if 'state:started' in l][:2]
pv=[b for t,b,_ in nodes() if 'معاينة' in t and b[3]-b[1]<80]; print('preview buttons',pv)
if pv:
    tapb(pv[0]); print('preview bundled',started()); shot('previewing')
    tapb(pv[1]); time.sleep(2); print('preview downloaded',started()); 
    st=[b for t,b,_ in nodes() if 'إيقاف' in t and b[3]-b[1]<80]; print('stop buttons',len(st)); [tapb(b) for b in st[-1:]]; print('after stop',started(),flush=True)
pick('منصور الزهراني'); look('chosen'); back(); look('page-general-zahrani')
sh('input swipe 160 500 160 150 300'); time.sleep(2); look('page-scrolled'); print([(t[:60],b) for t,b,_ in nodes() if len(t)>1],flush=True)
m=[b for t,b,_ in nodes() if t.startswith('منصور الزهراني · أذان كامل') and b[3]-b[1]<70]; print('links',m); tapb(m[0])
look('which-sheet')
if any('مثل باقي' in t for t,_,_ in nodes()): pick('مثل باقي'); pick('تكبير فقط'); pick('أحمد النفيس'); look('own')
back(); look('page-own'); crashes()
a=adhans(); print('SCHEDULED',len(a),*a[:7],sep='\n',flush=True); print('CHANNELS',*channels(),sep='\n',flush=True)
own=[e for e in a if 'takbeer' in e[2]]; gen=[e for e in a if 'zahrani_full' in e[2]]
sh('input keyevent HOME'); sh(f'am kill {P}'); sh('svc wifi disable; svc data disable')
day=sorted(own)[1][0][:10]
fire('own-takbeer',sorted(own)[1],[4,12,40])
fire('general-full',[e for e in gen if e[0]>sorted(own)[1][0]][0],[4,40,100])

sh(f'mv /data/data/{P}/files/adhan /data/data/{P}/files/adhan-away')
nxt=lambda l,t: [e for e in l if e[0]>t][0]
f1=nxt(gen,sorted(own)[2][0]); fire('missing-file-full',f1,[4,40])
f2=nxt(own,f1[0]); fire('missing-file-takbeer',f2,[4,40])
sh(f'mv /data/data/{P}/files/adhan-away /data/data/{P}/files/adhan'); print(files())
def alarms(): return len(re.findall(r'\* ?RTC_WAKEUP.*eslamy|RTC_WAKEUP #\d+: Alarm.*eslamy',sh('dumpsys alarm')))
def diag(n): print('--',n,'alarms',alarms(),'| pending',len(sched()),'|',sh(f'cmd appops get {P} SCHEDULE_EXACT_ALARM').strip(),'| tz',sh('getprop persist.sys.timezone').strip(),'|',sh('date').strip(),'| stopped',re.findall(r'stopped=\w+',sh('dumpsys package '+P))[:1],flush=True)
sh('cmd appops write-settings'); sh('sync'); time.sleep(5); diag('before reboot')
print('REBOOT'); adb('reboot'); time.sleep(20); adb('wait-for-device')
for _ in range(60):
    if sh('getprop sys.boot_completed').strip()=='1': break
    time.sleep(3)
root(); diag('booted')
for _ in range(3): time.sleep(30); diag('waiting')
print(sh('logcat -d | grep -iE "eslamy|flutterlocalnot|ExactAlarm" | cut -c1-260 | tail -40'),flush=True)
sh('settings put global auto_time 0'); sh('cmd alarm set-timezone Africa/Cairo'); sh('service call alarm 3 s16 Africa/Cairo'); sh('input keyevent 82'); time.sleep(5); diag('tz set')
fire('after-reboot-full',nxt(gen,f2[0]),[4,40,100]); diag('end')
crashes()
