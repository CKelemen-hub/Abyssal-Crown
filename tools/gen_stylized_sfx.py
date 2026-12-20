"""Generate crisp, tight, stylized dark-fantasy anime combat SFX (44.1 kHz 16-bit WAV).

Replaces long/noisy realistic field recordings with punchy, musical, Hades-style
game SFX (0.07s - 0.95s, clean envelopes, zero harsh static, level-matched).

Run via Blender's Python (uses NumPy + stdlib wave):
    blender --background --factory-startup --python tools/gen_stylized_sfx.py
"""
import os
import wave
import numpy as np

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
SFX_DIR = os.path.join(ROOT, "assets", "audio", "sfx")
os.makedirs(SFX_DIR, exist_ok=True)
SR = 44100
RNG = np.random.default_rng(42)


def save_wav(name: str, samples: np.ndarray, peak: float = 0.82) -> None:
    s = samples.astype(np.float64)
    # Soft-clip saturation for warm, punchy game-audio polish.
    s = np.tanh(s * 1.35)
    m = np.max(np.abs(s)) + 1e-9
    s = (s / m) * peak
    # Tiny 3ms fade-in/out to guarantee zero clicks.
    fade = min(int(SR * 0.003), len(s) // 4)
    if fade > 0:
        s[:fade] *= np.linspace(0.0, 1.0, fade)
        s[-fade:] *= np.linspace(1.0, 0.0, fade)
    pcm = np.clip(s * 32767.0, -32767, 32767).astype(np.int16)
    path = os.path.join(SFX_DIR, name)
    with wave.open(path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm.tobytes())
    print(f"Generated {name} ({len(s)/SR:.2f}s, {os.path.getsize(path)} bytes)")


def bandpass(sig: np.ndarray, lo_hz: float, hi_hz: float) -> np.ndarray:
    freqs = np.fft.rfftfreq(len(sig), 1.0 / SR)
    spec = np.fft.rfft(sig)
    mask = np.clip((freqs - lo_hz) / max(lo_hz * 0.35, 20.0), 0.0, 1.0) * np.clip((hi_hz - freqs) / max(hi_hz * 0.35, 40.0), 0.0, 1.0)
    return np.fft.irfft(spec * mask, n=len(sig))


def sine_sweep(dur: float, f0: float, f1: float, exp_curve: bool = True) -> np.ndarray:
    t = np.linspace(0.0, dur, int(SR * dur), endpoint=False)
    if exp_curve and f0 > 0 and f1 > 0:
        freq = f0 * ((f1 / f0) ** (t / dur))
    else:
        freq = f0 + (f1 - f0) * (t / dur)
    phase = 2.0 * np.pi * np.cumsum(freq) / SR
    return np.sin(phase)


def main() -> None:
    # 1. slash_light.wav (0.20s): crisp dagger air-cut + bright steel "shing" overtone.
    dur = 0.20
    t = np.linspace(0.0, dur, int(SR * dur), endpoint=False)
    env = np.sin(np.pi * (t / dur)) ** 0.7 * np.exp(-t * 9.0)
    air = bandpass(RNG.normal(0.0, 1.0, len(t)), 1400.0, 6200.0) * env * 0.85
    steel = (sine_sweep(dur, 2600.0, 1400.0) * 0.35 + sine_sweep(dur, 4100.0, 2900.0) * 0.2) * np.exp(-t * 16.0)
    save_wav("slash_light.wav", air + steel, peak=0.72)

    # 2. slash_heavy.wav (0.30s): resonant Void Katana steel sweep + deep sub slice.
    dur = 0.30
    t = np.linspace(0.0, dur, int(SR * dur), endpoint=False)
    env = (1.0 - np.exp(-t * 90.0)) * np.exp(-t * 7.5)
    air = bandpass(RNG.normal(0.0, 1.0, len(t)), 700.0, 4800.0) * env * 0.8
    ring = (sine_sweep(dur, 1850.0, 920.0) * 0.4 + sine_sweep(dur, 3300.0, 2100.0) * 0.22) * np.exp(-t * 11.0)
    sub = sine_sweep(dur, 170.0, 58.0) * np.exp(-t * 12.0) * 0.55
    save_wav("slash_heavy.wav", air + ring + sub, peak=0.80)

    # 3. punch_whoosh.wav (0.18s): snappy martial-arts gale whip + tight air pop.
    dur = 0.18
    t = np.linspace(0.0, dur, int(SR * dur), endpoint=False)
    env = np.sin(np.pi * (t / dur)) ** 0.8 * np.exp(-t * 8.0)
    whoosh = bandpass(RNG.normal(0.0, 1.0, len(t)), 450.0, 2800.0) * env * 0.9
    pop = sine_sweep(dur, 240.0, 75.0) * np.exp(-t * 22.0) * 0.65
    save_wav("punch_whoosh.wav", whoosh + pop, peak=0.76)

    # 4. hit_impact.wav (0.15s): gratifying Hades-style punchy thwack + crisp transient snap.
    dur = 0.15
    t = np.linspace(0.0, dur, int(SR * dur), endpoint=False)
    body = sine_sweep(dur, 190.0, 48.0) * np.exp(-t * 26.0) * 1.0
    snap = bandpass(RNG.normal(0.0, 1.0, len(t)), 1200.0, 5000.0) * np.exp(-t * 48.0) * 0.55
    click = sine_sweep(dur, 980.0, 320.0) * np.exp(-t * 35.0) * 0.35
    save_wav("hit_impact.wav", body + snap + click, peak=0.82)

    # 5. dash.wav (0.24s): airy silk/wind phase-dash whoosh (smooth, zero harshness).
    dur = 0.24
    t = np.linspace(0.0, dur, int(SR * dur), endpoint=False)
    env = (1.0 - np.exp(-t * 55.0)) * np.exp(-t * 10.0)
    wind = bandpass(RNG.normal(0.0, 1.0, len(t)), 600.0, 3400.0) * env * 0.85
    tone = sine_sweep(dur, 520.0, 980.0) * env * 0.22
    save_wav("dash.wav", wind + tone, peak=0.68)

    # 6. lightning.wav (0.30s): crisp stylized anime electric snap-crackle (not 3.5s static!).
    dur = 0.30
    t = np.linspace(0.0, dur, int(SR * dur), endpoint=False)
    crack_env = np.exp(-t * 14.0) * (0.65 + 0.35 * np.sin(2.0 * np.pi * 48.0 * t))
    zap = bandpass(RNG.normal(0.0, 1.0, len(t)), 2200.0, 9000.0) * crack_env * 0.75
    chirp = sine_sweep(dur, 3200.0, 420.0) * np.exp(-t * 18.0) * 0.45
    punch = sine_sweep(dur, 210.0, 65.0) * np.exp(-t * 20.0) * 0.55
    save_wav("lightning.wav", zap + chirp + punch, peak=0.76)

    # 7. thunder.wav (0.65s): clean resonant stylized dragon-thunder boom + sub drop.
    dur = 0.65
    t = np.linspace(0.0, dur, int(SR * dur), endpoint=False)
    sub = sine_sweep(dur, 130.0, 34.0) * np.exp(-t * 5.2) * 1.0
    rumble = bandpass(RNG.normal(0.0, 1.0, len(t)), 80.0, 750.0) * np.exp(-t * 6.0) * 0.55
    crack = bandpass(RNG.normal(0.0, 1.0, len(t)), 1800.0, 6500.0) * np.exp(-t * 28.0) * 0.45
    save_wav("thunder.wav", sub + rumble + crack, peak=0.84)

    # 8. dark_cast.wav (0.42s): sleek resonant void crystal chord + dark bass pulse.
    dur = 0.42
    t = np.linspace(0.0, dur, int(SR * dur), endpoint=False)
    env = (1.0 - np.exp(-t * 45.0)) * np.exp(-t * 6.5)
    # Dark minor-9th shimmer (D4 + F4 + A4 + E5) + low void sweep.
    chord = (
        np.sin(2.0 * np.pi * 293.66 * t) * 0.30
        + np.sin(2.0 * np.pi * 349.23 * t) * 0.24
        + np.sin(2.0 * np.pi * 440.00 * t) * 0.22
        + np.sin(2.0 * np.pi * 659.25 * t) * 0.14
    ) * env
    sub = sine_sweep(dur, 145.0, 52.0) * np.exp(-t * 7.5) * 0.65
    wisp = bandpass(RNG.normal(0.0, 1.0, len(t)), 900.0, 3800.0) * np.exp(-t * 11.0) * 0.25
    save_wav("dark_cast.wav", chord + sub + wisp, peak=0.76)

    # 9. ultimate_trigger.wav (0.85s): dramatic anime time-stop bass drop + resonant shrine bell.
    dur = 0.85
    t = np.linspace(0.0, dur, int(SR * dur), endpoint=False)
    drop = sine_sweep(dur, 165.0, 32.0) * np.exp(-t * 3.8) * 1.0
    bell = (
        np.sin(2.0 * np.pi * 220.0 * t) * 0.35
        + np.sin(2.0 * np.pi * 440.0 * t) * 0.22
        + np.sin(2.0 * np.pi * 659.25 * t) * 0.14
        + np.sin(2.0 * np.pi * 1108.73 * t) * 0.08
    ) * np.exp(-t * 4.2)
    whoosh = bandpass(RNG.normal(0.0, 1.0, len(t)), 500.0, 4200.0) * np.exp(-t * 9.0) * 0.30
    save_wav("ultimate_trigger.wav", drop + bell + whoosh, peak=0.85)

    # 10. ui_click.wav (0.07s): crisp crystalline menu tick.
    dur = 0.07
    t = np.linspace(0.0, dur, int(SR * dur), endpoint=False)
    tick = (np.sin(2.0 * np.pi * 1320.0 * t) * 0.6 + np.sin(2.0 * np.pi * 2640.0 * t) * 0.35) * np.exp(-t * 65.0)
    save_wav("ui_click.wav", tick, peak=0.58)


if __name__ == "__main__":
    main()
