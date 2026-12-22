"""39-second stereo mix, recorder monologue and dual-language cue sheet.
Run with Python 3, NumPy, eSpeak NG and FFmpeg. All music is synthesized here.
"""
import math
import json
import os
from pathlib import Path
import subprocess as sp
import sys
import wave
import numpy as np

HERE = Path(__file__).resolve().parent
ART = HERE.parents[1] / "game/art"
OUT = Path(sys.argv[1])
SR = 24000
LENGTH = 39
TAU = math.tau
rng = np.random.default_rng(19881217)
# In, caption out, speaking rate, inflection, Russian, English.
LINES = json.loads((HERE.parents[1] / 'game/level1/cues.json').read_text(encoding='utf-8'))

def timeline(n):
    return np.arange(n) / SR

def noise(n):
    return rng.standard_normal(n)

def smooth(t,a,b):
    v=np.clip((t-a)/(b-a),0,1)
    return v*v*(3-2*v)

def rms(x):
    return np.sqrt(np.mean(x*x)+1e-12)

def norm(x,level=1):
    return x*(level/rms(x))

def resample(x,ratio):
    return np.interp(np.arange(0,len(x)-1,ratio),np.arange(len(x)),x)

def read_wav(path,speed=1.):
    with wave.open(str(path),'rb') as f:
        assert f.getsampwidth()==2 and f.getnchannels()==1
        data=np.frombuffer(f.readframes(f.getnframes()),dtype='<i2')/32768.
        return resample(data,f.getframerate()/SR*speed)

def write_wav(name,data):
    with wave.open(str(OUT/name),'wb') as f:
        f.setnchannels(1 if data.ndim==1 else 2)
        f.setframerate(SR)
        f.setsampwidth(2)
        f.writeframes((np.clip(data,-1,1)*32766.).astype('<i2').tobytes())

def band(x,lo,hi):
    # Smooth frequency roll-offs, with padding for short transients.
    n=2**int(math.ceil(math.log2(len(x)+64)))
    freq=np.fft.rfftfreq(n,1/SR)
    gain=1/np.sqrt((1+(freq/hi)**8)*(1+(lo/np.maximum(1.,freq))**6))
    return np.fft.irfft(np.fft.rfft(x,n)*gain,n)[:len(x)]

def cue_stamp(value,ass=False):
    base=100 if ass else 1000
    units=round(value*base)
    s,frac=divmod(units,base)
    m,s=divmod(s,60)
    if ass:
        return f'0:{m:02}:{s:02}.{frac:02}'
    return f'00:{m:02}:{s:02},{frac:03}'

def captions():
    for lang in ['ru','en']:
        body=''
        for j,(start,stop,_,_,ru,en) in enumerate(LINES):
            body+=f'{j+1}\n{cue_stamp(start)} --> {cue_stamp(stop)}\n{ru if lang=="ru" else en}\n\n'
        (OUT/f'{lang}.srt').write_text(body)
    ass=(HERE/'titles.ass').read_text()
    english=(ass.replace("ЛЕНИНГРАД","LENINGRAD").replace("17 ДЕКАБРЯ 1988","17 DECEMBER 1988")
             .replace("МИХАИЛ","MIKHAIL").replace("СЛЕДОВАТЕЛЬ","INVESTIGATOR"))
    for start,stop,_,_,ru,en in LINES:
        ass+=f'Dialogue: 1,{cue_stamp(start,True)},{cue_stamp(stop,True)},Voice,,0,0,0,,{{\\fad(65,90)}}{ru}\n'
        english+=f'Dialogue: 1,{cue_stamp(start,True)},{cue_stamp(stop,True)},Voice,,0,0,0,,{{\\fad(65,90)}}{en}\n'
    (OUT/'english.ass').write_text(english)
    (OUT/'captions.ass').write_text(ass)

def voice():
    track=np.zeros(SR*LENGTH)
    for i,(start,stop,speed,pitch,ru,_) in enumerate(LINES):
        text=ru.replace('«','').replace('»','')
        # A quieter finish and a slightly lifted pitch when quoting the duty officer.
        text=text.replace('усмехнулся…','усмехнулся.').replace('А вот яйцо…','А вот яйцо,')
        path=OUT/f'line{i:02}.wav'
        sp.run(['espeak-ng','-v','ru+m3','-s',str(speed),'-p',str(pitch),
                '-a','151','-w',str(path),text],check=True)
        x=read_wav(path)
        # Blend a faint unvoiced take with the pitched line for breath texture.
        airy=OUT/'air.wav'
        sp.run(['espeak-ng','-v','ru+whisper','-s',str(speed),'-p',str(pitch),
                '-a','143','-w',str(airy),text],check=True)
        air=read_wav(airy)
        air=np.interp(np.linspace(0,len(air)-1,len(x)),np.arange(len(air)),air)
        x+=norm(band(air,470,5100),rms(x)*.255)

        nz=np.flatnonzero(abs(x)>.0022)
        x=x[max(0,nz[0]-155):nz[-1]+216]
        t=timeline(len(x))
        # Capstan drift is continuous within a phrase. Leave room at the cut.
        rate=.928+.017*np.sin(t*7.7+i)+.004*np.sin(t*39.13)+.0023*np.sin(t*95.)
        rate*=1.+.022*np.sin(t*3.86+1.62*i)
        pos=np.cumsum(rate)
        x=np.interp(np.arange(0,len(x),max(1.,len(x)/(SR*(stop-start-.085)))),pos,x)
        t=timeline(len(x))
        x*=smooth(t,0,.006)*(1-smooth(t,t[-1]-.008,t[-1]))
        x=band(x,112,4620)
        x+=.47*band(x,143,482)+.24*band(x,1440,2600)
        # Tape saturation and compression, with softer sibilants.
        x=np.tanh(norm(x,.323))+.021*np.tanh(norm(x,1.49))
        x=band(x,113,4070)
        x=norm(x,.161 if i not in (7,11,12) else .148)
        idx=round((start+.035)*SR)
        track[idx:idx+len(x)]+=x
        print(f'{start:5.2f} to {(idx+len(x))/SR:5.2f}  {ru}  ({stop-(idx+len(x))/SR:+.2f} s)')
    write_wav('voice.wav',track)
    return track

def put(buf,x,sec,gain=1.,pan=0.):
    t0=round(SR*sec)
    n=min(len(x),len(buf)-t0)
    if n<=0:return
    buf[t0:t0+n,0]+=x[:n]*gain*math.sqrt(1.-pan)
    buf[t0:t0+n,1]+=x[:n]*gain*math.sqrt(1.+pan)

def notes(freq,duration,attack,decay,mellow=True):
    # Detuned bowed partials and a short metal attack.
    t=timeline(round(duration*SR))
    y=np.zeros_like(t)
    for j in range(1,7):
        a,b=rng.uniform(-math.pi,math.pi,2)
        bend=.121*j*np.sin(t*2.7+a)+.051*np.cos(t*6.3+b)
        phase=TAU*t*freq*(j+.00023*j*j)+bend
        y+=(np.sin(phase+a)+.56*np.sin(phase*1.0037+b))*np.exp(-t*(.018 if mellow else .26)*j)/j**1.48
    y+=norm(band(noise(len(t)),freq*3,freq*8),.032)
    y*=smooth(t,0,attack)*np.exp(-t/decay)*(1.-smooth(t,duration*.75,duration))
    return y

def mechanical(length,freq):
    t=timeline(round(length*SR))
    return (np.sin(TAU*t*freq*(1.+.17*np.exp(-47*t)))+.54*noise(len(t)))*np.exp(-46.*t)*smooth(t,0,.0007)

def scene():
    n=LENGTH*SR
    mix=np.zeros((n,2))
    t=timeline(n)
    # The same wind, tram warning, transformer buzz and boots as the street.
    for p,rate in [(-.84,1.),(.84,.981)]:
        wind=read_wav(ART/'wind.wav',rate)
        wind=np.tile(wind,2)[:n]
        wind*=1.-.33*smooth(t,15.,18.)+.31*smooth(t,34.,38.)
        put(mix,norm(wind),0,.013,p)
    bell=read_wav(ART/'bell.wav')
    put(mix,bell,.74,.195,-.32)
    put(mix,band(bell,120,1900),.96,.055,.62)
    put(mix,bell,33.96,.068,.37)
    hum=np.tile(read_wav(ART/'hum.wav'),14)[:n]
    put(mix,hum*(.3+.7*smooth(t,14.,19.)),0,.014,-.31)
    engine=band(noise(n),41,89)
    engine+=.044*(np.sin(TAU*t*42+.49*np.sin(t*7.1))+.6*np.sin(TAU*t*84.2))
    put(mix,norm(engine)*(1.-smooth(t,8.,13.)),0,.015,.42)
    # Snow strikes use the same phase crossings as Film.step().
    for j in range(1,10):
        sec=11.75+(j*math.pi-.39-1.)*.63/math.pi*3.75/5.72
        put(mix,read_wav(ART/f'snow{j%3}.wav',rng.uniform(.884,1.031)),sec,.219,.14-.032*j)
    last=0
    for frame in range(372,438):
        u=(frame/24.-15.5)/2.75
        d=3.09*(u-.14*u**7)
        index=int((.68+d*math.pi/.63+.39)/math.pi)
        if index>last:
            put(mix,read_wav(ART/f'snow{(index+1)%3}.wav',rng.uniform(.85,.98)),frame/24.,.214-.012*index,.36)
            last=index
    # The cover folds, the tape latches and the inspection lamp clicks.
    for start,vol,duration in [(5.87,.008,.42),(6.32,.014,.47),(6.82,.012,.59),(7.81,.008,.47),(10.67,.008,.64),(17.91,.013,.73),(25.91,.006,.56),(31.66,.007,.53)]:
        tt=timeline(int(SR*duration))
        body=band(noise(len(tt)),395 if start<9. else 162,4100 if start<9. else 1670)
        env=np.sin(math.pi*tt/duration)**1.39*(.53+.47*np.sin(tt*29.)**2)
        put(mix,norm(body)*env,start,vol,.12)
    for sec,p,volume in [(4.187,-.23,.118),(18.487,.35,.095),(38.33,-.12,.116)]:
        put(mix,mechanical(.115,355),sec,volume,p)
        put(mix,mechanical(.103,795),sec+.042,volume*.55,p)
    for sec in [4.23,38.35]:
        tt=timeline(int(.17*SR))
        put(mix,norm(band(noise(len(tt)),380,5050))*np.exp(-tt*32.),sec,.028,-.08)
    return mix

def score():
    buf=np.zeros((SR*LENGTH,2))
    # Three sparse, descending cues recurring under the two exhibits.
    for start,freq,dur,vol,p in [(0.,73.416,9.,.022,-.28),(.46,110.,7.,.012,.47),
         (5.,69.296,7.4,.015,.14),(9.9,55.,7.3,.019,-.11),(11.8,82.407,8.,.019,.31),
         (15.4,73.416,7.5,.024,-.24),(17.8,103.826,7.1,.009,.31),(21.2,69.296,6.,.015,.15),
         (24.05,55.,6.,.022,.03),(27.5,73.416,5.6,.017,-.26),(31.1,69.296,5.1,.017,.19),
         (34.75,55.,4.23,.024,-.06),(36.08,58.27,2.88,.013,.24)]:
        put(buf,notes(freq,dur,1.18,dur*.69),start,vol,p)
    for k,start in enumerate([2.11,14.7,22.17,34.5]):
        for j,freq in enumerate([440.,349.228,277.183]):
            sec=start+j*[.66,.43,.524,.644][k]
            if sec>36.:continue
            y=notes(freq*(.5 if k==1 else 1.),3.9,.015,1.43,False)
            put(buf,y,sec,.022,.36*(-1)**k)
            put(buf,y,sec+.297,.0067,-.58*(-1)**k)
    return buf

def main():
    captions()
    if '--cues' in sys.argv:return
    # Keep the exact synthetic take available for edits or replace it with a
    # performance of the same length. Regenerate when requesting a new take.
    take=os.environ.get('DYB_VOICE',str(HERE/'Mikhail.wav'))
    if take=='synthesize':
        vox=voice()
    else:
        with wave.open(take,'rb') as f:
            if (f.getnchannels(),f.getsampwidth(),f.getframerate(),f.getnframes())!=(1,2,SR,LENGTH*SR):
                raise ValueError('Expected 39 seconds of mono 24 kHz 16-bit PCM')
            vox=np.frombuffer(f.readframes(f.getnframes()),dtype='<i2')/32766.

    amb=scene()
    music=score()
    n=len(amb)
    t=timeline(n)
    hiss=norm(band(noise(n),1620,6310),.00304)
    tape=(hiss+.0018*np.sin(TAU*100.2*t))*smooth(t,4.2,4.26)*(1-smooth(t,38.29,38.36))
    put(amb,tape,0.)
    for start,length,vol in [(4.34,.235,.011),(9.285,.31,.009),(14.43,.625,.007),
                             (18.72,.395,.008),(23.95,.35,.006),(25.43,.515,.014),
                             (31.46,.60,.011),(34.71,.56,.01),(36.78,.311,.007)]:
        tt=timeline(int(SR*length))
        air=noise(len(tt))
        breath=norm(band(air,487,970))+.34*norm(band(air,1684,2720))
        env=np.sin(tt*math.pi/length)**1.37*(.83+.18*np.sin(26*tt))
        put(amb,breath*env,start,vol,.05)
    mix=amb+music*1.35
    write_wav('music-effects.wav',mix)
    # Short, low-level reflections off the opposite block.
    voice_bus=np.zeros_like(amb)
    put(voice_bus,vox,0.)
    for delay,vol,p in [(.029,.122,-.72),(.051,.093,.71),(.082,.059,.19),(.113,.061,-.5),(.166,.036,.15)]:
        put(voice_bus,band(vox,232,2561),delay,vol,p)
    mix+=voice_bus
    mix*=np.expand_dims(smooth(t,.0,.55)*(1-smooth(t,38.29,38.989)),1)
    mix=.941*np.tanh(mix*1.16)
    write_wav('mix.wav',mix)
    print('Mix peak %.2f dBFS, RMS %.2f dBFS'%(20*np.log10(abs(mix).max()),20*np.log10(rms(mix))))

if __name__=='__main__':
    main()
