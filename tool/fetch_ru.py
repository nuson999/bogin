"""Fetch Russian glosses for lesson words from the NIKL Basic Korean Dictionary.

Text there is CC BY-SA 2.0 KR, so the output stays in its own file
(assets/content/glosses_ru.json). Audio and images are never fetched.

    python tool/fetch_ru.py            # only words that are missing

Read the printed glosses: for a homograph the first entry can be the wrong word,
so all entries are printed. Then set "homograph": "3" (the dictionary's entry number) on that lesson word, and
"lemma": "있다" when the lesson shows another form than the dictionary.
"""
import html
import json
import re
import sys
import time
import urllib.parse
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets/content/glosses_ru.json"
# The dictionary's first gloss would mislead: “weekdays”, “several”, “I”, “capital”, “to imprint”, “to rain”.
SKIP = {"매일", "몇", "제", "서울", "찍다", "내리다"}
CACHE = ROOT / "build/krdict.json"
URL = ("https://krdict.korean.go.kr/rus/dicMarinerSearch/search"
       "?nation=rus&nationCode=10&mainSearchWord=")


def lines(page: str) -> list[str]:
    text = html.unescape(re.sub(r"<[^>]*>", "\n", page))
    return [" ".join(x.split()) for x in text.split("\n") if x.strip()]


def entries(word: str) -> list[list[str]]:
    """Every entry with exactly this headword: [number, Russian gloss]."""
    cache = json.loads(CACHE.read_text("utf-8")) if CACHE.exists() else {}
    if word in cache:
        return cache[word]
    req = urllib.request.Request(URL + urllib.parse.quote(word),
                                 headers={"User-Agent": "Mozilla/5.0"})
    with urllib.request.urlopen(req, timeout=25) as r:
        rows = lines(r.read().decode("utf-8"))
    out = []
    for i, row in enumerate(rows):
        # An entry is the exact headword, then its number and part of speech.
        head = rows[i + 1:i + 6]
        if row != word or not any(x.startswith("「") for x in head):
            continue
        # The first Cyrillic line after this label is the gloss.
        if "все условия поиска" not in rows[i:i + 20]:
            continue
        start = rows.index("все условия поиска", i) + 1
        gloss = next((x for x in rows[start:start + 6]
                      if re.search(r"[А-Яа-я]", x) and x != "(нет эквивалента)"), "")
        out.append([head[0] if head[0].isdigit() else "", gloss.rstrip(".")])
    cache[word] = out
    CACHE.parent.mkdir(exist_ok=True)
    CACHE.write_text(json.dumps(cache, ensure_ascii=False), "utf-8")
    time.sleep(3)
    return out


def lookup(word: str, homograph: str | None = None) -> str | None:
    found = entries(word)
    if homograph is None and len(found) > 1:
        print(f"  choose for {word}: " + " | ".join(f"{n} {g}" for n, g in found))
    return next((g for n, g in found if g and homograph in (None, n)), None)


def main() -> None:
    sys.stdout.reconfigure(encoding="utf-8")
    old = json.loads(OUT.read_text("utf-8")) if OUT.exists() else {"glosses": {}}
    words = []
    for f in sorted((ROOT / "assets/content").glob("*/lesson_*.json")):
        words += [(w["ko"], (w.get("lemma", w["ko"]), w.get("homograph")))
                  for w in json.loads(f.read_text("utf-8"))["words"]]
    todo = {w: q for w, q in words if w not in old["glosses"] and w not in SKIP}
    old["source"] = ("국립국어원 한국어-러시아어 학습사전 (한국어기초사전), "
                     "https://krdict.korean.go.kr")
    old["license"] = "CC BY-SA 2.0 KR"
    # One request at a time: the site stopped answering when asked faster.
    failed = 0
    for w, q in todo.items():
        try:
            gloss = lookup(*q)
        except OSError:
            failed += 1
            print(f"{w}: no answer", flush=True)
            if failed == 3:
                print("The dictionary is not answering. Run again later.")
                break
            continue
        failed = 0
        print(f"{w}: {gloss or 'NOT FOUND'}", flush=True)
        if gloss:
            # Saved as they come, so an interrupted run loses nothing.
            old["glosses"][w] = gloss
            OUT.write_text(json.dumps(old, ensure_ascii=False, indent=2) + "\n",
                           "utf-8", newline="\n")


if __name__ == "__main__":
    main()
