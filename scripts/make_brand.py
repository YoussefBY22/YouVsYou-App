#!/usr/bin/env python3
"""
Builds every logo file of the app from the master logo (run from the project root):

    python scripts/make_brand.py

Input : assets/brand/master.png  (the "Y vs Y" mark on a transparent background)
Output: assets/brand/mark.png                in-app logo (transparent)
        android_overlay/.../mipmap-*/        launcher icons (black background, adaptive + monochrome)
        web_overlay/                         favicon and PWA icons
        windows_overlay/runner/resources/    app_icon.ico
setup_platforms.py copies the overlays into android/, web/ and windows/.
Needs Pillow (pip install pillow).
"""
import os

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BLACK = (0, 0, 0, 255)


def p(*parts):
    path = os.path.join(ROOT, *parts)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    return path


master = Image.open(p("assets", "brand", "master.png")).convert("RGBA")
mark = master.crop(master.getbbox())
side = max(mark.size)
square = Image.new("RGBA", (side, side), (0, 0, 0, 0))
square.paste(mark, ((side - mark.width) // 2, (side - mark.height) // 2), mark)


def on_black(size, scale, radius=0.0):
    """Logo centred on a black square; [scale] = share of the side used by the mark."""
    img = Image.new("RGBA", (size, size), BLACK)
    inner = int(size * scale)
    logo = square.resize((inner, inner), Image.LANCZOS)
    img.alpha_composite(logo, ((size - inner) // 2, (size - inner) // 2))
    if radius:
        m = Image.new("L", (size, size), 0)
        from PIL import ImageDraw

        ImageDraw.Draw(m).rounded_rectangle((0, 0, size - 1, size - 1), int(size * radius), fill=255)
        img.putalpha(m)
    return img


# in-app
square.resize((512, 512), Image.LANCZOS).save(p("assets", "brand", "mark.png"))

# android launcher (legacy + adaptive + monochrome)
res = ("android_overlay", "app", "src", "main", "res")
for name, px in {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}.items():
    on_black(px, 0.72, radius=0.22).save(p(*res, f"mipmap-{name}", "ic_launcher.png"))
    fg = Image.new("RGBA", (px * 9 // 4, px * 9 // 4), (0, 0, 0, 0))  # 108dp canvas
    inner = int(fg.width * 0.5)
    fg.alpha_composite(square.resize((inner, inner), Image.LANCZOS), ((fg.width - inner) // 2,) * 2)
    fg.save(p(*res, f"mipmap-{name}", "ic_launcher_foreground.png"))
    mono = fg.copy()
    mono.putdata([(255, 255, 255, a) for (_, _, _, a) in mono.convert("RGBA").get_flattened_data()] if hasattr(mono, "get_flattened_data") else [(255, 255, 255, a) for (_, _, _, a) in mono.getdata()])
    mono.save(p(*res, f"mipmap-{name}", "ic_launcher_monochrome.png"))
with open(p(*res, "mipmap-anydpi-v26", "ic_launcher.xml"), "w", encoding="utf-8") as f:
    f.write(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
        '    <background android:drawable="@color/ic_launcher_background"/>\n'
        '    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>\n'
        '    <monochrome android:drawable="@mipmap/ic_launcher_monochrome"/>\n'
        "</adaptive-icon>\n"
    )
with open(p(*res, "values", "ic_launcher_background.xml"), "w", encoding="utf-8") as f:
    f.write('<?xml version="1.0" encoding="utf-8"?>\n<resources>\n    <color name="ic_launcher_background">#000000</color>\n</resources>\n')

# web
on_black(32, 0.8).save(p("web_overlay", "favicon.png"))
for px in (192, 512):
    on_black(px, 0.72, radius=0.22).save(p("web_overlay", "icons", f"Icon-{px}.png"))
    on_black(px, 0.56).save(p("web_overlay", "icons", f"Icon-maskable-{px}.png"))

# windows
on_black(256, 0.78, radius=0.2).save(p("windows_overlay", "runner", "resources", "app_icon.ico"), sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)])
print("brand files written")
