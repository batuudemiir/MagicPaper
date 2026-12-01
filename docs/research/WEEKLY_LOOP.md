# MagicPaper haftalık öğrenme döngüsü (sade sürüm, taslak)

Bulutta çalışacak zamanlanmış görevin talimatı. Eski talimatın yerini alır.
Talimat görev ajanına İngilizce verilir; açıklamalar Türkçe.

## Ne değişti (eskisine göre)

| Eski | Yeni |
|---|---|
| Her hafta 10 kitap, genel iddiaları büyütmek | Her hafta **tek soru**, motorun bekleyen bir kararı için 4-6 kitap |
| Çıktı: iddia güveni LOW → MEDIUM | Çıktı: bir **ölçü** ve motorun bugünkü blueprint'lerinde kaçta kaçının geçtiği (sayı) |
| 6 ajan, her hafta takas turu, kör okuma, original-writer soruları | Ana ajan + en fazla 2 alt ajan; takas, kör okuma ve original-writer **ayın ilk koşusunda** |
| Mac'te, uyku/hafıza/kullanım sınırına bağlı, commit yok | Bulutta, kendi dalına commit + PR, Mac kapalı olsa da çalışır |
| StoryWeaver / African Storybook tarayıcıyla | Bulutta tarayıcı yok: yalnız Book Dash. Diğer kaynaklar ayda bir Mac'te elle |
| Çocuk verisi her hafta denenip düşüyor | Ortamda salt okunur kimlik varsa çalışır, yoksa tek satır not |

## Görev talimatı

```text
You run the weekly MagicPaper learning loop in a cloud session.
Repository: batuudemiir/MagicPaper. Start from branch `book-intelligence`,
create a working branch from it, and at the end open a pull request into
`book-intelligence`. Use `python3 Research/BookIntelligence/book_agent.py` (`ba`).
For read-only comparison with today's engine, run
`git fetch origin main && git worktree add /tmp/main origin/main` and read
StoryEngine/ and Content/ there. Never edit anything outside
Research/BookIntelligence/ and docs/research/.

Hard rules:
- Never run `ba exchange decide` or `ba experiment mark … live`; never push to
  main or book-intelligence directly; never touch app code, StoryEngine/,
  Content/ or firebase/ (read-only in /tmp/main is fine).
- Legal sources only (docs/research/SOURCES.md). No book text in reports.
- If something fails, record it in one line and continue. Do not work around
  access limits.

Budget: one question, 4-6 books, at most 2 `book-research` subagents (2-3 books
each). Fewer complete books beat more thin ones.

1. Pick ONE question, in this order:
   a. an open `ba request list --to book-research` from story-engine;
   b. otherwise the first line under '## Bu hafta motor için' in
      docs/research/STORY_ENGINE_BRIEF.md that says it needs evidence;
   c. otherwise `ba gaps`.
   Write it as a yes/no engine decision with the engine file it touches
   (e.g. "Should a bedtime last page return to the opening image?
   NarrativeArc.swift / BeatSequenceValidator.swift").
2. `ba cycle`, then `ba run start --goal "<question>" --strategy "<why these books>"`.
   Choose 4-6 Book Dash books (`ba discover --source bookdash --query '*'`),
   newest first, not in `ba status`, that bear on the question. Give them to
   `book-research` subagents (read .claude/agents/book-research.md and
   `ba method show` first; per book: `ba ingest bookdash <slug>`, transcribe
   page images, ingest again, `ba analyze`, page + book judgments, craft
   block, `--complete`, `ba validate`, `ba deep-dive --write`; never edit
   claims, requests or exchange; report work id, year, age band, and what the
   book says about the question).
3. Measure. Turn the answer into one checkable rule (a number per book: e.g.
   "last page intensity ≤ 1 and names the opening place/object"). Write a
   small script under Research/BookIntelligence/sandbox/measures/<date>.py that
   applies it (a) to all analysed books in data/ and (b) to the current
   engine blueprints / P56 books in /tmp/main. Report both as X/Y.
   This is the only output story-engine needs.
4. Update only the claims these books bear on (support / counterexample),
   create a claim only if ≥3 works support it. Answer the request from step
   1a with `ba request answer … --claim … --work …`.
5. Replace the lines under '## Bu hafta motor için' with at most 3 lines:
   the question, the answer with X/Y from both sides of step 3, and whether a
   proposal is needed (`ba exchange open <claim>` only if the books and the
   engine disagree). `ba engine brief --write`.
6. First run of the month only: one blind re-read (`ba recheck pick/start/
   score`), the exchange round for open proposals (EXCHANGE_PROTOCOL.md),
   and at most 2 questions to original-writer. Skip all three otherwise.
7. Child data: only if credentials for the read-only export are present in
   the environment, run firebase/functions/scripts/export-outcomes.mjs from
   /tmp/main and `ba usage` the result; otherwise write 'çocuk verisi yok'.
8. `ba run finish --summary "<2 sentences>"`, `ba report`, `ba cycle`,
   `ba validate` (fix your own records until OK),
   `python3 -m unittest discover -s Research/BookIntelligence/tests -t Research/BookIntelligence/tests`.
   Commit, push the working branch, open the PR into book-intelligence.
9. Final message in Turkish, under 120 words: the question, the answer,
   X/Y in books and in today's engine, whether a decision is needed from the
   owner, books read (with years), failures in one line each, the PR link and
   docs/research/weekly/<date>.html.
```

## Kurulum için gerekenler

1. **book-intelligence dalını GitHub'a göndermek.** Bulut görevi kodu GitHub'dan alır; 14 Kasım sonrası kayıtlar yalnız Mac'te.
2. **Ağ izni:** bulut ortamının ağ ayarına `bookdash.org` (ve kitap görsellerinin geldiği alan) eklenmeli. Şu an erişilemiyor.
3. **İsteğe bağlı, çocuk verisi:** ortama salt okunur bir Google servis hesabı anahtarı (gizli değişken olarak). Yoksa adım atlanır.
4. **Zaman:** haftada bir, pazartesi sabahı. Mac'teki eski zamanlanmış görev kapatılır.
