# Old and new app side by side, then the backup moved from the old one to the new one.
import sys; sys.argv=['x','together']
exec(open('.github/tmp-media.py').read().split('# MAIN')[0])
NEW,OLD=P,'com.eslamy.eslamy'
def adb(*a): return subprocess.run(['adb',*a],capture_output=True,text=True)
adb('root'); time.sleep(5); adb('wait-for-device')
W,H=map(int,re.search(r'(\d+)x(\d+)',sh('wm size')).groups())
def use(p): global P; P=p; launch(30 if p not in seen else 6); seen.add(p)
seen=set()
def install(f):
    for _ in range(8):
        r=adb('install','-g',f); print(f,r.stdout.strip(),r.stderr.strip(),flush=True)
        if 'Success' in r.stdout: return
        time.sleep(8)
    sys.exit('install failed')
def scroll_to(*labels,down=True):
    for _ in range(9):
        if any(l in t for t,_,_ in nodes() for l in labels): return any(tap(l,tries=1) for l in labels)
        a,b=(.7,.35) if down else (.35,.7)
        sh(f'input swipe {W//2} {int(H*a)} {W//2} {int(H*b)} 400'); time.sleep(1.5)
    print('NOT FOUND after scroll',labels,[t[:30] for t,_,_ in nodes() if len(t)>1][:30],flush=True); return False
def settings(): tap('علامة التبويب 4 من 4',last=True); scroll_to('الإعدادات')
def has(*l): return any(x in t for t,_,_ in nodes() for x in l)
install('old/app-release.apk'); install('apk/app-release.apk')
print('INSTALLED',sorted(l for l in sh('pm list packages').split() if 'eslamy' in l))
print('PROVIDERS',sorted(set(re.findall(r'\[(com\.[a-z.]*eslamy\.adhan)\]',sh('dumpsys package providers')))),flush=True)
for p in (OLD,NEW): sh(f'appops set {p} SCHEDULE_EXACT_ALARM allow; appops set {p} SYSTEM_ALERT_WINDOW allow')
sh('logcat -c')
use(OLD); settings(); scroll_to('الإنجليزية'); time.sleep(6); shot('old-english'); print('OLD IN ENGLISH',has('Settings','Language'),flush=True)
scroll_to('Backup'); time.sleep(2); tap('Save backup file'); time.sleep(5); shot('old-save')
f=sh(f'find /data/data/{OLD}/cache -name "eslamy-backup-*.json"').split(); print('BACKUP',f,flush=True)
adb('pull',f[0],'b.json'); print('BACKUP SIZE',len(open('b.json').read()))
sh('mkdir -p /sdcard/Download'); adb('push','b.json','/sdcard/Download/eslamy-backup.json'); sh('am broadcast -a android.intent.action.MEDIA_SCANNER_SCAN_FILE -d file:///sdcard/Download/eslamy-backup.json'); sh(f'input keyevent BACK; am force-stop {OLD}')
use(NEW); shot('new-first'); print('NEW STARTS IN ARABIC',has('القرآن','الصلاة'),flush=True)
settings(); scroll_to('النسخة الاحتياطية'); time.sleep(2); tap('اختيار ملف'); time.sleep(5); shot('picker')
if not has('eslamy-backup'):
    tap('Show roots',tries=1); tap('Downloads',tries=1,last=True); time.sleep(3); shot('picker2')
tap('eslamy-backup'); time.sleep(4); shot('confirm'); tap('استبدال',last=True); time.sleep(8); shot('restored')
print('NEW IN ENGLISH AFTER RESTORE',has('Your data is back','Backup','Restore'),flush=True)
sh(f'am force-stop {NEW}'); launch(12); shot('relaunched'); print('STILL ENGLISH',has('Quran','Prayer'),flush=True)
print('TOKEN/FIREBASE',sh('logcat -d | grep -iE "firebase|crashlytics|FIS_|installations" | cut -c1-220 | tail -20'),flush=True)
print('CRASHES',sh('logcat -d | grep -E "FATAL EXCEPTION|E flutter" | cut -c1-250 | tail') or 'none',flush=True)
