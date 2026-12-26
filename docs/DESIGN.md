# Design decisions (approved by the owner, 2026-12-25)

| Topic | Decision |
|---|---|
| Learners | Uzbek speakers preparing for study in Korea or TOPIK, from zero |
| Difference | Korean explained through matching Uzbek grammar; matched endings share a colour |
| Levels | 1A to 4B as a pace reference only. First full APK: 8 Hangul lessons + 12 at 1A. Play release: through 1B |
| Lesson | About 10 minutes: words, grammar match, dialogue, exercises, review cards |
| Memory | FSRS at 90%, 10 new cards a day. Two buttons by default, four optional |
| Audio | Supertonic 3, made ahead and shipped. MeloTTS was dropped: it says 바 as “da” and blurs 까, 타. `tool/judge.py` checks every take |
| Reminder | Off by default. One a day at a chosen hour, only when cards are waiting; may come up to an hour late, which needs no exact-alarm permission. A backup does not carry it over |
| App | Offline; no account, server, ads, tracking or in-app AI; backup file |
| Text | Uzbek Latin; Russian glosses optional; romanisation only in the Hangul lessons |
| Look | Light theme |
| Errors | Google Form opened with the card id. The owner creates it; URL goes in the `REPORT_FORM_URL` repository variable |
| Build | Checks on every push; signed APK on a version tag |
| Distribution | Free limited-distribution account first, then Google Play |
| Licences | Code MIT, lessons CC BY-NC 4.0, dictionary data CC BY-SA |

Not built yet: levels after 1A.
