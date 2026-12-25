"""Print every Uzbek string of a lesson, without its Korean source.

The list goes to a reviewer who back-translates it blind (see docs/REVIEW.md).

    python tool/extract_uz.py assets/content/a1/lesson_01.json
"""
import json
import re
import sys

KEYS = {"uz", "title", "goal", "note", "body", "trap", "scene", "why", "prompt"}


def walk(node, path=""):
    if isinstance(node, dict):
        for k, v in node.items():
            if k in KEYS and isinstance(v, str):
                yield f"{path}{k}", re.sub(r"\{([^|}]*)\|[^}]*\}", r"\1", v)
            else:
                yield from walk(v, f"{path}{k}.")
    elif isinstance(node, list):
        for i, v in enumerate(node):
            yield from walk(v, f"{path}{i}.")


sys.stdout.reconfigure(encoding="utf-8")
for path, text in walk(json.load(open(sys.argv[1], encoding="utf-8"))):
    print(f"{path}\t{text}")
