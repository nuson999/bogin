# Lessons

What went wrong or cost a retry, so the next agent does not repeat it. Newest first. This repo is
public: keep entries impersonal. When a lesson stops being true, delete it and its rule.

```
### YYYY-MM-DD: short title
- **Trigger:** what happened
- **Lesson:** what to do differently, as an instruction
- **Encoded in:** `path` (one or more, comma-separated) or `not yet`
```

## Entries

### 2026-12-26: A device test can fail because of the device
- **Trigger:** the reminder test failed twice on Android 14 for reasons outside the app: the alarm dump also lists cancelled alarms, and the emulator's launcher froze and covered the app.
- **Lesson:** take a picture and print the matched lines at each step, and look at them before changing the app or the check.
- **Encoded in:** `tool/test_reminder.sh`

### 2026-12-26: A check can fail good recordings because of how it is set up
- **Trigger:** 앞 failed for being heard as [압], which is right; 싸 and 모 lost to the rare spellings 쒀 and 몌 with every voice.
- **Lesson:** when all voices fail the same text, suspect the check: compare how a word sounds, not how it is spelled, and prove a changed check on recordings that are wrong on purpose.
- **Encoded in:** `tool/judge.py`, `tool/make_audio.py`

### 2026-12-25: An ad-hoc cleanup deleted every recording and was pushed
- **Trigger:** a one-off script misread the manifest, removed all clips, and the push ran although the tests had failed.
- **Lesson:** prune recordings only with `make_audio.py --manifest`, and let a push depend on the exit code of the tests, not on their printed output.
- **Encoded in:** `AGENTS.md`

### 2026-12-25: The dictionary's first entry is often the wrong homograph
- **Trigger:** 공원 came back as “factory worker”, 원 as “circle”, 서울 as “capital”.
- **Lesson:** read every fetched gloss; choose the entry number from the printed list, never guess it.
- **Encoded in:** `tool/fetch_ru.py`, `AGENTS.md`

### 2026-12-25: krdict stops answering after quick or parallel requests
- **Trigger:** the site went silent for hours, twice.
- **Lesson:** one request at a time with a pause, cache the answers, stop after three failures.
- **Encoded in:** `tool/fetch_ru.py`

### 2026-12-25: A voice that reads sentences well can still say the wrong syllable
- **Trigger:** MeloTTS said 바 as “da”; it was noticed only after a preview had shipped.
- **Lesson:** test a voice on lone syllables and rank each take against look-alike sounds before choosing it.
- **Encoded in:** `tool/judge.py`, `tool/make_audio.py`

### 2026-12-25: Lesson numbers from 10 up broke onto two lines
- **Trigger:** seen only when the finished list was opened on a phone-sized screen.
- **Lesson:** look at the last lesson of a level on a phone-sized screen, not only the first.
- **Encoded in:** `lib/src/home_page.dart`

### 2026-12-25: A colon in a workflow `run:` line broke the first push
- **Trigger:** GitHub rejected the YAML and sent a failure e-mail.
- **Lesson:** parse workflow files locally before pushing them.
- **Encoded in:** `AGENTS.md`
