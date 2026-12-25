"""Make the Korean recordings for every lesson with MeloTTS (MIT licence).

Runs in GitHub Actions (.github/workflows/audio.yml), which also has the models.
Existing files are kept, so only new text costs time.

    python tool/make_audio.py            # create missing audio, update manifest
    python tool/make_audio.py --check    # also transcribe it and write a report
"""
import argparse
import hashlib
import json
import re
import subprocess
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets/audio"


def plain(text: str) -> str:
    return re.sub(r"\{([^|}]*)\|[^}]*\}", r"\1", text)


def spoken(lesson: dict) -> list[str]:
    """Same set as Lesson.spoken in lib/src/content.dart; a test compares them."""
    texts = [w["ko"] for w in lesson["words"]]
    texts += [e["ko"] for g in lesson["grammar"] for e in g["examples"]]
    texts += [x["ko"] for x in lesson["dialogue"]["lines"]]
    texts += [c["ko"] for kind in lesson["cards"].values() for c in kind]
    return [plain(t) for t in texts]


def all_texts() -> list[str]:
    index = json.loads((ROOT / "assets/content/index.json").read_text("utf-8"))
    out: list[str] = []
    for path in index["lessons"]:
        out += spoken(json.loads((ROOT / "assets/content" / path).read_text("utf-8")))
    return list(dict.fromkeys(out))


def name(text: str) -> str:
    return hashlib.sha1(text.encode("utf-8")).hexdigest()[:12] + ".ogg"


def synthesize(texts: list[str]) -> None:
    from melo.api import TTS

    model = TTS(language="KR", device="cpu")
    voice = model.hps.data.spk2id["KR"]
    with tempfile.TemporaryDirectory() as tmp:
        wav = Path(tmp) / "a.wav"
        for text in texts:
            # A bare word needs a full stop to get a finished intonation.
            line = text if text[-1] in ".?!" else text + "."
            model.tts_to_file(line, voice, str(wav), speed=0.9, quiet=True)
            subprocess.run(
                ["ffmpeg", "-v", "error", "-y", "-i", str(wav), "-af",
                 "silenceremove=start_periods=1:start_threshold=-50dB,"
                 "areverse,silenceremove=start_periods=1:start_threshold=-50dB,"
                 "areverse,adelay=60:all=1,apad=pad_dur=0.15,loudnorm=I=-18:TP=-2",
                 "-ac", "1", "-ar", "48000", "-c:a", "libopus", "-b:a", "32k",
                 str(OUT / name(text))], check=True)


def check(texts: list[str]) -> None:
    """Transcribe each clip. A mismatch is a hint to listen, not a verdict."""
    from faster_whisper import WhisperModel

    def norm(s: str) -> str:
        return re.sub(r"[^가-힣0-9a-z]", "", s.lower())

    model = WhisperModel("small", device="cpu", compute_type="int8")
    rows = []
    for text in texts:
        parts, _ = model.transcribe(str(OUT / name(text)), language="ko", beam_size=5)
        heard = "".join(p.text for p in parts).strip()
        rows.append((norm(heard) == norm(text), text, heard, name(text)))
    rows.sort()
    bad = sum(not r[0] for r in rows)
    lines = [f"# Audio check: {len(rows) - bad} of {len(rows)} transcribed exactly", "",
             "| Match | Text | Heard | File |", "|---|---|---|---|"]
    lines += [f"| {'yes' if ok else '**no**'} | {t} | {h} | {f} |" for ok, t, h, f in rows]
    (ROOT / "audio_report.md").write_text("\n".join(lines) + "\n", "utf-8")
    print("\n".join(lines))


def main() -> None:
    args = argparse.ArgumentParser()
    args.add_argument("--check", action="store_true")
    opts = args.parse_args()
    OUT.mkdir(parents=True, exist_ok=True)
    texts = all_texts()
    missing = [t for t in texts if not (OUT / name(t)).exists()]
    print(f"{len(texts)} texts, {len(missing)} to record")
    if missing:
        synthesize(missing)
    wanted = {name(t) for t in texts}
    for f in OUT.glob("*.ogg"):
        if f.name not in wanted:
            f.unlink()
    (OUT / "manifest.json").write_text(
        json.dumps({"files": {t: name(t) for t in texts}}, ensure_ascii=False, indent=1)
        + "\n", "utf-8")
    if opts.check:
        check(texts)


if __name__ == "__main__":
    main()
