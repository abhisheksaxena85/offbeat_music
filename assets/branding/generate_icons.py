#!/usr/bin/env python3
"""Draws Offbeat's launcher icons from the S-01 Launch mark (WI-053).

The mark (artboard A-S01-Launch, `OffbeatMark` in
lib/app/first_run/launch_page.dart, splash_mark.xml): a 140 x 92 box; a brass
record (circle, edge 92) at x 48 behind a text-1 sleeve (92 x 92 square,
corners 12), on the dark theme's bg.

Writes, with no third-party packages (pure Python, 4 x 4 supersampling):
  - android/app/src/main/res/mipmap-*/ic_launcher.png  (legacy, before API 26)
  - assets/branding/offbeat-icon-512.png               (Play Store listing)
The adaptive icon (API 26+) is vector XML and is not generated here.

Run from the repository root: python3 -I assets/branding/generate_icons.py
"""

import os
import struct
import sys
import zlib

BG = (0x13, 0x11, 0x10)
SLEEVE = (0xF4, 0xEE, 0xE6)
RECORD = (0xF2, 0xC1, 0x4E)

MARK_W, MARK_H, EDGE, OFFSET, CORNER = 140.0, 92.0, 92.0, 48.0, 12.0

# Legacy icon: a rounded square of bg filling the canvas (corner 18 %),
# the mark 68 % of the width, centred.
ICON_CORNER = 0.18
MARK_SHARE = 0.68

LEGACY = {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}
SS = 4


def in_round_rect(x, y, left, top, w, h, r):
    if x < left or y < top or x > left + w or y > top + h:
        return False
    cx = min(max(x, left + r), left + w - r)
    cy = min(max(y, top + r), top + h - r)
    return (x - cx) ** 2 + (y - cy) ** 2 <= r * r


def render(size, rounded_bg):
    scale = size * MARK_SHARE / MARK_W
    ox = (size - MARK_W * scale) / 2
    oy = (size - MARK_H * scale) / 2
    rad = EDGE * scale / 2
    rcx, rcy = ox + (OFFSET + EDGE / 2) * scale, oy + EDGE / 2 * scale
    edge, corner = EDGE * scale, CORNER * scale
    bg_r = size * ICON_CORNER if rounded_bg else 0.0
    rows = []
    for py in range(size):
        row = bytearray([0])
        for px in range(size):
            acc = [0.0, 0.0, 0.0, 0.0]
            for sy in range(SS):
                for sx in range(SS):
                    x = px + (sx + 0.5) / SS
                    y = py + (sy + 0.5) / SS
                    if not in_round_rect(x, y, 0, 0, size, size, bg_r):
                        continue
                    if in_round_rect(x, y, ox, oy, edge, edge, corner):
                        c = SLEEVE
                    elif (x - rcx) ** 2 + (y - rcy) ** 2 <= rad * rad:
                        c = RECORD
                    else:
                        c = BG
                    acc[0] += c[0]
                    acc[1] += c[1]
                    acc[2] += c[2]
                    acc[3] += 255
            n = SS * SS
            a = acc[3] / n
            if a == 0:
                row += bytes(4)
            else:
                k = 255 / acc[3]
                row += bytes(
                    [round(acc[0] * k), round(acc[1] * k), round(acc[2] * k), round(a)]
                )
        rows.append(bytes(row))
    return rows


def write_png(path, size, rows):
    def chunk(kind, data):
        body = kind + data
        return struct.pack(">I", len(data)) + body + struct.pack(">I", zlib.crc32(body))

    raw = b"".join(rows)
    png = b"\x89PNG\r\n\x1a\n"
    png += chunk(b"IHDR", struct.pack(">IIBBBBB", size, size, 8, 6, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(raw, 9))
    png += chunk(b"IEND", b"")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as f:
        f.write(png)
    print(path, size)


def main():
    if not os.path.isfile("pubspec.yaml"):
        sys.exit("Run from the repository root.")
    res = "android/app/src/main/res"
    for density, size in LEGACY.items():
        write_png(f"{res}/mipmap-{density}/ic_launcher.png", size, render(size, True))
    # Play Store: a full square (Play applies its own mask).
    write_png("assets/branding/offbeat-icon-512.png", 512, render(512, False))


if __name__ == "__main__":
    main()
