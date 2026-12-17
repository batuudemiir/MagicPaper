#!/usr/bin/env python3
"""EMA Lightning (ONNX) reference inference: text -> 48 kHz WAV.

A line-by-line port of web/tts.js from ozcancelik/ema-lightning-onnx (which mirrors
ema_lightning's frontend.py, chunker.py and engine.py). It is the reference for the
Swift port: same normalization, same frame plan, same seeded noise PRNG.

Needs: onnxruntime, numpy, soundfile, wasmtime (only to run normalizer.wasm, the
Turkish number/date/time normalizer; pass --no-normalizer to skip it).

  python reference_infer.py --models DIR --speed 0.8 --text-file metin.txt --out out.wav \
      --sentence-pause 0.5 --line-pause 0.8 --print-durations

DIR holds text.onnx, sound.onnx (or fp16/sound.onnx with --fp16), decoder.onnx,
meta.json and normalizer.wasm.
"""
import argparse
import json
import math
import re
import sys
import time
import unicodedata
from pathlib import Path

import numpy as np
import onnxruntime as ort
import soundfile as sf

FIRST_WINDOW = 25   # first decoded window: one second
WINDOW = 100        # then four seconds at a time
CONTEXT = 8         # frames of decoder context on each side of a window
MAX_WORD_FRAMES = 250
MAX_FRAMES = 3000

# ---------------- text frontend ----------------

TURKISH = set("çğıöşüÇĞİÖŞÜ")
TYPOGRAPHY = {"’": "'", "‘": "'", "ʼ": "'", "´": "'", "`": "'", "“": '"', "”": '"', "„": '"',
              "«": '"', "»": '"', "–": "-", "—": "-", "−": "-", "…": "..."}
UNSAFE = re.compile("[\x00-\x08\x0b-\x1f\x7f-\x9f\u061c\u200e\u200f\u202a-\u202e\u2066-\u2069]")
BLOCK_BYTES = 8 * 1024


class Normalizer:
    """normalizer-tr compiled to wasm (C ABI: alloc, dealloc, normalize, result_ptr, result_len)."""

    def __init__(self, wasm_path):
        import wasmtime
        self.store = wasmtime.Store()
        module = wasmtime.Module.from_file(self.store.engine, str(wasm_path))
        inst = wasmtime.Instance(self.store, module, [])
        ex = inst.exports(self.store)
        self.mem, self.alloc, self.dealloc = ex["memory"], ex["alloc"], ex["dealloc"]
        self.norm, self.rptr, self.rlen = ex["normalize"], ex["result_ptr"], ex["result_len"]

    def __call__(self, text):
        data = text.encode("utf-8")
        ptr = self.alloc(self.store, len(data))
        self.mem.write(self.store, data, ptr)
        self.norm(self.store, ptr, len(data))
        self.dealloc(self.store, ptr, len(data))
        p, n = self.rptr(self.store), self.rlen(self.store)
        return bytes(self.mem.read(self.store, p, p + n)).decode("utf-8")


def blocks(text):
    out, block, size = [], [], 0
    for word in text.split():
        n = len(word.encode("utf-8")) + 1
        if block and size + n > BLOCK_BYTES:
            out.append(" ".join(block)); block, size = [], 0
        block.append(word); size += n
    if block:
        out.append(" ".join(block))
    return out


def tr_lower(text):
    return text.replace("İ", "i").replace("I", "ı").lower()


def alphabet(text, vocab):
    text = UNSAFE.sub(" ", text)
    text = "".join(TYPOGRAPHY.get(ch, ch) for ch in text)
    text = tr_lower(text)
    out = []
    for ch in text:
        if ch not in TURKISH:
            ch = "".join(c for c in unicodedata.normalize("NFKD", ch) if not unicodedata.category(c).startswith("M"))
        out.append(ch if ch and all(c in vocab for c in ch) else " ")
    return re.sub(r"\s+", " ", "".join(out)).strip()


def frontend(text, vocab, normalize):
    text = UNSAFE.sub(" ", text)
    if not text.strip():
        return ""
    return alphabet(" ".join(normalize(b) for b in blocks(text)), vocab)


# ---------------- chunker ----------------

LETTERS_PER_SECOND, MAX_SECONDS, MAX_LETTERS = 18, 10, 250
SENTENCE_PAUSE, CLAUSE_PAUSE = 0.25, 0.12
CUTS = [(re.compile(r"[.!?]+[\"')]*(?= )"), SENTENCE_PAUSE),
        (re.compile(r"[,;:](?= )"), CLAUSE_PAUSE),
        (re.compile(r"\S(?= )"), CLAUSE_PAUSE)]


def finish(piece):
    if re.search(r"[.!?]$", re.sub(r"[\"')]+$", "", piece)):
        return piece
    return re.sub(r"[,;:\- ]+$", "", piece) + "."


def chunk(text, speed):
    limit = math.floor(min(MAX_LETTERS, LETTERS_PER_SECOND * MAX_SECONDS * speed))
    pieces, rest = [], text.strip()
    while rest:
        cut, pause = len(rest), 0.0
        if len(rest) > limit:
            cut = limit
            head = rest[:limit + 1]
            for pattern, gap in CUTS:
                ends = [m.end() for m in pattern.finditer(head)]
                if ends:
                    cut, pause = ends[-1], gap
                    break
        piece, rest = rest[:cut].strip(), rest[cut:].strip()
        if re.search(r"[^\W\d_]", piece):
            pieces.append([finish(piece), pause])
    if pieces:
        pieces[-1][1] = 0.0
    return pieces


# ---------------- seeded Gaussian noise (mulberry32 + Box-Muller, same as tts.js) ----------------

def gaussian(seed, n):
    a = seed & 0xFFFFFFFF
    M = 0xFFFFFFFF

    def imul(x, y):
        return (x * y) & M

    def uniform():
        nonlocal a
        a = (a + 0x6D2B79F5) & M
        t = a
        t = imul(t ^ (t >> 15), t | 1)
        t ^= (t + imul(t ^ (t >> 7), t | 61)) & M
        return ((t ^ (t >> 14)) & M) / 4294967296.0

    out = np.empty(n, dtype=np.float32)
    for i in range(0, n, 2):
        r = math.sqrt(-2.0 * math.log(1.0 - uniform()))
        th = 2.0 * math.pi * uniform()
        out[i] = r * math.cos(th)
        if i + 1 < n:
            out[i + 1] = r * math.sin(th)
    return out


# ---------------- engine ----------------

def words(text):
    """Word index of every letter, and the index of that word's first letter (a space belongs to the next word)."""
    starts = [i for i, ch in enumerate(text) if ch != " " and (i == 0 or text[i - 1] == " ")] or [0]
    bounds = [0] + starts[1:] + [len(text)]
    cw, wstart = [], []
    for w in range(len(bounds) - 1):
        for _ in range(bounds[w], bounds[w + 1]):
            cw.append(w); wstart.append(bounds[w])
    return cw, wstart


def plan(cw, wstart, dur, speed):
    L, n_words = len(cw), cw[-1] + 1
    d = (np.asarray(dur, dtype=np.float32) / np.float32(speed)).astype(np.float32)
    sums = np.zeros(n_words)
    for i in range(L):
        sums[cw[i]] += d[i]
    # JS Math.round: halves round up
    counts = [min(MAX_WORD_FRAMES, max(1, int(math.floor(s + 0.5)))) for s in sums]
    T = min(sum(counts), MAX_FRAMES)
    fw, fp = np.zeros(T, np.int64), np.zeros(T, np.float32)
    f = 0
    for w in range(n_words):
        for j in range(counts[w]):
            if f >= T:
                break
            fw[f], fp[f] = w, j / counts[w]
            f += 1
    c = np.maximum(d, np.float32(1e-4)).astype(np.float32)
    done = np.cumsum(c, dtype=np.float32)
    total = np.zeros(n_words, np.float32)
    for i in range(L):
        total[cw[i]] += c[i]
    wlen = np.zeros(n_words, np.float32)
    for w in cw:
        wlen[w] += 1
    woff = np.zeros(n_words, np.float32)
    for w in range(1, n_words):
        woff[w] = woff[w - 1] + max(wlen[w - 1], 1)
    cg = np.zeros(L, np.float32)
    for i in range(L):
        before = done[wstart[i]] - c[wstart[i]]
        cp = min(1.0, max(0.0, (done[i] - before - 0.5 * c[i]) / max(total[cw[i]], 1e-8)))
        cg[i] = woff[cw[i]] + cp * max(wlen[cw[i]], 1)
    fg = (woff[fw] + fp * np.maximum(wlen[fw], 1)).astype(np.float32)
    return T, fw, cg, fg


class EMA:
    def __init__(self, models, fp16=False):
        models = Path(models)

        def find(name):  # app bundle names carry an "ema-" prefix
            return models / name if (models / name).exists() else models / ("ema-" + name)

        self.meta = json.loads(find("meta.json").read_text())
        self.stoi = {ch: i for i, ch in enumerate(self.meta["vocab"])}
        self.alpha = {v for v in self.meta["vocab"] if len(v) == 1}
        opts = ort.SessionOptions()
        opts.graph_optimization_level = ort.GraphOptimizationLevel.ORT_ENABLE_ALL
        prov = ["CPUExecutionProvider"]
        self.text = ort.InferenceSession(str(find("text.onnx")), opts, providers=prov)
        self.sound = ort.InferenceSession(str(models / "fp16/sound.onnx" if fp16 else find("sound.onnx")), opts, providers=prov)
        self.decoder = ort.InferenceSession(str(find("decoder.onnx")), opts, providers=prov)
        wasm = models / "normalizer.wasm"
        if not wasm.exists():
            wasm = Path(__file__).with_name("normalizer.wasm")
        self.normalize = Normalizer(wasm) if wasm.exists() else (lambda t: t)

    def synthesize(self, text, speed=1.0, seed=0, on_piece=None):
        """Returns float32 mono audio at meta.sample_rate. on_piece(piece, ids, dur_seconds, stats) per chunk."""
        rate, hop = self.meta["sample_rate"], self.meta["hop"]
        n_steps, D = len(self.meta["times"]), self.meta["latent_dim"]
        out = []
        for k, (piece, pause) in enumerate(chunk(frontend(text, self.alpha, self.normalize), speed)):
            stats = {}
            t0 = time.perf_counter()
            ids = np.array([[self.stoi.get(ch, 1) for ch in piece]], np.int64)
            cw, wstart = words(piece)
            h, dur = self.text.run(None, {"ids": ids})
            T, fw, cg, fg = plan(cw, wstart, dur[0], speed)
            stats["text"] = time.perf_counter() - t0
            t0 = time.perf_counter()
            noise = gaussian(seed * 1000003 + k, n_steps * T * D).reshape(1, n_steps, T, D)
            (lat,) = self.sound.run(None, {"h": h, "cg": cg[None], "fg": fg[None], "cw": np.array([cw], np.int64),
                                          "fw": fw[None], "noise": noise})
            lat = lat[0]  # [T, D]
            stats["sound"] = time.perf_counter() - t0
            t0 = time.perf_counter()
            s = 0
            while s < T:
                e = min(T, s + (FIRST_WINDOW if s == 0 and k == 0 else WINDOW))
                a, b = max(0, s - CONTEXT), min(T, e + CONTEXT)
                z = np.ascontiguousarray(lat[a:b].T[None])  # [1, D, n]
                (audio,) = self.decoder.run(None, {"z": z})
                out.append(audio[0, (s - a) * hop:(e - a) * hop])
                s = e
            stats["decode"] = time.perf_counter() - t0
            stats["frames"], stats["seconds"] = T, T * hop / rate
            if on_piece:
                on_piece(piece, ids[0], dur[0] / speed * hop / rate, stats)
            if pause:
                out.append(np.zeros(round(pause * rate), np.float32))
        return np.concatenate(out) if out else np.zeros(0, np.float32)


# Sentence split for bedtime reading: after . ! ? (plus closing quotes) when the next word starts
# with a capital letter or an opening quote, so '"...musun?" diye fısıldadı.' stays one sentence.
SENTENCE_END = re.compile(r"(?<=[.!?])[\"')]*\s+(?=[\"'(]?[A-ZÇĞİÖŞÜ])")


def sentences(line):
    parts, last = [], 0
    for m in SENTENCE_END.finditer(line):
        parts.append(line[last:m.end()].strip()); last = m.end()
    parts.append(line[last:].strip())
    return [p for p in parts if p]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--models", required=True)
    ap.add_argument("--text"); ap.add_argument("--text-file")
    ap.add_argument("--out", required=True)
    ap.add_argument("--speed", type=float, default=1.0)
    ap.add_argument("--seed", type=int, default=0)
    ap.add_argument("--fp16", action="store_true")
    ap.add_argument("--sentence-pause", type=float, default=None,
                    help="synthesize sentence by sentence, joined with this much silence (s)")
    ap.add_argument("--line-pause", type=float, default=None, help="silence between input lines (s)")
    ap.add_argument("--print-durations", action="store_true")
    args = ap.parse_args()
    text = args.text if args.text is not None else Path(args.text_file).read_text(encoding="utf-8")

    t0 = time.perf_counter()
    ema = EMA(args.models, fp16=args.fp16)
    print(f"load: {time.perf_counter() - t0:.2f} s", file=sys.stderr)
    rate = ema.meta["sample_rate"]

    def report(piece, ids, secs, st):
        total = st["text"] + st["sound"] + st["decode"]
        print(f"\n[{piece}]  audio {st['seconds']:.2f} s, {st['frames']} frames, compute {total * 1000:.0f} ms "
              f"(text {st['text'] * 1000:.0f} / sound {st['sound'] * 1000:.0f} / decoder {st['decode'] * 1000:.0f})")
        if args.print_durations:
            print("  " + " ".join(f"{ch!r}:{s:.3f}" for ch, s in zip(piece, secs)))

    if args.sentence_pause is None:
        audio = ema.synthesize(text, args.speed, args.seed, report)
    else:
        line_pause = args.line_pause if args.line_pause is not None else args.sentence_pause
        out, seed = [], args.seed
        lines = [l.strip() for l in text.splitlines() if l.strip()]
        for li, line in enumerate(lines):
            sents = sentences(line)
            for si, sent in enumerate(sents):
                out.append(ema.synthesize(sent, args.speed, seed, report)); seed += 1
                last = si == len(sents) - 1
                if not (last and li == len(lines) - 1):
                    out.append(np.zeros(round((line_pause if last else args.sentence_pause) * rate), np.float32))
        audio = np.concatenate(out)
    sf.write(args.out, np.clip(audio, -1, 1), rate, subtype="PCM_16")
    print(f"\nwrote {args.out}: {len(audio) / rate:.2f} s at {rate} Hz", file=sys.stderr)


if __name__ == "__main__":
    main()
