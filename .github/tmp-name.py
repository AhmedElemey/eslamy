import subprocess,time,re,base64,sys
P='com.eslamy.eslamy'
def sh(c):
    try: return subprocess.run(['adb','shell',c],capture_output=True,text=True,timeout=60).stdout
    except subprocess.TimeoutExpired: return ''
def shot(n):
    d=subprocess.run(['adb','exec-out','screencap','-p'],capture_output=True).stdout
    open('s.png','wb').write(d)
    j=subprocess.run('convert s.png -resize 720x -quality 80 jpg:-',shell=True,capture_output=True).stdout
    print(f'SHOT-{n} '+base64.b64encode(j).decode(),flush=True)
subprocess.run(['adb','root']); time.sleep(5); subprocess.run(['adb','wait-for-device'])
ok=True
for loc,want in (('ar-EG','إسلامي'),('en-US','eslamy')):
    sh(f'setprop persist.sys.locale {loc}; stop; sleep 3; start'); time.sleep(60)
    for _ in range(12):
        r=subprocess.run(['adb','install','-r','-g','apk/app-release.apk'],capture_output=True,text=True)
        if 'Success' in r.stdout: break
        time.sleep(10)
    else: sys.exit('install failed')
    time.sleep(10); sh('input keyevent 82; input keyevent HOME'); time.sleep(4)
    W,H=map(int,re.search(r'(\d+)x(\d+)',sh('wm size')).groups())
    found=False
    for i in range(4):
        sh('input keyevent HOME'); time.sleep(2)
        sh(f'input swipe {W//2} {int(H*.8)} {W//2} {int(H*.2)} 300'); time.sleep(4)
        x=sh('rm -f /sdcard/u.xml; uiautomator dump /sdcard/u.xml >/dev/null; cat /sdcard/u.xml')
        texts=[t for t in re.findall(r'text="([^"]+)"',x)]
        print(loc,sh('getprop persist.sys.locale').strip(),texts,flush=True)
        if want in texts: found=True; break
    shot(loc); print('RESULT',loc,want,found,flush=True); ok&=found
sys.exit(0 if ok else 1)
