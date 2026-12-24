exec(open('.github/tmp-media.py').read().split('# MAIN')[0])
BAD=re.compile(r'خطأ|فشل|تعذ|Exception|RenderFlex|لا يوجد اتصال|حاول مرة')
def look(n):
    ns=[t.replace('\n','/').strip('|') for t,_,_ in nodes() if len(t)>1]
    bad=[t for t in ns if BAD.search(t)]
    print(f'## {n}: {len(ns)} items', 'PROBLEM '+str(bad) if bad else 'ok', [t[:70] for t in ns[:16]],flush=True); shot(n)
def back(): sh('input keyevent BACK'); time.sleep(2)
def swipe(): sh('input swipe 160 480 160 180 300'); time.sleep(2)
def tabs(): return any(t.startswith(('الرئيسية','Home\nTab')) for t,_,_ in nodes())
def front(): return P in sh('dumpsys activity activities | grep -m1 -E "topResumedActivity|mResumedActivity"')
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
subprocess.run(['adb','install','-g','apk/app-release.apk'])
sh(f'appops set {P} SCHEDULE_EXACT_ALARM allow'); sh('settings put secure location_mode 3')
subprocess.run(['adb','emu','geo','fix','31.2357','30.0444']); sh('logcat -c'); launch(45)
def azkar():
    more('الأدعية والأذكار'); swipe(); swipe(); look('azkar-end'); stap('أذكار الصباح',4); look('azkar-morning'); swipe(); look('azkar-morning2')
def hajj(): more('دليل الحج'); look('hajj'); swipe(); look('hajj2')
def qibla(): more('اتجاه القبلة'); look('qibla')
def mosques(): more('أقرب المساجد'); time.sleep(15); look('mosques')
def tafseer(): more('تفسير القرآن'); look('tafseer'); stap('Al-Faatiha',10); look('tafseer-surah')
def hadith():
    more('الحديث'); look('hadith'); seen=set()
    for _ in range(7): seen|={t.replace('\n','/').strip('|')[:60] for t,_,_ in nodes() if len(t)>3}; swipe()
    look('hadith-end'); print('BOOKS',sorted(seen)); print('SHAH WALIULLAH:', 'STILL THERE' if any('ولي الله' in s for s in seen) else 'gone',flush=True)
    more('الحديث'); stap('النووية',14); look('hadith-book'); swipe(); look('hadith-book2')
def fav(): more('المفضلة'); look('favorites')
def hijri(): more('التقويم الهجري'); look('hijri')
def hifz(): more('تقدّم الحفظ'); look('hifz')
def quran():
    root(); tap('القرآن',last=True); time.sleep(5); look('quran')
    for a,b in(('جزء','juz'),('صفحة','pages'),('حزب','hizb')): tap(a); time.sleep(3); look(b)
def surah():
    root(); tap('القرآن',last=True); time.sleep(3); tap('سورة'); time.sleep(2); stap('Al-Faatiha',10); look('surah')
    tap('تحميل للاستماع'); time.sleep(25); look('surah-downloaded')
    sh('svc wifi disable; svc data disable'); time.sleep(6); look('no-network'); tap('متابعة بدون إنترنت'); time.sleep(2)
    tap('تشغيل صوت السورة'); time.sleep(6); tap('ليس الآن',tries=1); media('offline playback'); time.sleep(5); media('offline +5s'); look('offline')
    sh('svc wifi enable; svc data enable'); time.sleep(15)
    more('التلاوات المحمّلة'); look('downloads')
def verse():
    root(); tap('القرآن',last=True); time.sleep(3); tap('سورة'); time.sleep(2); stap('Al-Faatiha',10); sh('input tap 200 330'); time.sleep(8); look('verse')
def settings():
    more('الإعدادات'); look('settings'); stap('داكن',2); look('settings-dark'); swipe(); swipe(); look('settings-end')
    stap('اختبار الآن',3); print('test notification:', [l.strip()[:90] for l in sh('dumpsys notification --noredact').split('\n') if 'NotificationRecord' in l and P in l],flush=True); look('after-test')
    root(); tap('الرئيسية'); time.sleep(2); look('home-dark')
def english(): more('الإعدادات'); stap('الإنجليزية',3); look('settings-en'); root(); look('more-en'); tap('Home',last=True); time.sleep(2); look('home-en')
PLAN={'tour4':[english],'tour1':[mosques,tafseer,hadith],'tour2':[hijri,hifz,quran,settings],'tour3':[surah,verse,english]}
for f in PLAN[which]: step(f.__name__,f)
crashes()
