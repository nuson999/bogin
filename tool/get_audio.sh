#!/bin/sh
# Fetch the recordings of an `audio` run and list the ones worth a listen.
#   sh tool/get_audio.sh <run id>
set -e
rm -rf build/audio && mkdir -p build/audio
gh run download "$1" -p 'audio-*' -D build/audio
cp build/audio/*/audio/*.ogg assets/audio/
python tool/make_audio.py --manifest
python - <<'PY'
import glob, json, sys
sys.stdout.reconfigure(encoding="utf-8")
rows = [r for f in glob.glob("build/audio/*/report/*.json") for r in json.load(open(f, encoding="utf-8"))]
print(len(rows), "recorded,", sum(r["ok"] for r in rows), "passed; worth a listen:")
for r in sorted(rows, key=lambda r: r["score"]):
    if not r["ok"]:
        print(r["score"], r["text"], "->", r["heard"], f'{r["seconds"]}s rise {r["rise"]}', r["file"])
PY
