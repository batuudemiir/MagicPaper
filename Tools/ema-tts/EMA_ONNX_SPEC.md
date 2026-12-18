# EMA Lightning ONNX: spec for the iOS port

Source: [ozcancelik/ema-lightning-onnx](https://huggingface.co/ozcancelik/ema-lightning-onnx), an ONNX export of
[canberkkkkkk/ema-lightning](https://huggingface.co/canberkkkkkk/ema-lightning) (8.6M-parameter Turkish TTS,
Apache-2.0). The graphs contain only the network. Text handling, the frame plan, noise and decoder windowing are
done by the caller, as in the upstream `web/tts.js`. `reference_infer.py` next to this file ports it line by line
to Python and is the reference for the Swift port.

## Files (`MagicPaper/Screens/Narrator/EMA/`, in the app as `ema-text.onnx`, `ema-sound.onnx`, `ema-decoder.onnx`, `ema-meta.json`; `normalizer.wasm` stays in `Tools/ema-tts/`, not in the app)

| File | Bytes | Role |
|---|---|---|
| `text.onnx` | 4,806,400 | letters → hidden states + per-letter durations |
| `sound.onnx` | 18,120,655 | aligner + 4 distilled flow steps → latent frames (fp32) |
| `decoder.onnx` | 12,031,945 | latent frames → 48 kHz waveform |
| `meta.json` | 357 | vocab, flow times, latent dim, hop, sample rate |
| `normalizer.wasm` | 1,211,738 | normalizer-tr (Rust) as WebAssembly: numbers, dates, times, money, units → words |

Not copied: `fp16/sound.onnx` (9,635,325 bytes). It is the same graph in fp16 with fp32 inputs and outputs, and
would halve the sound graph if we need a smaller app. Upstream measured it at log-spectral distance 0.12 from fp32
(a different seed scores 0.77). Its file name would clash with `sound.onnx` in a flat bundle.

Total in the app: about 36.2 MB (35.0 MB fp32 ONNX).

Graphs: opset 17, TorchScript exporter, batch size 1. They run on ONNX Runtime 1.23 CPU on this Mac. The only load
warnings are constant-folding notices about `Exp` and `Gemm` nodes, which are harmless.

## Inputs and outputs (from `InferenceSession.get_inputs/get_outputs`)

`L` = letters in a piece of text, `T` = 25 Hz frames, `S` = samples.

| Graph | Name | Dir | dtype | Shape |
|---|---|---|---|---|
| text | `ids` | in | int64 | `[1, L]` |
| text | `h` | out | float32 | `[1, L, 224]` |
| text | `dur` | out | float32 | `[1, L]` (frames per letter at speed 1) |
| sound | `h` | in | float32 | `[1, L, 224]` |
| sound | `cg` | in | float32 | `[1, L]` |
| sound | `fg` | in | float32 | `[1, T]` |
| sound | `cw` | in | int64 | `[1, L]` |
| sound | `fw` | in | int64 | `[1, T]` |
| sound | `noise` | in | float32 | `[1, 4, T, 64]` |
| sound | `latents` | out | float32 | `[1, T, 64]` |
| decoder | `z` | in | float32 | `[1, 64, T]` (note: channels first, so transpose `latents`) |
| decoder | `audio` | out | float32 | `[1, S]`, `S = T × 1920` |

## meta.json

```json
{"times": [0.0, 0.25, 0.5, 0.75], "latent_dim": 64, "hop": 1920, "sample_rate": 48000}
```

- Sample rate **48,000 Hz**, mono, float32 in [-1, 1].
- One frame = `hop / sample_rate` = 1920 / 48000 = **40 ms** (25 Hz).
- `times` has 4 entries, so the flow uses 4 steps (the noise's second dimension).

### Vocabulary (id: character)

```
0 <pad>   1 <unk>   2 ' '   3 !   4 "   5 %   6 &   7 '   8 (   9 )
10 ,  11 -  12 .  13 /  14 :  15 ;  16 ?
17 a  18 b  19 c  20 d  21 e  22 f  23 g  24 h  25 i  26 j  27 k  28 l  29 m
30 n  31 o  32 p  33 q  34 r  35 s  36 t  37 u  38 v  39 w  40 x  41 y  42 z
43 ç  44 ö  45 ü  46 ğ  47 ı  48 ş
```

Lowercase only, letter-based (no G2P/espeak). An unknown character maps to id 1 (`<unk>`), but the frontend
already turns anything outside the vocab into a space.

## Pipeline order

1. **Frontend** (text → letter string)
   1. Replace control and bidi characters (`U+0000–0008, 000B–001F, 007F–009F, 061C, 200E, 200F, 202A–202E,
      2066–2069`) with a space. If nothing is left, stop.
   2. Split at whitespace into blocks of at most 8 KiB UTF-8, run **normalizer-tr** on each block, and join them
      with a space. The normalizer uses the `Fallback` ambiguity policy. Example: `Saat 14:30'da 3 kitap, %50 indirim.`
      → `Saat on dört otuzda üç kitap, yüzde elli indirim.`
   3. Typography: `’ ‘ ʼ ´ \`` → `'`, `“ ” „ « »` → `"`, `– — −` → `-`, `…` → `...`.
   4. Turkish lowercasing: first `İ` → `i` and `I` → `ı`, then lowercase with the Turkish locale.
   5. For each character not in `çğıöşüÇĞİÖŞÜ`: apply NFKD and drop combining marks (`é` → `e`, `â` → `a`).
   6. Keep a character only if it is in the vocab, otherwise use a space. Collapse runs of whitespace into one space
      and trim.
2. **Chunker**: pieces of at most `floor(min(250, 18 × 10 × speed))` letters. Over the limit, cut at the last
   sentence end `[.!?]+["')]*` (then pause 0.25 s), else the last `[,;:]` (pause 0.12 s), else the last word end
   (pause 0.12 s). Each piece must contain a letter. If it doesn't end in `.!?` (after closing quotes), strip
   trailing `,;:- ` and append `.`. The last piece has no pause.
3. **Words**: per letter, `cw` = word index and `wstart` = index of that word's first letter. A space belongs to
   the **next** word.
4. **text graph**: `ids` = vocab index of each letter → `h`, `dur`.
5. **Frame plan** (`plan()` in the script):
   - `d = dur / speed`.
   - Per word, `count = clamp(round_half_up(sum d), 1, 250)` frames, `T = min(sum counts, 3000)`.
   - `fw[f]` = word of frame f, `fp[f] = j / count` (position inside the word).
   - `c = max(d, 1e-4)`, `done = cumsum(c)`, `total[w]` = sum of c per word.
   - `wlen[w]` = letters in word (incl. its leading space), `woff[w] = woff[w-1] + max(wlen[w-1], 1)`.
   - `cg[i] = woff[cw[i]] + clamp((done[i] − (done[wstart[i]] − c[wstart[i]]) − 0.5·c[i]) / max(total[cw[i]], 1e-8), 0, 1) · max(wlen[cw[i]], 1)`.
   - `fg[f] = woff[fw[f]] + fp[f] · max(wlen[fw[f]], 1)`.
6. **Noise**: `[1, 4, T, 64]` standard normal from a seeded PRNG. Upstream JS (and our script) uses mulberry32
   seeded with `seed × 1000003 + pieceIndex`, then Box-Muller (cos, then sin) in row-major order. The same seed
   gives the same voice variation. This does not match `torch.randn`, so Python-package audio differs, which is
   expected.
7. **sound graph** → `latents [1, T, 64]`.
8. **decoder** in windows: first window 25 frames (1 s, only for the first piece of a call, for a fast start), then
   100 frames (4 s). For window `[s, e)` feed frames `[max(0, s−8), min(T, e+8))` transposed to `[1, 64, n]`, and
   keep samples `(s−a)·1920 ..< (e−a)·1920` of the output. Concatenate the windows, then add the chunker's pause as
   silence.

## Speed

`speed` (0.25 to 4 in the Python package, default 1) **only divides the predicted letter durations** before the
frame plan (`d = dur / speed`). It is a plain float set per call at runtime, with no re-export needed. It also
scales the chunk letter limit. Because the network generates the frames itself, slower speech keeps its natural
pitch and timbre (no time-stretching). Speed 0.8 makes about 25% more frames.

## Durations

`dur` from the text graph is frames per letter at speed 1. Seconds per letter at a given speed =
`dur / speed × 1920 / 48000` = `dur / speed × 0.04`. Word start times can be read exactly from the plan:
word `w` starts at `(first f with fw[f] == w) × 0.04 s` within its piece. This is what upstream uses for
word highlighting (`onPiece({ words, starts })`), so we can do karaoke-style highlighting for free.
`reference_infer.py --print-durations` prints them per letter.

## Normalizer on iOS

`normalizer.wasm` is normalizer-tr (Rust, Apache-2.0, commit `d0bc1bc6`) behind a tiny C ABI: `alloc(n)`,
`normalize(ptr, n) → 1|0`, `result_ptr()`, `result_len()`, `dealloc(ptr, n)`, plus `memory`, with no imports.
There are two options on iOS:
- compile the same crate for `aarch64-apple-ios` as a static library with the same C ABI (cleanest), or
- run the `.wasm` with a small interpreter (e.g. WasmKit).

Our story text is ours, so if the generated stories contain no digits, dates or abbreviations, steps 1.2 can be
skipped at first and the rest is pure Swift string work.

## Speed on this Mac (Apple Silicon, ONNX Runtime 1.23 CPU, fp32, speed 0.8)

Model load: 0.93 s (all three graphs + normalizer).

| Sentence | Audio | Compute (text / sound / decoder) |
|---|---|---|
| yeliz o akşam pencereden dışarı baktı. | 2.76 s | 119 ms (3 / 25 / 91) |
| gökyüzünde kocaman, yuvarlak bir ay vardı. | 3.08 s | 120 ms (1 / 30 / 88) |
| "ay dede, sen de uyuyor musun?" diye fısıldadı. | 3.56 s | 130 ms (1 / 31 / 98) |
| zıpzıp kulaklarını oynattı. | 1.92 s | 94 ms (1 / 18 / 75) |
| çok hafifçe, usul usul gülümsedi. | 2.60 s | 123 ms (1 / 30 / 91) |
| ikisi birlikte üç yıldız saydılar: bir, iki, üç. | 3.84 s | 196 ms (1 / 34 / 161) |
| sonra yeliz yorganına sarıldı ve gözlerini yavaşça kapattı. | 4.04 s | 164 ms (2 / 37 / 125) |
| iyi geceler, yeliz. | 1.56 s | 72 ms (1 / 15 / 56) |

That's about 20–30× faster than real time. Most of the time goes to the decoder, so on iPhone, sentence-by-sentence
synthesis while the previous sentence plays should never stall.

## Bedtime reading (sample `ema-080-model.m4a`)

Speed 0.8, one sentence per `synthesize` call (seed incremented per sentence), 0.5 s of silence between sentences
and 0.8 s between lines of the source text. Result: 28.06 s for the 5-line sample (the speed 1 original was
18.7 s). Sentence split: after `.!?` plus closing quotes when the next word starts with a capital letter or an
opening quote, so `"…musun?" diye fısıldadı.` stays one sentence.

## Reproduce

```sh
python3 -m venv /tmp/ema-venv && /tmp/ema-venv/bin/pip install onnxruntime numpy soundfile wasmtime
/tmp/ema-venv/bin/python Tools/ema-tts/reference_infer.py --models MagicPaper/Screens/Narrator/EMA \
  --speed 0.8 --text-file metin.txt --out out.wav --sentence-pause 0.5 --line-pause 0.8 --print-durations
```
