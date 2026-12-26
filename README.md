<img src="docs/icon.png" width="96" alt="">

# Boʻgʻin

Oʻzbek tilida soʻzlashuvchilar uchun koreys tili. An Android app that teaches Korean to Uzbek
speakers **through Uzbek grammar**, and keeps what they learn with spaced repetition.

Uzbek and Korean build sentences alike: the verb comes last and small endings do the work. So the
app shows each Korean ending next to the Uzbek one it matches, in the same colour, and points out
where the match breaks.

> 저는 학생**이에요**. ↔ Men talaba**man**.

- Original lessons, paced like the usual 1A to 4B levels. Hangul (8 lessons) and 1A (12 lessons) are in.
- Words, endings and whole sentences come back just before you would forget them (FSRS, 90% target).
- An optional reminder, at most once a day and only when cards are waiting.
- Works fully offline. No account, ads or tracking. Progress can be saved to a backup file.

## Get the app

Signed versions appear under [Releases](../../releases).

## Build

`flutter pub get`, `flutter test`, `flutter run`. APKs are built by GitHub Actions:

| Workflow | When | Result |
|---|---|---|
| `ci` | every push | format, analysis, tests |
| `apk` | by hand | preview APK that installs beside the real app |
| `apk` | tag `v*` | signed APK on the Releases page |
| `reminder` | by hand | rings the daily reminder on two emulated Android versions |
| `audio` | by hand | Korean recordings for new lesson text |

## Licences

Code is MIT. Lessons are CC BY-NC 4.0. Dictionary glosses are CC BY-SA 2.0 KR. Details are in
[NOTICE.md](NOTICE.md). Independent project, not affiliated with any institute or textbook.
