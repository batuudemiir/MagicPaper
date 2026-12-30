#!/usr/bin/env python3
"""MagicPaper ara yüz ve bildirim sesleri: yumuşak synth ve kâğıt. Lisans gerekmez.

    python3 Tools/make_ui_sounds.py      (numpy ve scipy ister)

Çıktı: MagicPaper/DesignSystem/Sounds. Uygulama içi .m4a, bildirimler .caf (Linear PCM;
iOS bildirimde AAC çalmaz). Düzey, telefon hoparlörünün duyduğu bantta (300 Hz üstü)
en gür 60 ms'ye göre eşitlenir: bildirim gür, ara yüz kısık. Kurallar: docs/RAGI.md.
"""
import os
import subprocess
import sys
import tempfile
import wave

import numpy as np
from scipy.signal import butter, sosfilt

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "MagicPaper", "DesignSystem", "Sounds")
SR=44100; rng=np.random.default_rng(11)
T=lambda d:np.arange(int(d*SR))/SR
hz=lambda m:440*2**((m-69)/12)
def bant(x,a,b,n=2): return sosfilt(butter(n,[a,b],'band',fs=SR,output='sos'),x)
def gur(d,a,b): return bant(rng.normal(0,1,int(d*SR)),a,b)
def syn(m,d,parlak=7,kap=9,son=5,atak=.006):
    """Üç hafif kaymış ses; parlak başlar, hemen yumuşar."""
    t=T(d);kes=1.3+parlak*np.exp(-t*kap);s=np.zeros(len(t))
    for dd,g in((-.003,.6),(0,1),(.003,.6)):
        f=hz(m)*(1+dd);fz=rng.uniform(0,6)
        for k in range(1,9):
            if f*k<14000:s+=g*np.sin(2*np.pi*f*k*t+fz*(k>1))/k**1.2/(1+(k/kes)**4)
    return s*np.minimum(1,t/atak)*np.exp(-t*son)*np.clip((d-t)/.05,0,1)
def pop(f0,f1,d,son=45):
    t=T(d);f=f1+(f0-f1)*np.exp(-t*60);return np.sin(2*np.pi*np.cumsum(f)/SR)*np.exp(-t*son)*np.minimum(1,t/.002)
def kagit(d,a=1400,b=8000,tepe=.6):
    t=T(d)/d;z=np.where(t<tepe,(t/tepe)**2,((1-t)/(1-tepe))**1.5);p=1+.5*np.interp(T(d),np.linspace(0,d,14),rng.uniform(-1,1,14))
    return gur(d,a,b)*z*p
def tik(d=.02,a=2500,b=9000): return gur(d,a,b)*np.exp(-T(d)*260)
def koy(d,*n):
    x=np.zeros(int(d*SR))
    for t,s,g in n:
        i=int(t*SR);e=min(len(x),i+len(s));x[i:e]+=s[:e-i]*g
    return x
def oda(x,w=.2):
    y=x.copy()
    for d,g in((.023,.5),(.041,.4),(.067,.3),(.101,.2),(.149,.12)):
        k=int(d*SR);e=np.zeros_like(x);e[k:]=x[:-k];y+=sosfilt(butter(1,3500,fs=SR,output='sos'),e)*g*w*2
    return y
G5,A5,B5,D6,E6,G6=79,81,83,86,88,91
nota=lambda *n,d=.9,son=5,ad=.11,p=7:[(i*ad,syn(m,d,p,9,son),1) for i,m in enumerate(n)]


# ad: (üretici, düzey dB)
SOUNDS = {
    # Masal bitti.
    "mp_ending": (lambda:oda(koy(2.2,*nota(G5,B5,D6,d=1.5,son=3.2,ad=.19),(.38,syn(67,1.7,2,6,2.6,.03),.4),(.38,syn(74,1.7,2,6,2.6,.03),.3))), -18),
    # Rozet ya da süs kazanıldı.
    "mp_earned": (lambda:oda(koy(1.2,*nota(B5,E6,d=.9,son=5.5,ad=.10))), -20),
    # Sayfa çevrildi. Üç benzer hışırtı: art arda aynısı duyulmaz.
    "mp_page": (lambda:koy(.42,(0,kagit(.34,1500,7500,.62),1),(.30,gur(.05,500,1800)*np.exp(-T(.05)*70),.8)), -35),
    "mp_page_2": (lambda:koy(.42,(0,kagit(.30,1500,7500,.62),1),(.30,gur(.05,500,1800)*np.exp(-T(.05)*70),.8)), -35),
    "mp_page_3": (lambda:koy(.42,(0,kagit(.37,1500,7500,.62),1),(.30,gur(.05,500,1800)*np.exp(-T(.05)*70),.8)), -35),
    # Plan seçildi.
    "mp_pick": (lambda:koy(.16,(0,pop(420,784,.14,30),1),(0,tik(.01),.08)), -31),
    # Premium açıldı.
    "mp_premium": (lambda:oda(koy(2.0,(0,kagit(.18,1600,8000,.85),.3),*[(t+.16,s,g) for t,s,g in nota(G5,D6,G6,d=1.4,son=3.4,ad=.14)],(.44,syn(67,1.4,3,6,3,.02),.45),(.44,syn(83,1.4,3,6,3,.02),.35))), -19),
    # Çıkartma yapıştı.
    "mp_sticker": (lambda:koy(.42,(0,kagit(.17,2500,10000,.85),.5),(.19,pop(300,660,.14,28),1),(.19,tik(),.3)), -29),
    # Masal saati bildirimi.
    "mp_notify_story": (lambda:oda(koy(1.5,(0,kagit(.16,1800,9000,.85),.35),(.15,syn(G5,.9,9,8,5),1),(.33,syn(D6,1.1,9,8,4),1.05),(.33,syn(67,1.1,3,6,4),.35))), -15),
    # Deneme bitiyor bildirimi.
    "mp_notify_trial": (lambda:oda(koy(1.0,(0,syn(D6,.8,6,9,6),1),(0,syn(74,.8,3,8,6),.4))), -17),
    # Abonelik ekranı açıldı.
    "mp_paywall": (lambda:oda(koy(1.1,(0,kagit(.3,1300,7000,.6),.5),(.22,syn(74,.8,2,6,4.5,.05),.35),(.22,syn(79,.8,2,6,4.5,.05),.25))), -33),
}

# Batuhan bu üçünde ElevenLabs sesini seçti
# (30 Aralık 2026). ElevenLabs çocuk uygulaması için yazılı onay vermeden App Store'a
# çıkamaz; onay gelmezse `--replace-elevenlabs` bizim karşılıklarını yazar.
OWN_VERSIONS = {
    # Masal ciltlendi.
    "mp_ready": (lambda:oda(koy(1.5,(0,kagit(.2,1500,8000,.8),.25),*[(t+.16,s,g) for t,s,g in nota(D6,G6,d=1.1,son=4.5,ad=.13)],(.29,syn(67,1.1,2,6,4),.35))), -20),
    # Listem'e eklendi.
    "mp_heart": (lambda:oda(koy(.6,(0,pop(380,784,.12,26),.6),(.07,syn(D6,.45,6,12,8),.5))), -29),
    # Oyunda bir daha dene.
    "mp_retry": (lambda:oda(koy(.6,(0,syn(A5,.28,3,14,12),.7),(.13,syn(A5,.4,3,14,9),.55))), -30),
}


def loudness(x):
    y = sosfilt(butter(2, 300, "high", fs=SR, output="sos"), np.r_[x, np.zeros(SR // 10)]) ** 2
    n = int(0.06 * SR)
    c = np.r_[0, np.cumsum(y)]
    return 10 * np.log10((c[n:] - c[:-n]).max() / n)


def finished(x, level):
    """Baştaki sessizliği atar (ses dokunuşa geç kalmasın), uçları yumuşatır, düzeyi ayarlar."""
    n = int(0.004 * SR)
    e = np.sqrt(np.convolve(x ** 2, np.ones(n) / n, "same"))
    loud = np.where(e > e.max() * 0.03)[0]
    tail = np.where(e > e.max() * 0.02)[0][-1]
    y = x[max(0, loud[0] - n):min(len(x), tail + int(0.03 * SR))].copy()
    a, b = int(0.003 * SR), min(len(y) // 3, int(0.04 * SR))
    y[:a] *= np.linspace(0, 1, a)
    y[-b:] *= np.linspace(1, 0, b)
    y *= 10 ** ((level - loudness(y)) / 20)
    return y * min(1, 0.89 / np.abs(y).max())


def main():
    chosen = OWN_VERSIONS if "--replace-elevenlabs" in sys.argv else SOUNDS
    with tempfile.TemporaryDirectory() as scratch:
        for name, (make, level) in chosen.items():
            y = finished(make(), level)
            source = os.path.join(scratch, name + ".wav")
            with wave.open(source, "wb") as f:
                f.setnchannels(1)
                f.setsampwidth(2)
                f.setframerate(SR)
                f.writeframes((y * 32767).astype("<i2").tobytes())
            notify = name.startswith("mp_notify")
            target = os.path.join(OUT, name + (".caf" if notify else ".m4a"))
            codec = ["-c:a", "pcm_s16le"] if notify else ["-c:a", "aac", "-b:a", "96k"]
            subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", source, "-map_metadata", "-1", *codec, target], check=True)
            print(f"{name}: {len(y) / SR:.2f} sn, düzey {loudness(y):.1f} dB, {os.path.getsize(target)} bayt")


if __name__ == "__main__":
    main()
