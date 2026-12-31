"""آهنگ و صدای محیط هر آرنا؛ همه با کد، ۳۲ ثانیه با شروع و پایان محو؛
برنامه تکرار بعدی رو ۴ ثانیه قبل از تموم شدن شروع می‌کنه که صدا قطع نشه.

اجرا (نیاز به numpy و ffmpeg): python3 tool/make_music.py assets/music
"""
import os, subprocess, sys, tempfile, wave
import numpy as np

SR, LEN = 32000, 32
FADE = 4
N = SR * LEN
rng = np.random.default_rng(7)

def hz(m): return 440 * 2 ** ((m - 69) / 12)

def add(buf, at, sig):
    """با دور زدن از ته به سر، که لوپ درز نداشته باشه."""
    idx = (int(at * SR) + np.arange(len(sig))) % N
    np.add.at(buf, idx, sig)

def pad(buf, chords, amp, bright=0.25):
    for k, chord in enumerate(chords):
        d = 11.0  # ۸ ثانیه آکورد + هم‌پوشانی
        t = np.arange(int(d * SR)) / SR
        env = np.clip(t / 3, 0, 1) * np.clip((d - t) / 3, 0, 1)
        env = np.sin(env * np.pi / 2) ** 2
        for m in chord:
            f = hz(m)
            v = sum(np.sin(2 * np.pi * f * (1 + det) * t + rng.random() * 6) for det in (-0.0025, 0, 0.0025))
            v += bright * np.sin(2 * np.pi * 2 * f * t)
            add(buf, k * 8 - 1.5, amp * env * v / 3)

def bell(buf, at, m, amp, decay=1.6):
    t = np.arange(int(4 * SR)) / SR
    f = hz(m)
    v = np.sin(2*np.pi*f*t) + 0.3*np.sin(2*np.pi*2.01*f*t)*np.exp(-t*3)
    add(buf, at, amp * v * np.exp(-t / decay) * np.clip(t / 0.02, 0, 1) * np.clip((4 - t), 0, 1))

def noise(lo, hi, amp, swell=0.5, cycles=3):
    spec = np.fft.rfft(rng.standard_normal(N))
    f = np.fft.rfftfreq(N, 1 / SR)
    shape = 1 / (1 + (lo / np.maximum(f, 1)) ** 4) / (1 + (f / hi) ** 4)
    x = np.fft.irfft(spec * shape, N)
    x /= np.std(x)
    t = np.arange(N) / SR
    return amp * x * (1 - swell + swell * (0.5 + 0.5*np.sin(2*np.pi*cycles*t/LEN + rng.random()*6)))

def chirp(buf, at, f0, f1, dur, amp):
    t = np.arange(int(dur * SR)) / SR
    f = f0 + (f1 - f0) * t / dur
    add(buf, at, amp * np.sin(2*np.pi*np.cumsum(f)/SR) * np.sin(np.pi*t/dur) ** 2)

def village():
    b = np.zeros(N)
    pad(b, [[48,55,64],[53,57,65],[45,52,60],[55,59,62]], 0.09)
    for at, m in [(2,76),(5.5,79),(10,72),(14,74),(18.5,81),(23,79),(27,76),(30,72)]:
        bell(b, at, m, 0.05)
    b += noise(200, 900, 0.008, 0.7, 2)
    for at in (1.2, 6.8, 12.5, 13.6, 20.3, 26.1):
        base = rng.uniform(2600, 3600)
        for i in range(rng.integers(2, 5)):
            chirp(b, at + i*0.16, base, base*1.35, 0.09, 0.035)
    return b

def town():
    b = np.zeros(N)
    pad(b, [[45,52,60,64],[41,48,57,64],[48,55,59,64],[43,50,59,62]], 0.075)
    for at, m in [(3,69),(7,72),(11.5,76),(16,71),(21,67),(26,69)]:
        bell(b, at, m, 0.055, 2.2)
    b += noise(150, 700, 0.022, 0.8, 3)          # باد
    for _ in range(90):                          # خش‌خش برگ
        at = rng.choice([4, 13, 22, 29]) + rng.normal(0, 0.6)
        t = np.arange(int(0.05*SR))/SR
        add(b, at, 0.012 * np.diff(rng.standard_normal(len(t)+1)) * np.sin(np.pi*t/0.05)**2)
    return b

def city():
    b = np.zeros(N)
    pad(b, [[50,57,65,69],[46,53,62,69],[53,60,64,69],[48,55,62,64]], 0.07, 0.35)
    for at, m in [(1,74),(4,77),(9,81),(12,76),(17,72),(20,74),(25,81),(28.5,77)]:
        bell(b, at, m, 0.04, 1.2)
    b += noise(40, 250, 0.025, 0.4, 2)           # همهمه‌ی دور
    t = np.arange(int(5*SR))/SR
    for at in (5, 15, 24):                       # ماشینِ رد شدنی
        x = noise(150, 900, 0.03, 0)[:len(t)]
        add(b, at, x * np.sin(np.pi*t/5)**4)
    return b

def metropolis():
    b = np.zeros(N)
    pad(b, [[45,52,59,60],[41,48,55,57],[38,45,53,60],[40,47,55,59]], 0.085, 0.15)
    for at, m in [(3,71),(9.5,72),(15,67),(19,69),(27,64)]:
        bell(b, at, m, 0.05, 2.5)
    b += noise(30, 180, 0.02, 0.3, 1)
    at = 0.3
    while at < LEN:                              # جیرجیرک
        for i in range(3):
            chirp(b, at + i*0.055, 4300, 4300, 0.035, 0.012)
        at += 1.6
    return b

def future():
    b = np.zeros(N)
    pad(b, [[40,52,59,66],[36,48,59,64],[43,50,59,66],[38,50,57,64]], 0.075, 0.4)
    for k in range(32):                          # آرپژ دور و کم‌صدا
        if k % 8 in (0, 3, 5):
            bell(b, k + 0.25, [76,78,83,71][k//8], 0.028, 1.0)
    b += noise(300, 2500, 0.006, 0.9, 4)
    for at in (6, 19, 28):                       # سفینه‌ی رد شدنی
        t = np.arange(int(3*SR))/SR
        f = 260 - 120*t/3
        add(b, at, 0.022*np.sin(2*np.pi*np.cumsum(f)/SR)*np.sin(np.pi*t/3)**4)
    return b

out = sys.argv[1]

def encode(x, name):
    wav = os.path.join(tempfile.gettempdir(), 'track.wav')
    with wave.open(wav, 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((x * 32767).astype(np.int16).tobytes())
    path = f'{out}/{name}.ogg'
    subprocess.run(['ffmpeg','-y','-loglevel','error','-i',wav,'-c:a','libvorbis','-q:a','2',path], check=True)
    print(path, round(float(np.abs(x).max()),2))

def battle():
    """مارش مسابقه (ملودی خودمون). لوپ دایره‌ایه: دنباله‌ی آخر می‌ریزه اولش.

    توی فایل دو دور پشت هم هست، که لوپ وسط فایل بی‌درز باشه؛ مسابقه هم
    کوتاه‌تر از یه دوره. آخرش یه همپوشانی کوتاه برای پخش‌کننده‌ی بعدی داره.
    """
    beat, bars = 60 / 116, 32
    N = int(SR * bars * 4 * beat)
    rng = np.random.default_rng(7)
    mix = np.zeros(N)
    hz = lambda m: 440 * 2 ** ((m - 69) / 12)
    def put(b,sig):           # دایره‌ای: دنباله‌ی آخر می‌ریزه اول، پس لوپ درز نداره
        i=int(round(b*beat*SR))%N
        np.add.at(mix,(i+np.arange(len(sig)))%N,sig)
    T=lambda d:np.arange(int(d*SR))/SR
    def env(t,d,a,r): return np.clip(t/a,0,1)*np.clip((d+r-t)/r,0,1)
    def tone(m,d,a,r,harm,roll,bright=0.0,vib=0.0,det=(-6,0,7)):
        t=T(d+r); x=0; f=hz(m)
        b=np.clip(t/max(a*2.5,0.01),0,1)          # زنگِ برنجی کم‌کم باز می‌شه
        for c in det:
            ph=2*np.pi*f*2**(c/1200)*t + vib*np.sin(2*np.pi*5.3*t+rng.random()*6)*np.clip(t*2,0,1)
            for k in range(1,harm+1):
                if f*k>SR*0.42: break
                amp=1/k**roll*(1 if k<3 else (1-bright)+bright*b)
                x=x+amp*np.sin(k*ph+rng.random()*6)
        return x*env(t,d,a,r)/len(det)
    def brass(b,m,len_,g):  put(b,g*tone(m,len_*beat*0.92,0.045,0.18,14,1.05,0.8,0.5))
    def strings(b,m,len_,g,a=0.12): put(b,g*tone(m,len_*beat,a,0.35,10,1.25,0,0.6,(-11,-3,4,12)))
    def timp(b,m,g):
        t=T(1.3); ph=2*np.pi*np.cumsum(hz(m)*(1+0.25*np.exp(-t*25)))/SR
        put(b,g*((np.sin(ph)+0.4*np.sin(1.5*ph))*np.exp(-t*4)+0.3*rng.standard_normal(len(t))*np.exp(-t*60)))
    def snare(b,g):
        t=T(0.14); put(b,g*np.diff(rng.standard_normal(len(t)+1))*np.exp(-t*35))
    def cymbal(b,g,d,rise=False):
        t=T(d); n=np.diff(rng.standard_normal(len(t)+1))
        put(b,g*n*((t/d)**2.5*np.clip((d-t)/0.05,0,1) if rise else np.exp(-t*2.2)))

    C={'Dm':(38,[62,65,69]),'F':(41,[60,65,69]),'Gm':(43,[62,67,70]),'Bb':(34,[62,65,70]),
       'C':(36,[60,64,67]),'A':(45,[61,64,69]),'Asus':(45,[62,64,69])}
    A=['Dm','F','Gm','Dm','Bb','C','Dm','A']
    B=['Bb','C','Dm','Dm','Gm','Bb','Asus','A']
    prog=A+A+B+A
    # ملودی اصلی (ساخته‌ی خودمون): (نت، چند ضرب)
    mA=[(62,1.5),(65,.5),(67,1),(69,1), (72,2),(70,1),(69,1), (67,1.5),(69,.5),(70,1),(74,1), (69,3),(65,1),
        (70,1.5),(72,.5),(74,2), (76,1),(74,1),(72,1),(67,1), (69,1.5),(72,.5),(74,2), (73,3),(None,1)]
    mB=[(77,3),(74,1), (76,3),(72,1), (74,1),(72,1),(69,1),(65,1), (69,4),
        (70,2),(74,2), (77,2),(74,2), (76,4), (73,2),(69,1),(73,1)]
    for bar,ch in enumerate(prog):
        at=bar*4; root,notes=C[ch]; sec=bar//8
        for q in range(8):   # اوستیناتوی زهی
            strings(at+q/2, root+12+(7 if q%4==2 else 0), .32, 0.10 if q%2==0 else 0.065, a=0.015)
        strings(at,root,4,0.10)
        for m in notes: strings(at,m,4,0.035 if sec!=2 else 0.06)
        timp(at,root,0.30); timp(at+2,root if bar%2==0 else root+7,0.18)
        if sec!=2:
            for o,g in ((0,.05),(1,.03),(1.5,.022),(1.75,.022),(2,.045),(3,.03),(3.5,.025)): snare(at+o,g)
            if sec in (1,3):   # ضربه‌های برنج
                for o in (1,3):
                    for m in notes: brass(at+o,m,.35,0.035)
        if bar%8==7:
            for q in range(8): timp(at+2+q/4,root,0.07+0.025*q)
            cymbal(at+2,0.045,2*beat,rise=True)
        if bar%8==0: cymbal(at,0.04,2.0)
    def melody(start,notes,g,octave=0,double=False):
        b=start*4
        for m,l in notes:
            if m:
                brass(b,m+octave,l,g)
                if double: brass(b,m+octave-12,l,g*0.6); strings(b,m+octave+12,l,g*0.3,a=0.05)
            b+=l
    melody(0,mA,0.13,-0)
    melody(8,mA,0.15,0,True)
    b=64
    for m,l in mB: strings(b,m,l,0.13,a=0.09); brass(b,m-12,l,0.055); b+=l
    melody(24,mA,0.17,0,True)

    # طنین سالن، دایره‌ای
    t=T(1.8); ir=rng.standard_normal(len(t))*np.exp(-t*3.6)
    ir=np.convolve(ir,np.ones(6)/6,'same'); ir/=np.sqrt(np.sum(ir**2))
    wet=np.fft.irfft(np.fft.rfft(mix)*np.fft.rfft(ir,N),N)
    x=mix+0.32*wet
    x*=0.16/np.sqrt(np.mean(x**2)); x=np.tanh(x*1.1)/1.1

    n = SR // 4                     # همپوشانی؛ با battleOverlap توی arena_music.dart یکیه
    y = np.concatenate([x, x, x[:n]])
    y[:n] *= np.linspace(0, 1, n)
    y[-n:] *= np.linspace(1, 0, n)
    return y

for i, make in enumerate([village, town, city, metropolis, future], 1):
    x = make()
    x *= 0.09 / np.sqrt(np.mean(x**2))           # بلندی یکسان
    x = np.clip(x, -0.9, 0.9)
    # محو شدن اول و آخر (هم‌توان)، برای همپوشانی موقع تکرار. با arena_music.dart یکیه.
    ramp = np.sin(np.linspace(0, np.pi / 2, FADE * SR))
    x[:len(ramp)] *= ramp
    x[-len(ramp):] *= ramp[::-1]
    # ogg، چون mp3 موقع تکرار یه مکث کوچیک داره.
    encode(x, make.__name__)
encode(battle(), 'battle')
