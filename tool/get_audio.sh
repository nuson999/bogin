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
rows.sort(key=lambda r: -r["loss"])
print(len(rows), "recorded,", sum(r["same"] for r in rows), "heard exactly")
for r in rows:
    if not r["same"]:
        print(r["loss"], r["text"], "->", r["heard"], f'{r["seconds"]}s rise {r["rise"]}', r["file"])
PY
