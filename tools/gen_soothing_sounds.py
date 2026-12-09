"""달래기 소리 · 톡톡 효과음 생성 스크립트.

파이썬 표준 라이브러리(wave/math)와 numpy만으로 잡음·클리핑 없이 부드럽게
이어지는(seamless loop) 오디오를 만든다. 결과는 assets/sounds/ 에 저장한다.

사용: python3 tools/gen_soothing_sounds.py
"""

from __future__ import annotations

import math
import os
import struct
import wave

import numpy as np

SR = 44100
OUT_DIR = os.path.join(os.path.dirname(__file__), '..', 'assets', 'sounds')

rng = np.random.default_rng(20261209)


# ---------------------------------------------------------------- 기본 도구
def t_axis(seconds: float) -> np.ndarray:
    return np.arange(int(round(seconds * SR))) / SR


def one_pole_lowpass(x: np.ndarray, cutoff: float) -> np.ndarray:
    """1차 저역 통과(부드러운 고역 제거)."""
    a = math.exp(-2.0 * math.pi * cutoff / SR)
    y = np.empty_like(x)
    acc = 0.0
    for i in range(len(x)):
        acc = (1 - a) * x[i] + a * acc
        y[i] = acc
    return y


def one_pole_highpass(x: np.ndarray, cutoff: float) -> np.ndarray:
    return x - one_pole_lowpass(x, cutoff)


def bandpass(x: np.ndarray, low: float, high: float) -> np.ndarray:
    return one_pole_highpass(one_pole_lowpass(x, high), low)


def pink_noise(n: int) -> np.ndarray:
    """1/f 잡음(자궁·백색소음 계열). Voss-McCartney 근사."""
    rows = 16
    out = np.zeros(n)
    for r in range(rows):
        step = 2 ** r
        vals = rng.normal(0, 1, int(math.ceil(n / step)) + 1)
        out += np.repeat(vals, step)[:n]
    out /= rows
    return out / (np.max(np.abs(out)) + 1e-9)


def brown_noise(n: int) -> np.ndarray:
    w = rng.normal(0, 1, n)
    b = np.cumsum(w)
    b -= np.linspace(0, b[-1], n)  # 느린 흐름만 남기고 DC 제거
    return b / (np.max(np.abs(b)) + 1e-9)


def smooth_random(n: int, rate_hz: float) -> np.ndarray:
    """아주 느리게 흔들리는 0~1 랜덤 컨트롤(숨소리, 빗소리 세기)."""
    count = max(2, int(n / SR * rate_hz) + 2)
    pts = rng.uniform(0, 1, count)
    xs = np.linspace(0, count - 1, n)
    lo = np.floor(xs).astype(int).clip(0, count - 2)
    frac = xs - lo
    frac = frac * frac * (3 - 2 * frac)
    return pts[lo] * (1 - frac) + pts[lo + 1] * frac


def fade_edges(x: np.ndarray, ms: float = 8.0) -> np.ndarray:
    k = int(SR * ms / 1000)
    ramp = np.linspace(0, 1, k)
    x[:k] *= ramp
    x[-k:] *= ramp[::-1]
    return x


def loopify(x: np.ndarray, xfade: float = 2.0) -> np.ndarray:
    """끝을 앞머리에 크로스페이드해 이음매 없이 반복되게 만든다."""
    k = int(SR * xfade)
    body = x[:-k]
    tail = x[-k:]
    ramp = np.linspace(0, 1, k)
    # 등파워(equal-power) 크로스페이드: 이어 붙이는 지점에서 볼륨이 꺼지지 않는다.
    head = body[:k]
    mixed = head * np.sqrt(ramp) + tail * np.sqrt(1 - ramp)
    body[:k] = mixed
    return body


def normalize(x: np.ndarray, target_rms_db: float = -21.0, peak_ceiling: float = 0.7) -> np.ndarray:
    x = x - float(np.mean(x))  # DC 성분 제거(반복 이음매 클릭 방지)
    rms = np.sqrt(np.mean(x ** 2)) + 1e-12
    target = 10 ** (target_rms_db / 20)
    x = x * (target / rms)
    peak = np.max(np.abs(x))
    if peak > peak_ceiling:
        x = x * (peak_ceiling / peak)
    # 아주 약한 새추레이션으로 디지털 클리핑 없이 부드럽게 마무리
    return np.tanh(x * 1.02) * 0.99


def save_wav(name: str, x: np.ndarray, peak_ceiling: float = 0.7, rms_db: float = -21.0) -> None:
    x = normalize(x, rms_db, peak_ceiling)
    data = (np.clip(x, -1, 1) * 32767).astype('<i2')
    path = os.path.join(OUT_DIR, name)
    with wave.open(path, 'wb') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())
    print(f'{name:16s} {len(x) / SR:5.1f}s  peak {np.max(np.abs(x)):.2f}  rms {np.sqrt(np.mean(x ** 2)):.3f}')


# ---------------------------------------------------------------- 1. 쉬~ 소리
def make_shush() -> np.ndarray:
    seconds = 16.0
    t = t_axis(seconds)
    n = len(t)

    # 자궁 속 소리: 저역이 풍부한 핑크 노이즈 + 아주 부드러운 바람 소리
    hiss = bandpass(pink_noise(n), 90, 2400)
    air = bandpass(one_pole_lowpass(rng.normal(0, 1, n), 1200), 300, 1200) * 0.25

    # '쉬~' 숨결: 4초 주기로 천천히 커졌다 작아진다.
    cycle = 4.0
    breath = 0.62 + 0.38 * (0.5 - 0.5 * np.cos(2 * math.pi * t / cycle))
    flutter = 0.94 + 0.06 * smooth_random(n, 2.5)
    env = breath * flutter

    body = brown_noise(n) * 0.28
    x = (hiss * env + air * env + body * (0.6 + 0.4 * env)) * 0.9
    x = one_pole_lowpass(x, 3800)
    return loopify(fade_edges(x, 30), xfade=2.5)


# ---------------------------------------------------------------- 2. 빗소리
def make_rain() -> np.ndarray:
    seconds = 18.0
    t = t_axis(seconds)
    n = len(t)

    base = bandpass(pink_noise(n), 400, 7000) * 0.55
    air = bandpass(rng.normal(0, 1, n), 1800, 9000) * 0.2
    drift = 0.75 + 0.25 * smooth_random(n, 0.35)
    x = (base + air) * drift

    # 빗방울: 짧게 톡 떨어지는 고역 버스트 수백 개
    drops = np.zeros(n)
    for _ in range(int(seconds * 26)):
        pos = int(rng.uniform(0, n - 1))
        length = int(SR * rng.uniform(0.012, 0.05))
        if pos + length >= n:
            continue
        tt = np.arange(length) / SR
        f = rng.uniform(1400, 4200)
        burst = np.sin(2 * math.pi * f * tt) * np.exp(-tt * rng.uniform(55, 130))
        burst *= rng.uniform(0.05, 0.22)
        drops[pos:pos + length] += burst
    x += drops

    # 멀리서 들리는 천둥 같은 저역
    rumble = one_pole_lowpass(brown_noise(n), 120) * 0.22 * (0.6 + 0.4 * smooth_random(n, 0.12))
    x += rumble
    x = one_pole_lowpass(x, 6500)
    return loopify(fade_edges(x, 30), xfade=2.5)


# ---------------------------------------------------------------- 3. 오르골
def note_hz(midi: float) -> float:
    return 440.0 * 2 ** ((midi - 69) / 12)


def music_box_note(freq: float, seconds: float, vel: float = 1.0) -> np.ndarray:
    """오르골 쇠막대 소리: 배음 몇 개가 빠르게 사라진다."""
    t = t_axis(seconds)
    partials = [(1.0, 1.0), (2.0, 0.42), (3.01, 0.18), (4.17, 0.08), (5.43, 0.04)]
    sig = np.zeros(len(t))
    for mult, amp in partials:
        decay = 2.1 / (1 + 0.85 * mult)
        sig += amp * np.sin(2 * math.pi * freq * mult * t + rng.uniform(0, 0.4)) * np.exp(-t / decay)
    attack = np.minimum(t / 0.006, 1.0)
    sig *= attack * vel
    return sig


def make_music_box() -> np.ndarray:
    bpm = 60.0
    beat = 60.0 / bpm  # 1초
    bars = 4
    seconds = bars * 4 * beat  # 16초
    n = int(seconds * SR)
    x = np.zeros(n + SR * 4)

    # 3화음 진행: C - Am - F - G (한 마디씩)
    chords = [
        ('C', [60, 64, 67]),
        ('Am', [57, 60, 64]),
        ('F', [65, 69, 72]),
        ('G', [55, 59, 62]),
    ]
    # 잔잔한 멜로디(4분음표 기준 위치, 음, 세기)
    melody = [
        (0.0, 76, 0.85), (2.0, 79, 0.7),
        (4.0, 81, 0.85), (6.0, 79, 0.65),
        (8.0, 76, 0.85), (10.0, 72, 0.7),
        (12.0, 74, 0.8), (14.0, 67, 0.7), (15.0, 71, 0.55),
    ]

    for bar_index, (_, tones) in enumerate(chords):
        bar_start = bar_index * 4 * beat
        # 아르페지오: 한 박에 하나씩, 위로 올라갔다 내려온다.
        pattern = [tones[0], tones[1], tones[2], tones[0] + 12,
                   tones[2], tones[1], tones[2], tones[0] + 12]
        for k, midi in enumerate(pattern):
            start = bar_start + k * beat / 2
            vel = 0.30 if k % 2 == 0 else 0.22
            seg = music_box_note(note_hz(midi), 1.6, vel)
            pos = int(start * SR)
            x[pos:pos + len(seg)] += seg

    for beat_pos, midi, vel in melody:
        seg = music_box_note(note_hz(midi), 2.6, vel)
        pos = int(beat_pos * SR)
        x[pos:pos + len(seg)] += seg

    # 아주 옅은 공간감(짧은 반사음 몇 개)
    for delay_ms, gain in [(63, 0.20), (131, 0.13), (197, 0.08), (289, 0.05)]:
        d = int(SR * delay_ms / 1000)
        x[d:] += x[:-d] * gain
    x = one_pole_lowpass(x, 7000)
    x = x[:n + int(SR * 1.5)]
    return loopify(x, xfade=1.5)


# ---------------------------------------------------------------- 4. 심장박동
def make_heartbeat() -> np.ndarray:
    bpm = 60.0
    beat = 60.0 / bpm
    seconds = 16.0
    n = int(seconds * SR)
    x = np.zeros(n)

    def thump(freq_start: float, freq_end: float, seconds_len: float, gain: float) -> np.ndarray:
        t = t_axis(seconds_len)
        freq = freq_start + (freq_end - freq_start) * (t / seconds_len)
        phase = 2 * math.pi * np.cumsum(freq) / SR
        body = np.sin(phase) + 0.35 * np.sin(2 * phase) + 0.12 * np.sin(3 * phase)
        env = np.exp(-t / (seconds_len * 0.30)) * np.minimum(t / 0.008, 1.0)
        # 심장의 '먹먹함'을 주는 아주 낮은 잡음
        soft = one_pole_lowpass(rng.normal(0, 1, len(t)), 90) * np.exp(-t / (seconds_len * 0.22))
        return (body * env + soft * 0.5) * gain

    for i in range(int(seconds / beat)):
        start = i * beat
        lub = thump(58, 42, 0.30, 0.95)
        dub = thump(52, 38, 0.24, 0.62)
        p1 = int(start * SR)
        p2 = int((start + 0.30) * SR)
        x[p1:p1 + len(lub)] += lub
        x[p2:p2 + len(dub)] += dub

    x = one_pole_lowpass(x, 320)
    return loopify(fade_edges(x, 20), xfade=1.0)


# ---------------------------------------------------------------- 톡톡 효과음
def make_pop_sfx() -> None:
    # 1) 톡: 짧게 튀는 물방울
    t = t_axis(0.14)
    f = 900 * np.exp(-t * 26) + 220
    phase = 2 * math.pi * np.cumsum(f) / SR
    tok = np.sin(phase) * np.exp(-t / 0.035) * 0.9
    tok += bandpass(rng.normal(0, 1, len(t)), 800, 5000) * np.exp(-t / 0.012) * 0.35
    save_wav('pop_tok.wav', tok, rms_db=-12.0)

    # 2) 뽀글: 비눗방울이 터지는 소리
    t = t_axis(0.22)
    f = 420 + 900 * np.exp(-t * 14)
    phase = 2 * math.pi * np.cumsum(f) / SR
    bubble = np.sin(phase) * np.exp(-t / 0.05)
    bubble += np.sin(phase * 2.02) * np.exp(-t / 0.03) * 0.3
    save_wav('pop_bubble.wav', bubble, rms_db=-13.0)

    # 3) 딩동: 반짝이는 종소리
    t = t_axis(0.34)
    ding = np.zeros(len(t))
    for mult, amp, dec in [(1.0, 1.0, 0.11), (2.0, 0.4, 0.07), (3.0, 0.18, 0.05), (4.5, 0.08, 0.03)]:
        ding += amp * np.sin(2 * math.pi * 1320 * mult * t) * np.exp(-t / dec)
    save_wav('pop_ding.wav', ding, rms_db=-14.0)

    # 4) 반짝: 여러 음이 흩어지는 작은 차임
    t = t_axis(0.5)
    sparkle = np.zeros(len(t))
    for i, midi in enumerate([84, 88, 91, 96]):
        pos = int(i * 0.035 * SR)
        seg = music_box_note(note_hz(midi), 0.45, 0.4)
        end = min(len(t), pos + len(seg))
        sparkle[pos:end] += seg[:end - pos]
    save_wav('pop_sparkle.wav', sparkle, rms_db=-16.0)


def main() -> None:
    os.makedirs(OUT_DIR, exist_ok=True)
    save_wav('shush.wav', make_shush())
    save_wav('rain.wav', make_rain())
    save_wav('musicbox.wav', make_music_box())
    save_wav('heartbeat.wav', make_heartbeat())
    make_pop_sfx()
    total = sum(os.path.getsize(os.path.join(OUT_DIR, f)) for f in os.listdir(OUT_DIR))
    print(f'total {total / 1024 / 1024:.1f} MB')


if __name__ == '__main__':
    main()
