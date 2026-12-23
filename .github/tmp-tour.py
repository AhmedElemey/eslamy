exec(open('.github/tmp-media.py').read().split('# MAIN')[0])
BAD=re.compile(r'خطأ|فشل|تعذ|Exception|RenderFlex|لا يوجد اتصال')
def look(n):
    ns=[t.replace('\n','/').strip('|') for t,_,_ in nodes() if len(t)>1]
    bad=[t for t in ns if BAD.search(t)]
    print(f'## {n}: {len(ns)} items', 'PROBLEM '+str(bad) if bad else 'ok', ns[:14],flush=True); shot(n)
def back(): sh('input keyevent BACK'); time.sleep(2)
def swipe(): sh('input swipe 160 480 160 180 300'); time.sleep(2)
def more(label):
    tap('المزيد'); 
    if not any(label in t for t,_,_ in nodes()): swipe()
    ok=tap(label,last=True); time.sleep(7); return ok
subprocess.run(['adb','install','-g','apk/app-release.apk'])
sh(f'appops set {P} SCHEDULE_EXACT_ALARM allow'); sh('settings put secure location_mode 3')
subprocess.run(['adb','emu','geo','fix','31.2357','30.0444']); sh('logcat -c'); launch(45)
look('home'); swipe(); look('home2')
tap('الصلاة/' ) if False else tap('الصلاة\n',last=True); time.sleep(6); look('prayer')
tap('إشعارات الصلاة') and (time.sleep(3),look('prayer-notif'),back())
more('عداد التسبيح'); [sh('input tap 160 330') for _ in range(5)]; time.sleep(1); look('tasbih'); back()
more('الأدعية والأذكار'); look('azkar'); tap('أذكار الصباح'); time.sleep(3); look('azkar-morning'); back(); back()
more('دليل الحج'); look('hajj'); swipe(); look('hajj2'); back()
more('اتجاه القبلة'); look('qibla'); back()
more('أقرب المساجد'); time.sleep(12); look('mosques'); back()
more('تفسير القرآن'); look('tafseer'); tap('Al-Faatiha'); time.sleep(8); look('tafseer-surah'); back(); back()
more('الحديث'); look('hadith'); swipe(); look('hadith-end'); tap('الأربعون النووية',tries=1) or (swipe(),tap('الأربعون النووية',tries=1)); time.sleep(12); look('hadith-book'); back(); back()
more('المفضلة'); look('favorites'); back()
more('التقويم الهجري'); look('hijri'); back()
more('تقدّم الحفظ'); look('hifz'); back()
more('التلاوات المحمّلة'); look('downloads'); tap('تحميل للاستماع'); time.sleep(25); look('downloads-after'); back()
tap('القرآن'); tap('جزء'); time.sleep(3); look('juz'); tap('صفحة'); time.sleep(2); look('pages'); tap('حزب'); time.sleep(2); look('hizb'); tap('سورة\n'); time.sleep(2)
tap('Al-Faatiha'); time.sleep(8); look('surah'); 
# offline playback of the surah downloaded above
sh('svc wifi disable; svc data disable'); time.sleep(6); look('offline'); back() if False else None
sh('svc wifi enable; svc data enable'); time.sleep(12); look('online-again')
sh('input tap 200 330'); time.sleep(8); look('verse'); back(); back()
more('الإعدادات'); look('settings'); tap('داكن'); time.sleep(2); look('settings-dark'); 
for i in range(3): swipe(); 
look('settings-end'); tap('اختبار الآن'); time.sleep(3); print('test notification:', 'إشعار تجريبي' in sh('dumpsys notification --noredact')); back()
tap('الرئيسية'); time.sleep(2); look('home-dark')
more('الإعدادات'); tap('الإنجليزية'); time.sleep(3); look('settings-en'); back(); time.sleep(2); look('more-en')
print('CRASHES:', sh('logcat -d | grep -E "FATAL EXCEPTION|E flutter|Uncaught error|overflowed" | cut -c1-300 | tail -30') or 'none')
