exec(open('.github/tmp-media.py').read().split('# MAIN')[0])
def back(): sh('input keyevent BACK'); time.sleep(2.5)
def swipe(a=1700,b=700): sh(f'input swipe 540 {a} 540 {b} 600'); time.sleep(2)
def look(n): print('##',n,[t.replace('\n','/').strip('|')[:60] for t,_,_ in nodes() if len(t)>1][:30],flush=True); shot(n)
def find(label,n=6):
    for _ in range(n):
        if any(label in t for t,_,_ in nodes()): return tap(label)
        swipe()
    print('NOT FOUND after scroll',label,flush=True); return False
def ver(): return sh('dumpsys package '+P+' | grep -E "versionCode|firstInstall|lastUpdate"').split('\n')
def inst(*a): print('INSTALL',a,subprocess.run(['adb','install',*a],capture_output=True,text=True),ver(),flush=True)
def home():
    for _ in range(6):
        if any('علامة التبويب 1 من 4' in t for t,_,_ in nodes()): return tap('الرئيسية',last=True)
        back()
inst('-g','old.apk')
sh(f'appops set {P} SCHEDULE_EXACT_ALARM allow; settings put global hide_error_dialogs 1'); sh('logcat -c'); launch(45)
if any("isn't responding" in t for t,_,_ in nodes()): tap('Wait',last=True); launch(8)
look('old-home'); tap('الفجر',last=True); time.sleep(2); look('old-marked')
inst('-r','apk/app-release.apk'); launch(40); look('new-home')
find('الشيوخ'); time.sleep(3); look('sheikhs'); tapb([b for _,b,c in nodes() if 'EditText' in c][0]); sh('input text Hassan'); time.sleep(2); sh('input keyevent 111'); time.sleep(2)
tap('حسن صالح',last=True); time.sleep(3); look('hassan'); tap('تشغيل الفاتحة'); time.sleep(20); media('Hassan 1 (expect playing)'); shot('playing')
key('next'); time.sleep(15); media('next (expect surah 2)'); key('pause')
home(); swipe(1500,900); look('home-low'); find('إذاعة القرآن الكريم'); time.sleep(12); shot('radio')
print('RADIO:',sh('dumpsys activity activities | grep -m3 -E "topResumedActivity|dat=http"').strip(),flush=True)
print('CRASHES:', sh('logcat -d | grep -E "FATAL EXCEPTION|E flutter|Uncaught error|overflowed|ANR in com.eslamy" | cut -c1-300 | tail -30') or 'none',flush=True)
