exec(open('.github/tmp-media.py').read().split('# MAIN')[0])
import json
L='ar' if which.endswith('ar') else 'en'
A=json.load(open(f'lib/l10n/app_{L}.arb')); T=lambda k:A[k]
W,H=1080,1920
def big(n):
    d=subprocess.run(['adb','exec-out','screencap','-p'],capture_output=True).stdout
    open('s.png','wb').write(d); j=subprocess.run('convert s.png -quality 92 jpg:-',shell=True,capture_output=True).stdout
    b=base64.b64encode(j).decode(); print(f'SHOT-{which}-{n} '+b,flush=True)
    print('##',n,[t.replace('\n','/')[:50] for t,_,_ in nodes() if len(t)>1][:14],flush=True)
def swipe(a=.7,b=.35): sh(f'input swipe 540 {int(H*a)} 540 {int(H*b)} 400'); time.sleep(1.5)
def back(): sh('input keyevent BACK'); time.sleep(2)
def tab(i,l=None):
    l=l or L
    for _ in range(6):
        m=[b for t,b,_ in nodes() if (f'علامة التبويب {i} من 4' if l=='ar' else f'Tab {i} of 4') in t]
        if m: tapb(m[-1]); return
        back()
    print('NO TAB BAR',flush=True)
def stap(label,n=8,last=False):
    for _ in range(n):
        if any(label in t for t,_,_ in nodes()): return tap(label,last=last)
        swipe()
    print('NOT FOUND after scroll',label,[t[:40] for t,_,_ in nodes() if len(t)>1][:24],flush=True)
def more(label): tab(4); [swipe(.4,.9) for _ in range(3)]; r=stap(label); time.sleep(4); return r
def step(n,f):
    print('=== '+n,flush=True)
    try: f()
    except Exception as e: print('SCRIPT ERROR',n,repr(e),flush=True)
subprocess.run(['adb','root']); time.sleep(5); subprocess.run(['adb','wait-for-device'])
sh('settings put global auto_time 0; setprop persist.sys.timezone Africa/Cairo; wm size 1080x1920; wm density 420; cmd overlay disable com.android.internal.systemui.navbar.threebutton'); time.sleep(6)
# What Google Play does with the bundle: build the split APKs for this phone and install them
subprocess.run('keytool -genkeypair -keystore k.jks -storepass throwaway -keypass throwaway -alias t -keyalg RSA -validity 30 -dname CN=t',shell=True)
print(subprocess.run('java -jar bundletool.jar build-apks --bundle=aab/app-release.aab --output=play.apks --connected-device --ks=k.jks --ks-pass=pass:throwaway --ks-key-alias=t --key-pass=pass:throwaway --adb=$(which adb) && java -jar bundletool.jar install-apks --apks=play.apks --adb=$(which adb)',shell=True,capture_output=True,text=True))
print('INSTALLED FROM BUNDLE:',sh('pm path '+P).split(),sh(f'dumpsys package {P} | grep -E "versionCode|splits="'),flush=True)
for x in ('ACCESS_FINE_LOCATION','ACCESS_COARSE_LOCATION','POST_NOTIFICATIONS'): sh(f'pm grant {P} android.permission.{x}')
sh(f'appops set {P} SCHEDULE_EXACT_ALARM allow; appops set {P} SYSTEM_ALERT_WINDOW ignore'); subprocess.run(['adb','emu','geo','fix','31.2357','30.0444'])
sh('settings put global sysui_demo_allowed 1; settings put global hide_error_dialogs 1')
for c in ('enter','clock -e hhmm 0930','battery -e level 100 -e plugged false','network -e wifi show -e level 4 -e fully true -e mobile hide','notifications -e visible false'): sh('am broadcast -a com.android.systemui.demo -e command '+c)
if not sh('pm path '+P): sys.exit('NOT INSTALLED')
sh('logcat -c'); launch(45)
if L=='en':
    tab(4,'ar'); [swipe(.4,.9) for _ in range(2)]; stap('الإعدادات'); time.sleep(3); stap('الإنجليزية'); time.sleep(6); back()
def home(): tab(1); big('home')
def prayer(): tab(3); time.sleep(6); big('prayer')
def tracker():
    more(T('prayerTrackerTitle')); big('tracker')
def ramadan(): more(T('ramadanTitle')); big('ramadan')
def azkar(): more(T('duasAzkarTitle')); big('azkar'); stap(T('azkarCategoryMorning')); time.sleep(3); big('morning')
def names(): more(T('namesOfAllahTitle')); big('names')
def zakat(): more(T('zakatTitle')); big('zakat')
def khatma(): more(T('khatmaTitle')); stap(T('khatmaStart')); time.sleep(3); big('khatma'); stap(T('khatmaRead')); time.sleep(5); big('khatma-read')
def quran():
    tab(2); time.sleep(3); big('quran'); tap(T('tabSurah')); time.sleep(2); stap('Al-Kahf',12) if False else stap('Al-Faatiha'); time.sleep(8); big('surah')
    tap('تشغيل صوت السورة' if L=='ar' else 'Play'); time.sleep(10); tap(T('overlayPermissionNotNow'),tries=2); time.sleep(5)
    sh('cmd media_session dispatch pause'); time.sleep(2); big('mini')
    tap('الفاتحة' if L=='ar' else 'Al-Faatiha',last=True); time.sleep(3); big('player'); media('player'); sh('cmd media_session dispatch pause')
def tafsir(): more(T('quranTafseerTitle')); big('tafsir')
def privacy():
    more(T('settingsTitle')); [swipe(.85,.2) for _ in range(4)]; big('privacy-row'); tap(T('privacyPolicyTitle')); time.sleep(8); big('privacy-open'); print('PRIVACY LINK OPENED:',sh('dumpsys activity activities | grep -m3 -E "topResumedActivity|dat=https"'),flush=True); launch(4)
def settings():
    more(T('settingsTitle')); big('settings'); [swipe(.85,.2) for _ in range(4)]; big('settings-end'); tap(T('privacyPolicyTitle')); time.sleep(6)
    print('PRIVACY LINK OPENED:',sh('dumpsys activity activities | grep -m2 -E "topResumedActivity|dat=https"'),sh('logcat -d | grep -m3 "PRIVACY.md\\|dat=https://github"'),flush=True); launch(4)

def video():
    sh(f'appops set {P} SYSTEM_ALERT_WINDOW allow'); B={}
    def find(k,label,last=False):
        m=[b for t,b,_ in nodes() if label in t]; B[k]=m[-1 if last else 0] if m else None; print(k,B[k],flush=True); tapb(B[k])
    tab(1); find('quran','Tab 2 of 4',True); time.sleep(3); find('surah','Al-Baqara'); time.sleep(8); m=[(t,b) for t,b,_ in nodes() if 'Play' in t]; print(m); B['play']=m[0][1]
    back(); tab(1); time.sleep(2)
    r=subprocess.Popen(['adb','shell','screenrecord --size 720x1280 --bit-rate 1500000 --time-limit 75 /sdcard/v.mp4']); time.sleep(3)
    tapb(B['quran']); tapb(B['surah']); time.sleep(4); tapb(B['play']); time.sleep(9)
    sh('input keyevent HOME'); time.sleep(4); sh('cmd statusbar expand-notifications'); time.sleep(5); media('shade'); sh('cmd statusbar collapse'); time.sleep(3)
    sh('input tap 1006 713'); time.sleep(6); sh('input keyevent HOME'); time.sleep(4); big('bubble'); sh('input swipe 1006 713 540 1880 1500'); time.sleep(4); media('after bubble dragged to the bottom (expect stopped)')
    r.wait(); subprocess.run(['adb','pull','/sdcard/v.mp4','v.mp4']); print('VIDEO '+base64.b64encode(open('v.mp4','rb').read()).decode(),flush=True)
for f in (privacy,video) if 'video' in which else (home,prayer,tracker,ramadan,azkar,names,zakat,khatma,quran,tafsir,settings): step(f.__name__,f)
print('CRASHES:', sh('logcat -d | grep -E "FATAL EXCEPTION|E flutter|Uncaught error|overflowed|ANR in com.eslamy" | cut -c1-300 | tail -30') or 'none',flush=True)
