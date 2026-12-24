# where each recording's phrases end, and what is said in it
import numpy as np,glob,subprocess,re,hashlib,json,os
from faster_whisper import WhisperModel
m=WhisperModel('small',compute_type='int8')
fs=sorted(glob.glob('pulled/**/*.mp3',recursive=True))

def pcm(f): return np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',f,'-ar','16000','-ac','1','-f','f32le','-'],capture_output=True).stdout,np.float32)
def db(x): return [round(float(20*np.log10(np.sqrt((x[i:i+4000]**2).mean())+1e-6))) for i in range(0,len(x)-3999,4000)]
z=[f for f in fs if f.endswith('zahrani.mp3')][0]; x=pcm(z); d=db(x[16000*20:16000*32]); print('ZAHRANI dB from 20s, 0.25s steps',d)
pk=json.loads(subprocess.run(['ffprobe','-v','error','-select_streams','a','-show_entries','packet=pts_time,pos','-of','json',z],capture_output=True,text=True).stdout)['packets']
print([(t/2,next(q['pos'] for q in pk if float(q['pts_time'])>=t/2)) for t in range(40,64)])
for f in fs:
    if 'takbeer' not in f: continue
    x=pcm(f); print('=====',os.path.basename(f),round(len(x)/16000,1),'s; first/last dB',db(x)[:4],db(x)[-6:])
    for g in m.transcribe(x,language='ar',condition_on_previous_text=False)[0]: print('  ',round(g.start,1),round(g.end,1),g.text,flush=True)
