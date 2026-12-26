# RSI log

Append-only record of every improvement made by the loop in `AGENTS.md`. Newest first. Never edit old
entries; correct them with a new one. This repo is public: keep entries impersonal.

## Entries

### 2026-12-26 · L1 · The reminder is rung on emulated phones
- **Change:** New reminder workflow and tool/test_reminder.sh: switch, permission, ringing, silence, next day and restart on Android 10 and 14.
- **Why:** flutter test cannot see the Android side of the new daily reminder.
- **Evidence:** 9 of 9 checks pass on both versions; flutter test 27 passed
- **Files:** `.github/workflows/reminder.yml`, `tool/test_reminder.sh`, `AGENTS.md`, `docs/LESSONS.md`, `docs/REVIEW.md`

### 2026-12-26 · L1 · The sound check compares with real syllables
- **Change:** judge.py measures how much the recogniser favours each spelling on good recordings instead of silence; make_audio.py checks 앞 and 옷이 by sound. Eleven clips replaced.
- **Why:** The old check overrated rare spellings, so right recordings failed with every voice.
- **Evidence:** 203 deliberately wrong pairs: 0 accepted before and after; 58 right recordings: 43 to 54 accepted (half of the test shards timed out). All 11 new clips rank first.
- **Files:** `tool/judge.py`, `tool/make_audio.py`, `docs/LESSONS.md`

### 2026-12-25 · L3 · Bootstrap the loop with the lessons of the first build
- **Change:** Added the self-improvement section, `docs/LESSONS.md` with six lessons and this log.
- **Why:** The first full preview (Hangul 8, 1A 12) is built; the project joins the workspace loop.
- **Evidence:** flutter test 21 passed, flutter analyze clean
- **Files:** `AGENTS.md`, `docs/LESSONS.md`, `docs/RSI_LOG.md`
