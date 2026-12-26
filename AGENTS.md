# Boʻgʻin: rules for agents

Korean course for Uzbek speakers (Flutter, Android, offline). Decisions the owner approved are in
[docs/DESIGN.md](docs/DESIGN.md); do not reopen them without asking.

## Copyright: the hard rule
- Never open, quote, paraphrase or imitate 세종한국어 or any other textbook while writing content: no
  text, dialogue, exercise, picture, unit title or table of contents. Only the general level (1A to
  4B) is a reference.
- Do not use "Sejong/세종" in the app name or marketing, and keep the independence notice.
- Dictionary data: krdict text only, kept in `glosses_ru.json` under CC BY-SA. Never its audio or images.
- Add every new source to `NOTICE.md`, which the app also shows.

## Content
- Lessons are JSON in `assets/content/<level>/`. Mark endings `{이에요|copula}`; the Uzbek partner
  gets the same role. A new role needs a colour in `theme.dart`.
- New or changed Uzbek goes through the blind review in [docs/REVIEW.md](docs/REVIEW.md) before release.
- Every lesson stands alone for learners who skip Hangul: a 1A lesson uses only words from 1A lessons up
  to it, or explains them in its notes.
- Never change or remove a card id listed in `test/released_card_ids.txt`: learners' memory hangs on it.
- After changing Korean text: run the `audio` workflow, collect it with
  `sh tool/get_audio.sh <run id>` and read the list it prints. Remove clips only with
  `python tool/make_audio.py --manifest`.
- After adding words: `python tool/fetch_ru.py`, and read what it prints (homographs).
- Uzbek letters are oʻ gʻ (U+02BB) and ʼ (U+02BC). A test enforces it.

## Code
- Before a push: `dart format lib test`, `flutter analyze`, `flutter test`. Chain the push with `&&` so
  a failure stops it. Parse a changed workflow file as YAML first.
- No network calls, accounts, tracking or ads. The app has no INTERNET permission.
- After touching the reminder (`Reminder.kt`, `reminder.dart`), run the `reminder` workflow and look at
  its pictures: `flutter test` cannot see the Android side.
- Never commit keys. Signing lives in GitHub secrets, made by the owner with `tool/make_key.ps1`.

## Self-improvement loop
- **Start:** read [docs/LESSONS.md](docs/LESSONS.md).
- **Before the final reply:** for whatever went wrong or cost a retry, add a lesson and encode it as
  low as it fits: code, then a test, then a line here. Prune stale rules.
- Log each improvement in [docs/RSI_LOG.md](docs/RSI_LOG.md) and name the changes in the final reply, so
  the owner can veto them. Both files are public: keep them impersonal.
- **Fitness:** recordings that pass the check in `tool/judge.py`, and real errors found per blind review.
  Never loosen a check to raise either.
- The loop never weakens the copyright, privacy, signing or approval rules above.
