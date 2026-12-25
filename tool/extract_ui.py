"""Print the Uzbek interface strings with the file they come from, for review."""
import re
import sys
from pathlib import Path

sys.stdout.reconfigure(encoding="utf-8")
for f in sorted((Path(__file__).parent.parent / "lib/src").glob("*.dart")):
    text = re.sub(r"'\s*\n\s*'", "", f.read_text("utf-8"))
    for s in re.findall(r"'((?:[^'\\\n]|\\.)*)'", text):
        if re.search(r"[A-Zʻʼa-z]{3}", s) and (" " in s or s[:1].isupper()) \
                and not s.startswith(("package:", "Unknown", "http", "assets")):
            print(f"{f.name}\t{s}")
