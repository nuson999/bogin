"""Make the Korean recordings for every lesson with MeloTTS (MIT licence).

Runs in GitHub Actions (.github/workflows/audio.yml), which also has the models.
Each text is recorded several times and the take that a Korean speech recogniser
matches best is kept, because the voice often slurs isolated words. Existing
files are kept: to redo one, delete it.

    python tool/make_audio.py --shard 0/8      # record this share of what is missing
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


def record(texts: list[str], shard: int) -> None:
    import librosa
    import numpy as np
    import soundfile as sf
    import torch
    from melo.api import TTS
    from transformers import Wav2Vec2ForCTC, Wav2Vec2Processor

    torch.manual_seed(shard)
    voice = TTS(language="KR", device="cpu")
    speaker = voice.hps.data.spk2id["KR"]
    rate = voice.hps.data.sampling_rate
    judge = "kresnik/wav2vec2-large-xlsr-korean"
    processor = Wav2Vec2Processor.from_pretrained(judge)
    model = Wav2Vec2ForCTC.from_pretrained(judge).eval()

    def say(line: str, speed: float) -> np.ndarray:
        return voice.tts_to_file(line, speaker, None, speed=speed, quiet=True)

    def takes(text: str) -> list[np.ndarray]:
        line = text if text[-1] in ".?!" else text + "."
        if " " in text or len(text) > 6:
            return [say(line, 0.9) for _ in range(3)]
        out = [say(line, s) for s in (0.75, 0.85, 0.95) for _ in range(2)]
        # A word said in a list is often clearer than a word alone.
        bare = line[:-1]
        for speed in (0.8, 0.9):
            x = say(f"{bare}, {bare}, {bare}{line[-1]}", speed)
            parts = librosa.effects.split(x, top_db=35, frame_length=1024, hop_length=256)
            if len(parts) == 3:
                out += [x[a:b] for a, b in parts]
        return out

    def judge_take(x: np.ndarray, text: str) -> tuple[float, str]:
        """Loss per character of the wanted text, and what the model heard."""
        want = re.sub(r"[^가-힣 ]", "", text)
        y = librosa.resample(np.pad(x, rate // 4), orig_sr=rate, target_sr=16000)
        inputs = processor(y, sampling_rate=16000, return_tensors="pt")
        with torch.no_grad():
            logp = model(inputs.input_values).logits.log_softmax(-1)
        ids = torch.tensor([processor.tokenizer(want).input_ids])
        blank = processor.tokenizer.pad_token_id
        loss = torch.nn.functional.ctc_loss(
            logp.transpose(0, 1), ids, torch.tensor([logp.shape[1]]),
            torch.tensor([ids.shape[1]]), blank=blank, reduction="sum")
        return loss.item() / len(want), processor.batch_decode(logp.argmax(-1))[0]

    def rise(x: np.ndarray) -> float:
        """Pitch at the very end against just before it; above 1 means rising."""
        f0, voiced, _ = librosa.pyin(x, fmin=70, fmax=450, sr=rate)
        f = f0[voiced][-30:]
        return float(np.median(f[-8:]) / np.median(f[:12])) if len(f) > 20 else 1.0

    rows = []
    for n, text in enumerate(texts):
        best = None
        for x in takes(text):
            x, _ = librosa.effects.trim(x, top_db=40)
            loss, heard = judge_take(x, text)
            up = rise(x) if " " in text or text[-1] == "?" else 1.0
            # Yes/no questions differ from statements only by the rising end.
            wh = re.search(r"뭐|누구|어디|몇|얼마|왜", text)
            if text[-1] == "?" and not wh and up < 1.2:
                loss += 1
            if best is None or loss < best[0]:
                best = (loss, heard, up, x)
        loss, heard, up, x = best
        with tempfile.TemporaryDirectory() as tmp:
            wav = str(Path(tmp) / "a.wav")
            sf.write(wav, x, rate)
            subprocess.run(
                ["ffmpeg", "-v", "error", "-y", "-i", wav, "-af",
                 "adelay=60:all=1,apad=pad_dur=0.15,loudnorm=I=-18:TP=-2",
                 "-ac", "1", "-ar", "48000", "-c:a", "libopus", "-b:a", "32k",
                 str(OUT / name(text))], check=True)
        same = re.sub(r"[^가-힣]", "", heard) == re.sub(r"[^가-힣]", "", text)
        rows.append(dict(text=text, heard=heard, same=same, loss=round(loss, 2),
                         rise=round(up, 2), seconds=round(len(x) / rate, 2),
                         file=name(text)))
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
