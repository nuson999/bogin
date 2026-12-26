"""Score recordings by asking a speech recogniser to choose between look-alikes.

A recogniser is unsure of a lone syllable, so its free transcript says little.
Here it compares the wanted text with its neighbours (가 카 까, 어 오) and the rank
of the wanted one is the score: 1 means it sounds most like what it should be.
"""
import re

INITIAL = "ㄱㄲㄴㄷㄸㄹㅁㅂㅃㅅㅆㅇㅈㅉㅊㅋㅌㅍㅎ"
# Vowels that a listener tells apart: a, ya, eo, yeo, e, ye, o, yo, u, yu, eu, i, wa, wo, we, wi, ui
VOWELS = [0, 2, 4, 6, 5, 7, 8, 12, 13, 17, 18, 20, 9, 14, 11, 16, 19]
SAME = {1: 5, 3: 7, 10: 11, 15: 11}  # ae=e, yae=ye, wae=oe=we


def split(c: str) -> tuple[int, int, int]:
    n = ord(c) - 0xAC00
    return n // 588, n // 28 % 21, n % 28


def join(i: int, v: int, f: int) -> str:
    return chr(0xAC00 + (i * 21 + v) * 28 + f)


def key(text: str) -> str:
    """Spelling that treats vowels which sound the same as one."""
    out = []
    for c in re.sub(r"[^가-힣]", "", text):
        i, v, f = split(c)
        v = SAME.get(v, v)
        if i in (12, 13, 14):  # after ㅈ ㅉ ㅊ a "y" is not heard: 져 = 저
            v = {2: 0, 6: 4, 7: 5, 12: 8, 17: 13}.get(v, v)
        out.append(join(i, v, f))
    return "".join(out)


def rivals(text: str) -> list[str]:
    """The text first, then versions with one sound of one syllable changed."""
    out = [text]
    for at, c in enumerate(text):
        if not "가" <= c <= "힣":
            continue
        i, v, f = split(c)
        v = SAME.get(v, v)
        full = len(text) == 1
        inits = range(19) if full else [x for x in FAMILY[i] if x != i]
        vowels = VOWELS if full else NEAR.get(v, [])
        new = [(x, v, f) for x in inits] + [(i, x, f) for x in vowels]
        if f:
            new += [(i, v, x) for x in (1, 4, 7, 8, 16, 17, 21)]
        out += [text[:at] + join(*n) + text[at + 1:] for n in new]
    seen, uniq = set(), []
    for t in out:
        if key(t) not in seen:
            seen.add(key(t))
            uniq.append(t)
    return uniq


_groups = ["ㄱㄲㅋ", "ㄷㄸㅌ", "ㅂㅃㅍ", "ㅈㅉㅊ", "ㅅㅆ", "ㄴㅁ", "ㄹㄴ", "ㅇㅎ"]
FAMILY = {n: sorted({INITIAL.index(y) for g in _groups if x in g for y in g})
          for n, x in enumerate(INITIAL)}
NEAR = {4: [8, 0, 18], 8: [4, 13], 18: [13, 20, 4], 13: [18, 8], 0: [4], 6: [12, 4],
        12: [6, 8], 5: [0, 20], 20: [18, 16], 9: [0, 14], 14: [9, 4], 2: [0, 6]}


class Judge:
    def __init__(self, name: str = "openai/whisper-large-v3-turbo", neutral: dict | None = None):
        """neutral: good recordings of lone syllables, {syllable: 16 kHz wave}."""
        import torch
        from transformers import WhisperForConditionalGeneration, WhisperProcessor
        self.torch = torch
        self.proc = WhisperProcessor.from_pretrained(name)
        self.model = WhisperForConditionalGeneration.from_pretrained(name).eval()
        self.head = self.proc.tokenizer("", add_special_tokens=False).input_ids
        t = self.proc.tokenizer
        self.head = [t.convert_tokens_to_ids(x) for x in
                     ("<|startoftranscript|>", "<|ko|>", "<|transcribe|>", "<|notimestamps|>")]
        self.eot = t.eos_token_id
        import numpy as np
        self.silence = self.encode(np.zeros(16000, dtype="float32"))
        self.neutral = neutral or {}
        self.encoded: dict = {}

    def encode(self, wave16k):
        x = self.proc(wave16k, sampling_rate=16000, return_tensors="pt").input_features
        with self.torch.no_grad():
            return self.model.model.encoder(x).last_hidden_state

    def logp(self, enc, texts: list[str]) -> list[float]:
        torch, out = self.torch, []
        for k in range(0, len(texts), 24):
            ids = [self.head + self.proc.tokenizer(" " + t, add_special_tokens=False).input_ids
                   + [self.eot] for t in texts[k:k + 24]]
            size = max(map(len, ids))
            x = torch.tensor([i + [self.eot] * (size - len(i)) for i in ids])
            with torch.no_grad():
                lp = self.model(encoder_outputs=(enc.expand(len(ids), -1, -1),),
                                decoder_input_ids=x[:, :-1]).logits.log_softmax(-1)
            got = lp.gather(2, x[:, 1:, None])[..., 0]
            for row, i in zip(got, ids):
                # Stop before end-of-text: a full stop may follow just as well.
                out.append(row[len(self.head) - 1:len(i) - 2].sum().item())
        return out

    def favour(self, text: str, all_: list[str]) -> list[float]:
        """How much the recogniser likes each spelling whatever is said.

        Measured on syllables that share neither consonant nor vowel with the text.
        Silence alone overrates rare spellings: it made 싸 lose to 쒀 and 모 to 몌.
        """
        i, v, _ = split(text[0])
        far = [t for t in self.neutral if split(t)[0] != i and split(t)[1] != v]
        far = far[::max(1, len(far) // 14)][:14]
        for t in far:
            if t not in self.encoded:
                self.encoded[t] = self.encode(self.neutral[t])
        got = [self.logp(e, all_) for e in [self.encoded[t] for t in far] or [self.silence]]
        return [sum(x) / len(x) for x in zip(*got)]

    def rank(self, wave16k, text: str) -> tuple[int, float, str]:
        """Rank among rivals, margin to the best rival, and the best match."""
        enc, all_ = self.encode(wave16k), rivals(text)
        prior = self.favour(text, all_)
        s = [a - p for a, p in zip(self.logp(enc, all_), prior)]
        order = sorted(range(len(s)), key=lambda n: -s[n])
        best = max(s[1:], default=s[0])
        return order.index(0) + 1, s[0] - best, all_[order[0]]

    def hear(self, wave16k) -> str:
        x = self.proc(wave16k, sampling_rate=16000, return_tensors="pt").input_features
        with self.torch.no_grad():
            y = self.model.generate(x, language="ko", task="transcribe", max_new_tokens=60)
        return self.proc.batch_decode(y, skip_special_tokens=True)[0].strip()
