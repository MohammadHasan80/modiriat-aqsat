"""Generate Android launcher icons (dark glassmorphism style).

Draws a rounded dark tile with a cyan glowing circle and the Persian letter
"ق" (from Vazirmatn Bold) in white, plus a small orange accent dot.
Outputs ic_launcher.png for all mipmap densities.
"""
from PIL import Image, ImageDraw, ImageFont
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FONT = os.path.join(ROOT, "assets", "fonts", "Vazirmatn-Bold.ttf")
OUT_BASE = os.path.join(ROOT, "android", "app", "src", "main", "res")

SIZES = {
    "mipmap-mdpi": 48,
    "mipmap-hdpi": 72,
    "mipmap-xhdpi": 96,
    "mipmap-xxhdpi": 144,
    "mipmap-xxxhdpi": 192,
}

S = 1024  # master canvas


def hex_to_rgba(h, alpha=255):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), alpha)


def make_master():
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    # Rounded dark tile with subtle vertical gradient
    radius = int(S * 0.22)
    tile = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    td = ImageDraw.Draw(tile)
    top = hex_to_rgba("#10192E")
    bottom = hex_to_rgba("#080C17")
    for y in range(S):
        t = y / S
        color = tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(3)) + (255,)
        td.line([(0, y), (S, y)], fill=color)
    mask = Image.new("L", (S, S), 0)
    md = ImageDraw.Draw(mask)
    md.rounded_rectangle([0, 0, S - 1, S - 1], radius=radius, fill=255)
    img.paste(tile, (0, 0), mask)

    # Cyan glow rings
    cx, cy = S // 2, S // 2
    for r_frac, alpha in ((0.40, 70), (0.34, 110)):
        r = int(S * r_frac)
        d.ellipse(
            [cx - r, cy - r, cx + r, cy + r],
            fill=hex_to_rgba("#06B6D4", alpha),
        )

    # Main circle
    r = int(S * 0.30)
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=hex_to_rgba("#06B6D4", 235))

    # Persian letter
    if os.path.exists(FONT):
        font = ImageFont.truetype(FONT, int(S * 0.42))
    else:  # fallback
        font = ImageFont.load_default()
    bbox = d.textbbox((0, 0), "ق", font=font)
    tw = bbox[2] - bbox[0]
    th = bbox[3] - bbox[1]
    d.text(
        (cx - tw / 2 - bbox[0], cy - th / 2 - bbox[1]),
        "ق",
        font=font,
        fill=(255, 255, 255, 255),
    )

    # Orange accent dot (reminder vibe)
    dot_r = int(S * 0.055)
    dx, dy = int(S * 0.80), int(S * 0.22)
    d.ellipse(
        [dx - dot_r, dy - dot_r, dx + dot_r, dy + dot_r],
        fill=hex_to_rgba("#F97316", 255),
        outline=hex_to_rgba("#080C17", 255),
        width=int(S * 0.015),
    )
    return img


def main():
    master = make_master()
    for folder, size in SIZES.items():
        out_dir = os.path.join(OUT_BASE, folder)
        os.makedirs(out_dir, exist_ok=True)
        master.resize((size, size), Image.LANCZOS).save(
            os.path.join(out_dir, "ic_launcher.png")
        )
        print("OK", folder, size)


if __name__ == "__main__":
    main()
