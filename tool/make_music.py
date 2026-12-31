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
    """موزیک مسابقه: تند و جنگی، ۷۶ ثانیه که توی مسابقه تکرار نشه."""
    length, beat = 76, 60 / 140
    b = np.zeros(SR * length)
    def put(at, sig):
        i = int(at * SR)
        sig = sig[:max(0, len(b) - i)]
        b[i:i + len(sig)] += sig
    def t_of(d): return np.arange(int(d * SR)) / SR
    def drum(at, f, amp, d=0.45):
        t = t_of(d)
        phase = 2 * np.pi * np.cumsum(f * (1 + 0.9 * np.exp(-t * 30))) / SR
        put(at, amp * np.sin(phase) * np.exp(-t * 9))
        put(at, amp * 0.25 * rng.standard_normal(len(t)) * np.exp(-t * 45))
    def tick(at, amp):
        t = t_of(0.05)
        put(at, amp * np.diff(rng.standard_normal(len(t) + 1)) * np.exp(-t * 90))
    def saw(m, d, harmonics):
        t = t_of(d)
        return sum(np.sin(2 * np.pi * hz(m) * k * t) / k for k in range(1, harmonics))
    roots = [38, 38, 34, 36]          # ر، ر، سی‌بمل، دو
    bars = int(length / (4 * beat)) + 1
    for bar in range(bars):
        start, root = bar * 4 * beat, roots[bar % 4]
        for q, amp in ((0, .5), (1.5, .3), (2, .45), (3, .28), (3.5, .34)):
            drum(start + q * beat, 55, amp)
        for q in range(8):
            at = start + q * beat / 2
            v = saw(root + (12 if q in (3, 6) else 0), beat / 2, 7)
            t = t_of(beat / 2)
            put(at, 0.11 * v * np.clip(t / 0.01, 0, 1) * np.exp(-t * 7))
            tick(at + beat / 4, 0.03)
        t = t_of(4 * beat)
        env = np.clip(t / 0.3, 0, 1) * np.clip((4 * beat - t) / 0.3, 0, 1)
        for m in (root + 24, root + 31):
            put(start, 0.035 * env * saw(m, 4 * beat, 5))
        if bar % 4 == 3:              # ضربِ پرشونده آخر هر چهار میزان
            for q in range(8):
                drum(start + 2 * beat + q * beat / 4, 90 - q * 4, 0.12 + q * 0.03, 0.25)
        if bar >= 8 and bar % 2 == 0:  # شیپور
            for k, m in enumerate((root + 36, root + 39, root + 43)):
                t = t_of(beat)
                env = np.clip(t / 0.05, 0, 1) * np.clip((beat - t) / 0.1, 0, 1)
                put(start + k * beat, 0.05 * env * saw(m, beat, 6))
    b *= 0.13 / np.sqrt(np.mean(b ** 2))
    b = np.tanh(b * 1.2) / 1.2
    n = FADE * SR
    b[-n:] *= np.linspace(1, 0, n)
    b[:SR // 20] *= np.linspace(0, 1, SR // 20)
    return b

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
