import subprocess,time,re
P='com.ahmedelemey.eslamy'
def sh(c): return subprocess.run(['adb','shell',c],capture_output=True,text=True).stdout
subprocess.run(['adb','root']); time.sleep(5); subprocess.run(['adb','wait-for-device'])
print(subprocess.run(['adb','install','-g','apk/app-release.apk'],capture_output=True,text=True).stdout)
sh(f'appops set {P} SCHEDULE_EXACT_ALARM allow'); sh('logcat -c')
for i in range(3):
    sh(f'am force-stop {P}; monkey -p {P} -c android.intent.category.LAUNCHER 1'); time.sleep(35)
    fis=sh(f'cat /data/data/{P}/files/PersistedInstallation*.json'); tok=sh(f'cat /data/data/{P}/shared_prefs/com.google.android.gms.appid.xml')
    # never print the values: these logs are public
    print('RUN',i,'| FIS status',re.findall(r'"Status":(\d)',fis),'| files',sh(f'ls /data/data/{P}/files | grep -i persisted').split(),'| push token saved for',re.findall(r'\d+:android:[0-9a-f]+|name="(\|T\|[^|]*)',tok),'token' in tok and len(tok),'| pid',sh(f'pidof {P}').strip(),flush=True)
print(re.sub(r'[A-Za-z0-9_:-]{60,}','<long>',sh('logcat -d | grep -iE "FirebaseInst|FirebaseMess|FirebaseApp|Crashlytics|FIS|SERVICE_NOT|MISMATCH|AUTHENTICATION_FAILED|FATAL EXC|E flutter" | cut -c1-230 | tail -40')))
