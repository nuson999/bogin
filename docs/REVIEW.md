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
- 이에요/예요 is polite: pair it with *siz* and `-siz`, never `-san`.
- "Exactly like Uzbek" is usually too strong. Third person has no ending in Uzbek (Oʻqituvchi —
  koreyalik) but Korean still needs 이에요.
- State a rule only as widely as it holds: "with 이에요/예요 nothing is added", not "in Korean nothing
  is added".
- The reply to *Assalomu alaykum* is *Vaalaykum assalom*, though Korean repeats 안녕하세요.
