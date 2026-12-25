"""Draw the app icon: the syllable 보, its consonant above its vowel.

    python tool/make_icon.py        # needs Pillow
"""
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
RES = ROOT / "android/app/src/main/res"
BACK = "#0B6477"
# Bars on Android's 108-unit adaptive icon grid.
SHAPES = [
    ("#FFFFFF", [(38, 32, 43, 56), (65, 32, 70, 56), (43, 40, 65, 45), (43, 51, 65, 56)]),
    ("#FFC9D3", [(51.5, 60, 56.5, 69), (33, 69, 75, 74)]),
]


def main() -> None:
    size = 1024
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    draw.rounded_rectangle((0, 0, size - 1, size - 1), 200, fill=BACK)
    k = size / 72
    for color, bars in SHAPES:
        for x0, y0, x1, y1 in bars:
            draw.rectangle(((x0 - 18) * k, (y0 - 17) * k, (x1 - 18) * k, (y1 - 17) * k), fill=color)
    for name, px in dict(mdpi=48, hdpi=72, xhdpi=96, xxhdpi=144, xxxhdpi=192).items():
        img.resize((px, px), Image.LANCZOS).save(RES / f"mipmap-{name}/ic_launcher.png")
    img.resize((512, 512), Image.LANCZOS).save(ROOT / "docs/icon.png")

    ns = 'xmlns:android="http://schemas.android.com/apk/res/android"'
    paths = "".join(
        f'    <path android:fillColor="{c}" android:pathData="'
        + "".join(f"M{x0},{y0}H{x1}V{y1}H{x0}Z" for x0, y0, x1, y1 in bars) + '" />\n'
        for c, bars in SHAPES)
    files = {
        "drawable/ic_launcher_foreground.xml":
            f'<vector {ns}\n    android:width="108dp" android:height="108dp"\n'
            f'    android:viewportWidth="108" android:viewportHeight="108">\n{paths}</vector>\n',
        "mipmap-anydpi-v26/ic_launcher.xml":
            f'<adaptive-icon {ns}>\n'
            '    <background android:drawable="@color/ic_launcher_background" />\n'
            '    <foreground android:drawable="@drawable/ic_launcher_foreground" />\n'
            '    <monochrome android:drawable="@drawable/ic_launcher_foreground" />\n'
            '</adaptive-icon>\n',
        "values/colors.xml":
            f'<resources>\n    <color name="ic_launcher_background">{BACK}</color>\n</resources>\n',
    }
    for path, text in files.items():
        (RES / path).parent.mkdir(exist_ok=True)
        (RES / path).write_text(text, "utf-8")


if __name__ == "__main__":
    main()
