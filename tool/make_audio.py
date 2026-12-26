"""Make the Korean recordings for every lesson with Supertonic 3 (OpenRAIL-M).

Runs in GitHub Actions (.github/workflows/audio.yml), which also has the models.
Each text is recorded until a take passes the check in judge.py; if none does,
the best one is kept and reported. Existing files are kept: to redo one, delete it.
옷이, 세 and 비 were made by hand with Qwen3-TTS (Apache 2.0): Supertonic blurs them.

    python tool/make_audio.py --shard 0/18     # record this share of what is missing
    python tool/make_audio.py --manifest       # after collecting the files: list them
"""
import argparse
import hashlib
import json
import re
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets/audio"
REPORT = ROOT / "audio_report"
# Read differently from how they are spelled; the check needs the sound.
HEARD = {"앞": "압", "옷이": "오시"}


def plain(text: str) -> str:
    return re.sub(r"\{([^|}]*)\|[^}]*\}", r"\1", text)


def spoken(lesson: dict) -> list[str]:
    """Same set as Lesson.spoken in lib/src/content.dart; a test compares them."""
    texts = [x["say"] for g in lesson.get("letters", []) for x in g.get("letters", [])]
    texts += [k for g in lesson.get("letters", []) for k in g.get("practice", {})]
    texts += [e["ko"] for e in lesson["exercises"] if e["type"] == "listen"]
    texts += [w["ko"] for w in lesson["words"]]
    texts += [e["ko"] for g in lesson.get("grammar", []) for e in g["examples"]]
    texts += [x["ko"] for x in lesson.get("dialogue", {}).get("lines", [])]
    texts += [c["ko"] for kind in lesson.get("cards", {}).values() for c in kind]
    return [plain(t) for t in texts]


def all_texts() -> list[str]:
    index = json.loads((ROOT / "assets/content/index.json").read_text("utf-8"))
    out: list[str] = []
    for path in index["lessons"]:
        out += spoken(json.loads((ROOT / "assets/content" / path).read_text("utf-8")))
    return list(dict.fromkeys(out))


def name(text: str) -> str:
    return hashlib.sha1(text.encode("utf-8")).hexdigest()[:12] + ".ogg"


def male_lines() -> set[str]:
    """Lines of the men in the dialogues; everything else is said by a woman."""
    out = set()
    for f in (ROOT / "assets/content").glob("*/lesson_*.json"):
        for x in json.loads(f.read_text("utf-8")).get("dialogue", {}).get("lines", []):
            if x["who"] in ("민준", "상인"):
                out.add(plain(x["ko"]))
    return out


def hangul(text: str) -> str:
    return re.sub(r"[^가-힣]", "", text)


def record(texts: list[str], shard: int) -> None:
    import librosa
    import numpy as np
    import soundfile as sf
    from judge import Judge, key
    from supertonic import TTS

    np.random.seed(shard)
    tts = TTS(auto_download=True)
    voices = {v: tts.get_voice_style(voice_name=v) for v in ("F1", "F2", "F5", "M1", "M2")}
    rate = tts.sample_rate
    judge = Judge(neutral={t: np.pad(librosa.load(OUT / name(t), sr=16000)[0], 8000)
                           for t in all_texts() if len(t) == 1 and (OUT / name(t)).exists()})
    male = male_lines()

    def say(line: str, voice: str, speed: float) -> np.ndarray:
        wav, _ = tts.synthesize(line, voice_style=voices[voice], lang="ko",
                                total_steps=16, speed=speed)
        return np.asarray(wav, dtype="float32").reshape(-1)

    def takes(text: str):
        line = text if text[-1] in ".?!" else text + "."
        if " " in text:
            for speed in (0.9, 0.9, 0.85, 0.85, 0.8, 0.8, 0.95, 0.95):
                yield say(line, "M1" if text in male else "F1", speed)
            return
        for speed in (0.8, 0.9, 0.7):
            for voice in ("F1", "F1", "F2", "F5", "M1", "M2"):
                yield say(line, voice, speed)
        # Last resort: a word said in a list is sometimes clearer than alone.
        for voice in ("F1", "F2", "M1"):
            x = say(f"{line[:-1]}, {line[:-1]}, {line}", voice, 0.9)
            parts = librosa.effects.split(x, top_db=32, frame_length=1024, hop_length=256)
            if len(parts) == 3:
                yield x[max(0, parts[2][0] - 800):]

    def rise(x: np.ndarray) -> float:
        """Pitch at the very end against just before it; above 1 means rising."""
        f0, voiced, _ = librosa.pyin(x, fmin=70, fmax=450, sr=rate)
        f = f0[voiced][-30:]
        return float(np.median(f[-8:]) / np.median(f[:12])) if len(f) > 20 else 1.0

    rows = []
    for n, text in enumerate(texts):
        best, tried = None, 0
        # Yes/no questions differ from statements only by the rising end.
        yes_no = text[-1] == "?" and not re.search("뭐|누구|어디|몇|얼마|왜|어때", text)
        for x in takes(text):
            tried += 1
            x, _ = librosa.effects.trim(x, top_db=40)
            y = np.pad(librosa.resample(x, orig_sr=rate, target_sr=16000), 8000)
            if " " in text:
                heard = judge.hear(y)
                ok = key(hangul(heard)) == key(hangul(text))
                score = 1.0 if ok else -1.0
            else:
                # A whole word can simply be transcribed; the ranking undervalues
                # common words. A lone syllable needs the ranking.
                heard = judge.hear(y) if len(hangul(text)) > 1 else ""
                ok = bool(heard) and key(hangul(heard)) == key(hangul(text))
                score = 9.0
                if not ok:
                    place, score, best_match = judge.rank(y, HEARD.get(text, text))
                    ok = place == 1 and score >= 0.3
                    heard = f"{heard} / {best_match}"
            if len(x) / rate < 0.12 + 0.09 * len(hangul(text)):
                ok, score = False, score - 20  # cut short
            up = rise(x) if yes_no else 1.0
            if yes_no and up < 1.15:
                ok, score = False, score - 3
            if best is None or score > best[1]:
                best = (ok, score, heard, up, x)
            if ok:
                break
        ok, score, heard, up, x = best
        with tempfile.TemporaryDirectory() as tmp:
            wav = str(Path(tmp) / "a.wav")
            sf.write(wav, x, rate)
            subprocess.run(
                ["ffmpeg", "-v", "error", "-y", "-i", wav, "-af",
                 "adelay=60:all=1,apad=pad_dur=0.15,loudnorm=I=-18:TP=-2",
                 "-ac", "1", "-ar", "48000", "-c:a", "libopus", "-b:a", "32k",
                 str(OUT / name(text))], check=True)
        rows.append(dict(text=text, ok=ok, heard=heard, score=round(score, 2),
                         rise=round(up, 2), tries=tried,
                         seconds=round(len(x) / rate, 2), file=name(text)))
        print(n + 1, len(texts), json.dumps(rows[-1], ensure_ascii=False), flush=True)
    REPORT.mkdir(exist_ok=True)
    (REPORT / f"{shard}.json").write_text(json.dumps(rows, ensure_ascii=False), "utf-8")


def manifest(texts: list[str]) -> None:
    wanted = {name(t) for t in texts}
    for f in OUT.glob("*.ogg"):
        if f.name not in wanted:
            f.unlink()
    (OUT / "manifest.json").write_text(
        json.dumps({"files": {t: name(t) for t in texts}}, ensure_ascii=False, indent=1)
        + "\n", "utf-8", newline="\n")


def main() -> None:
    sys.stdout.reconfigure(encoding="utf-8")
    args = argparse.ArgumentParser()
    args.add_argument("--shard", default="0/1")
    args.add_argument("--manifest", action="store_true")
    opts = args.parse_args()
    texts = all_texts()
    missing = [t for t in texts if not (OUT / name(t)).exists()]
    print(f"{len(texts)} texts, {len(missing)} without a recording")
    if opts.manifest:
        manifest(texts)
        return
    shard, count = map(int, opts.shard.split("/"))
    OUT.mkdir(parents=True, exist_ok=True)
    if mine := missing[shard::count]:
        record(mine, shard)


if __name__ == "__main__":
    main()
