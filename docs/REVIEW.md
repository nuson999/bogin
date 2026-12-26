# Uzbek review

There is no native reviewer yet, so every Uzbek string gets a second, independent look.

1. The author writes the lesson.
2. `python tool/extract_uz.py <lesson.json>` (or `tool/extract_ui.py`) prints the Uzbek without the
   Korean source.
3. A reviewer that has not seen the Korean (a fresh agent) back-translates each string and lists
   errors, unnatural phrasing and false claims about either grammar. It must not open the lesson file.
4. The author compares the back-translation with the intended meaning, fixes errors, and rewrites a
   sentence in simpler words when either side is unsure.

This lowers the risk but does not replace a native speaker. Say so when asked about quality.

## Findings worth remembering
- Cards to review are *takrorlash uchun kartalar*; *takrorlanadigan kartalar* reads as “recurring cards”.
- Avoid *Boʻgʻinda* at the start of a sentence: it reads as “in the joint”. Say *Boʻgʻin ilovasida*.
- Verb rules need the ㄹ case: 놀 거예요, 놀러, 노세요, 놀까요. Reviewers found it missing four times.
- A teacher takes honorific verbs (오세요, 계세요). Until those are taught, use a friend as the subject.
- Order exercises: Korean allows 숙제를 어제 했어요 beside 어제 숙제를 했어요. List it in `also`.
- “Xuddi … kabi” (exactly like) is nearly always too strong. 개 is not -ta for people or animals.
- Romanised “o” is Uzbek “oʻ”, and ㅓ is close to Uzbek “o”. Say so wherever romanisation appears.
- 이에요/예요 is polite: pair it with *siz* and `-siz`, never `-san`.
- "Exactly like Uzbek" is usually too strong. Third person has no ending in Uzbek (Oʻqituvchi —
  koreyalik) but Korean still needs 이에요.
- State a rule only as widely as it holds: "with 이에요/예요 nothing is added", not "in Korean nothing
  is added".
- The reply to *Assalomu alaykum* is *Vaalaykum assalom*, though Korean repeats 안녕하세요.
