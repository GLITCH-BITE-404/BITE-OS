#!/usr/bin/python3 -I
import os
import struct
import sys
from pathlib import Path

import numpy as np

COLORS = {"yellow": "ffd400", "red": "ff2a3c", "green": "2bff6a", "blue": "22c8ff", "pink": "ff2f92", "white": "f4f4f4"}
CYCLE = ["yellow", "pink", "blue", "green", "red"]
STEPS = 4
DELAY = 90


def rgb(name):
    return np.array([int(COLORS[name][i:i + 2], 16) for i in (4, 2, 0)], float)


def read(path):
    d = path.read_bytes()
    if d[:4] != b"Xcur":
        return []
    out = []
    for i in range(struct.unpack("<I", d[12:16])[0]):
        kind, size, pos = struct.unpack("<3I", d[16 + i * 12:28 + i * 12])
        if kind != 0xFFFD0002:
            continue
        w, h, x, y, delay = struct.unpack("<5I", d[pos + 16:pos + 36])
        px = np.frombuffer(d, "u1", w * h * 4, pos + 36).reshape(h, w, 4).astype(float)
        out.append((size, w, h, x, y, delay, px))
    return out


def write(path, images):
    pos = 16 + 12 * len(images)
    toc, body = b"", b""
    for size, w, h, x, y, delay, px in images:
        toc += struct.pack("<3I", 0xFFFD0002, size, pos + len(body))
        body += struct.pack("<9I", 36, 0xFFFD0002, size, 1, w, h, x, y, delay) + px.astype("u1").tobytes()
    path.write_bytes(b"Xcur" + struct.pack("<3I", 16, 0x10000, len(images)) + toc + body)


def paint(px, color, flip):
    a = px[..., 3:4]
    light = np.divide(px[..., :3].mean(2, keepdims=True), a, out=np.zeros_like(a), where=a > 0).clip(0, 1)
    if flip:
        light = 1 - light
    out = px.copy()
    out[..., :3] = (color * (1 - light) + 10 * light) * a / 255
    return out.clip(0, 255)


def main():
    look, theme, size = sys.argv[1], sys.argv[2], int(sys.argv[3])
    home = Path.home()
    src = next((p for p in (home / ".local/share/icons" / theme / "cursors", home / ".icons" / theme / "cursors",
                            Path("/usr/share/icons") / theme / "cursors") if p.is_dir()), None)
    if not src or (look != "cycle" and look not in COLORS):
        sys.exit(1)
    name = f"bite-hacker-{look}"
    out = home / ".local/share/icons" / name
    stamp = f"{theme} {size}"
    if (out / "made-from").is_file() and (out / "made-from").read_text() == stamp:
        print(name)
        return
    (out / "cursors").mkdir(parents=True, exist_ok=True)
    arrow = read(src / "left_ptr")
    sizes = sorted({i[0] for i in arrow})
    keep = {min(sizes, key=lambda s: abs(s - want)) for want in (size, size * 2)}
    body = arrow[0][6]
    solid = body[body[..., 3] > 200][:, :3]
    flip = solid.mean() > 127
    if look == "cycle":
        ring = [rgb(c) for c in CYCLE]
        colors = [ring[i] * (1 - k / STEPS) + ring[(i + 1) % len(ring)] * k / STEPS
                  for i in range(len(ring)) for k in range(STEPS)]
    else:
        colors = [rgb(look)]
    for f in src.iterdir():
        to = out / "cursors" / f.name
        to.unlink(missing_ok=True)
        if f.is_symlink() and "/" not in os.readlink(f):
            to.symlink_to(os.readlink(f))
            continue
        images = [i for i in read(f) if i[0] in keep]
        done = []
        for s in sorted({i[0] for i in images}):
            frames = [i for i in images if i[0] == s]
            if len(frames) == 1 and len(colors) > 1:
                frames = [frames[0][:5] + (DELAY, frames[0][6])] * len(colors)
            for n, i in enumerate(frames):
                done.append(i[:6] + (paint(i[6], colors[n % len(colors)], flip),))
        if done:
            write(to, done)
    (out / "index.theme").write_text(f"[Icon Theme]\nName={name}\nInherits={theme}\n")
    (out / "made-from").write_text(stamp)
    print(name)


main()
