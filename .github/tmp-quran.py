src=open('.github/tmp-media.py').read().split('# MAIN')[0]; exec(src)
def look(n):
    ns=[t.replace('\n','/').strip('|') for t,_,_ in nodes() if len(t)>1]
    print(f'## {n}: {len(ns)}',[t[:80] for t in ns[:22]],flush=True); shot(n)
def back(k=1):
    for _ in range(k): sh('input keyevent BACK'); time.sleep(2)
def swipeup(): sh('input swipe 160 480 160 200 300'); time.sleep(2)
def nextpage(): sh('input swipe 60 350 280 350 200'); time.sleep(2)
subprocess.run(['adb','install','-g','apk/app-release.apk'])
sh('svc wifi disable; svc data disable'); time.sleep(5)
print('NETWORK:', sh('ping -c1 -W2 8.8.8.8')[-120:] or 'unreachable',flush=True)
sh('logcat -c'); launch(45); look('first-offline')
tap('متابعة بدون إنترنت',tries=2); time.sleep(3); look('home')
def step(n,f):
    print('=== '+n,flush=True)
    try: f()
    except Exception as e: print('SCRIPT ERROR',n,repr(e),flush=True)
def mushaf():
    tap('القرآن',last=True); time.sleep(3); look('index'); tap('Al-Baqara'); time.sleep(5); look('baqara'); back()
    tap('صفحة'); time.sleep(2); tap('2'); time.sleep(4); look('page'); back(); tap('سورة'); time.sleep(1)
def search():
    tap('البحث في الآيات'); time.sleep(2); sh('input text "2:255"'); time.sleep(6); look('search'); tap('آية 255'); time.sleep(5); look('kursi'); back(3); look('after-search')
def khatma():
    tap('الرئيسية'); time.sleep(2); tap('الختمة'); time.sleep(2); look('khatma-start'); tap('ابدأ الختمة'); time.sleep(3); look('khatma'); tap('اقرأ ورد اليوم'); time.sleep(5); look('reader1')
    nextpage(); nextpage(); look('reader3'); back(); look('khatma-after'); back(); look('home-khatma')
def hifz():
    tap('المزيد',last=True); time.sleep(2)
    for _ in range(4):
        if any('تقدّم الحفظ' in t for t,_,_ in nodes()): break
        swipeup()
    tap('تقدّم الحفظ'); time.sleep(3); look('hifz'); tap('Al-Faatiha',tries=1) or tap('ٱلْفَاتِحَةِ'); time.sleep(3); look('hifz-surah')
    m=[b for _,b,c in nodes() if 'CheckBox' in c]; print(len(m),'checkboxes'); [tapb(b) for b in m[:2]]; look('hifz-marked'); back(); look('hifz-after')
for f in (mushaf,search,khatma,hifz): step(f.__name__,f)
sh(f'am force-stop {P}'); launch(20); tap('متابعة بدون إنترنت',tries=2); look('home-relaunch')
print('CRASHES:', sh('logcat -d | grep -E "FATAL EXCEPTION|E flutter|Uncaught error|overflowed|ANR in com.eslamy" | cut -c1-300 | tail -30') or 'none',flush=True)
