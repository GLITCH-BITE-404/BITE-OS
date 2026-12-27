#!/usr/bin/python3 -I
import json, os, re, shutil, subprocess, sys, tempfile, time, zipfile
from pathlib import Path

HOME = Path.home()
ROOT = HOME / ".local/share/bite-os/rices"
LOOKS = HOME / ".local/share/bite-os/looks"
SWITCH = HOME / ".config/glitch/bin/dots-switch.sh"
SERP_STATE = ".local/state/serpantinum"
CACHE = Path(os.environ.get("XDG_CACHE_HOME") or HOME / ".cache")
STATE = Path(os.environ.get("XDG_STATE_HOME") or HOME / ".local/state")

MANAGED = [".config/hypr", ".config/quickshell", ".config/caelestia", ".config/foot", ".config/matugen",
           ".config/rofi", ".config/cava", ".config/serpantinum", ".local/share/serpantinum", SERP_STATE]
SETTINGS = {
    "caelestia": (".config/caelestia/shell.json",
                  ["appearance", "background", "bar", "border", "dashboard", "notifs", "osd", "sidebar", "utilities"]),
    "serpantinum": (".config/serpantinum/settings.json",
                    ["bar", "theme", "osd", "notifications", "lockscreen", "widgets", "wallpaperPicker"]),
}
WHOLE = {"style": ".config/serpantinum/bite-style.json",
         "widget_options": ".config/serpantinum/bite-widgets.json",
         "colors": SERP_STATE + "/qs_colors.json"}
LOCK = SERP_STATE + "/lockscreen/layout.json"
IMAGES = {".png", ".jpg", ".jpeg", ".webp"}
VIDEOS = {".mp4", ".webm", ".mkv", ".mov"}
MAX_WALL = 150 * 1024 * 1024
MAX_JSON = 1024 * 1024

BAD_KEY = re.compile(r"command|exec|script|path|file|url|text|note|content|(?<!pa)city|latitude|longitude|location|"
                     r"mail|user(name)?$|token|key$|pass|secret|^ip$|__proto__", re.I)
COLOR = re.compile(r"^#[0-9a-fA-F]{3,8}$")
GOOD_KEY = re.compile(r"^[\w.-]{1,60}$")
GOOD_TEXT = re.compile(r"^[\w #.,:+%()-]{0,120}$")


class Problem(Exception):
    pass


def clean(v, blank=False, depth=0):
    if depth > 12:
        return None
    if v is None or isinstance(v, bool):
        return v
    if isinstance(v, (int, float)):
        return v if abs(v) < 1e15 else None
    if isinstance(v, str):
        return v if GOOD_TEXT.match(v) and "\n" not in v else ("" if blank else None)
    if isinstance(v, list):
        out = [clean(x, blank, depth + 1) for x in v[:300]]
        return [x for x in out if x is not None]
    if isinstance(v, dict):
        out = {}
        for k, x in list(v.items())[:300]:
            if not isinstance(k, str) or not GOOD_KEY.match(k):
                continue
            if BAD_KEY.search(k) and not isinstance(x, bool) and not (isinstance(x, str) and COLOR.match(x)):
                if blank and isinstance(x, str):
                    out[k] = ""
                continue
            x = clean(x, blank, depth + 1)
            if x is not None:
                out[k] = x
        return out
    return None


def clean_look(raw):
    if not isinstance(raw, dict) or raw.get("bite_look") != 1:
        raise Problem("This isn't a BITE-OS look file.")
    desktop = raw.get("desktop")
    if desktop not in SETTINGS:
        raise Problem("This look is for a desktop you don't have.")
    out = {"bite_look": 1, "desktop": desktop, "name": tidy_name(raw.get("name"))}
    part = raw.get("settings")
    if isinstance(part, dict):
        out["settings"] = clean({k: v for k, v in part.items() if k in SETTINGS[desktop][1]})
    if desktop == "serpantinum":
        for k in WHOLE:
            if isinstance(raw.get(k), dict):
                out[k] = clean(raw[k])
        if isinstance(raw.get("widgets"), list):
            out["widgets"] = [w for w in clean(raw["widgets"], True) if isinstance(w, dict)]
        if isinstance(raw.get("lockscreen"), dict):
            out["lockscreen"] = clean(raw["lockscreen"], True)
        s = raw.get("screen")
        if isinstance(s, list) and len(s) == 2 and all(isinstance(n, (int, float)) and 200 < n < 20000 for n in s):
            out["screen"] = s
    else:
        s = raw.get("scheme")
        if isinstance(s, dict):
            s = {k: s.get(k) for k in ("name", "flavour", "mode", "variant")}
            if all(isinstance(v, str) and re.fullmatch(r"[a-z0-9][a-z0-9-]{0,40}", v) for v in s.values()):
                out["scheme"] = s
    return out


def tidy_name(n):
    n = re.sub(r"[^\w-]+", "-", n if isinstance(n, str) else "").strip("-_")[:40]
    return n or "my-look"


def read_json(p, default=None):
    try:
        return json.loads(Path(p).read_text())
    except (OSError, ValueError):
        return default


def write_json(p, data):
    p = Path(p)
    p.parent.mkdir(parents=True, exist_ok=True)
    p.write_text(json.dumps(data, indent=2, ensure_ascii=False))


def merge(old, new):
    if isinstance(old, dict) and isinstance(new, dict):
        out = dict(old)
        for k, v in new.items():
            out[k] = merge(old[k], v) if k in old else v
        return out
    return new


def active():
    try:
        name = (ROOT / ".active").read_text().strip()
    except OSError:
        name = ""
    if name not in SETTINGS:
        raise Problem("Switch to caelestia or serpantinum first (SUPER+ESC).")
    return name


def monitor():
    try:
        mons = json.loads(subprocess.run(["hyprctl", "-j", "monitors"], capture_output=True, timeout=5).stdout)
        m = next((m for m in mons if m.get("focused")), mons[0])
        w, h = m["width"] / m["scale"], m["height"] / m["scale"]
        if m.get("transform", 0) % 2:
            w, h = h, w
        return m["name"], [round(w), round(h)]
    except (OSError, ValueError, IndexError, KeyError, subprocess.SubprocessError):
        return None, None


def serp_qml():
    return str(HOME / ".local/share/serpantinum/src/quickshell/Shell.qml")


def current_wallpaper(desktop, mon):
    if desktop == "caelestia":
        try:
            p = Path((STATE / "caelestia/wallpaper/path.txt").read_text().strip())
        except OSError:
            return None
    else:
        try:
            r = subprocess.run(["quickshell", "-p", serp_qml(), "ipc", "call", "wallpaper", "getWallpaperPath", mon or ""],
                               capture_output=True, text=True, timeout=5)
            p = Path(r.stdout.strip().removeprefix("file://"))
        except (OSError, subprocess.SubprocessError):
            return None
    return p if p.is_absolute() and p.is_file() else None


def strip_wallpaper(src, dst):
    ext = src.suffix.lower()
    if ext in VIDEOS:
        r = subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(src), "-map", "0:v:0", "-map_metadata", "-1",
                            "-c", "copy", str(dst)], capture_output=True)
        return r.returncode == 0
    from PIL import Image
    try:
        with Image.open(src) as im:
            fmt = im.format
            if fmt == "JPEG":
                turn = im.getexif().get(274, 1)
                if turn == 1:
                    im.save(dst, "JPEG", quality="keep")
                else:
                    from PIL import ImageOps
                    ImageOps.exif_transpose(im).save(dst, "JPEG", quality=95, exif=b"")
            elif fmt == "PNG":
                from PIL.PngImagePlugin import PngInfo
                im.info = {k: v for k, v in im.info.items() if k in ("transparency", "gamma", "srgb")}
                im.save(dst, "PNG", pnginfo=PngInfo())
            elif fmt == "WEBP":
                im.save(dst, "WEBP", quality=95, exif=b"", xmp=b"")
            else:
                return False
        return True
    except (OSError, ValueError):
        return False


def share(name, folder):
    desktop = active()
    mon, screen = monitor()
    path, _ = SETTINGS[desktop]
    look = {"bite_look": 1, "desktop": desktop, "name": name, "settings": read_json(HOME / path, {})}
    if desktop == "serpantinum":
        for k, p in WHOLE.items():
            look[k] = read_json(HOME / p)
        if mon:
            look["widgets"] = read_json(HOME / SERP_STATE / "widgets" / mon / "layout.json")
            look["screen"] = screen
        look["lockscreen"] = read_json(HOME / LOCK)
    else:
        look["scheme"] = read_json(STATE / "caelestia/scheme.json")
    look = clean_look(look)
    folder.mkdir(parents=True, exist_ok=True)
    out = folder / (look["name"] + ".bitelook")
    n = 2
    while out.exists():
        out = folder / f"{look['name']}-{n}.bitelook"
        n += 1
    wall = current_wallpaper(desktop, mon)
    with tempfile.TemporaryDirectory() as t:
        put = None
        if wall and wall.suffix.lower() in IMAGES | VIDEOS and wall.stat().st_size <= MAX_WALL:
            f = Path(t) / ("wallpaper" + wall.suffix.lower())
            if strip_wallpaper(wall, f):
                put = f
        with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
            z.writestr("look.json", json.dumps(look, indent=2, ensure_ascii=False))
            if put:
                z.write(put, put.name, zipfile.ZIP_STORED)
    print(f"\nSaved: {out}  ({max(1, out.stat().st_size // 1024)} KB)")
    print("Inside: " + ", ".join(describe(look, put is not None)))
    if not put:
        print("The wallpaper couldn't be added, so it's not in the file.")
    print("Not inside: your clipboard, notes, location, keybinds, scripts and file names.")
    print("If your wallpaper is a personal photo, remember you're sharing it too.")


def describe(look, wall):
    parts = []
    if look.get("settings"):
        parts.append("bar and theme settings")
    if look.get("scheme") or look.get("colors"):
        parts.append("colours")
    if look.get("widgets"):
        parts.append(f"{len(look['widgets'])} desktop widgets")
    if look.get("lockscreen"):
        parts.append("lock screen")
    if wall:
        parts.append("wallpaper")
    return parts or ["nothing yet"]


def open_look(file):
    try:
        z = zipfile.ZipFile(file)
        info = z.getinfo("look.json")
        if info.file_size > MAX_JSON:
            raise Problem("This file is too big to be a real look.")
        look = clean_look(json.loads(z.read(info)))
        walls = [i for i in z.infolist() if re.fullmatch(r"wallpaper\.[a-z0-9]{3,4}", i.filename)
                 and Path(i.filename).suffix in IMAGES | VIDEOS and i.file_size <= MAX_WALL]
        return z, look, walls[0] if walls else None
    except (OSError, KeyError, ValueError, zipfile.BadZipFile, RuntimeError, RecursionError):
        raise Problem("This isn't a BITE-OS look file, or it's damaged.")


def copy_desktop(src, dst):
    shutil.rmtree(dst, ignore_errors=True)
    dst.mkdir(parents=True)
    for rel in MANAGED:
        if (src / rel).exists():
            (dst / rel).parent.mkdir(parents=True, exist_ok=True)
            subprocess.run(["cp", "-a", "--reflink=auto", str(src / rel), str(dst / rel)], check=True)
    (dst / "manifest.txt").write_text("\n".join(MANAGED) + "\n")
    (dst / "meta.txt").write_text(time.strftime("saved=%Y%m%d-%H%M%S\n"))


def scale_widgets(items, old, new):
    if not old or not new or old == new:
        return items
    fx, fy = new[0] / old[0], new[1] / old[1]
    size = min(fx, fy)
    for w in items:
        for k, f in (("wX", fx), ("wY", fy), ("wWidth", size), ("wHeight", size)):
            if isinstance(w.get(k), (int, float)):
                w[k] = w[k] * f
    return items


def switch(desktop, src):
    env = dict(os.environ, DOTS_SRC=str(src))
    env.pop("DOTS_LOCK_OWNER", None)
    subprocess.run(["bash", str(SWITCH), desktop], env=env, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    try:
        ok = (ROOT / ".loaded-from").read_text().strip() == f"{desktop}\t{Path(src).resolve()}"
    except OSError:
        ok = False
    if not ok:
        raise Problem("The desktop didn't switch, nothing was changed. Try again in a moment.")


def set_wallpaper(desktop, path):
    if desktop == "caelestia":
        subprocess.run([str(HOME / ".config/hypr/scripts/wallpaper.sh"), str(path)],
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        return
    for _ in range(20):
        r = subprocess.run(["quickshell", "-p", serp_qml(), "ipc", "call", "wallpaper", "setWallpaper", "all", str(path), "fade"],
                           stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        if r.returncode == 0:
            return
        time.sleep(0.5)


def set_scheme(s):
    subprocess.run(["caelestia", "scheme", "set", "-n", s["name"], "-f", s["flavour"], "-m", s["mode"], "-v", s["variant"]],
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


def remember():
    desktop = active()
    mon, _ = monitor()
    copy_desktop(HOME, LOOKS / "before")
    wall = current_wallpaper(desktop, mon)
    scheme = clean_look({"bite_look": 1, "desktop": "caelestia", "scheme": read_json(STATE / "caelestia/scheme.json")}).get("scheme")
    write_json(LOOKS / "before.json", {"desktop": desktop, "wallpaper": str(wall) if wall else "", "scheme": scheme})


def try_look(file):
    z, look, wall = open_look(file)
    desktop = look["desktop"]
    now = active()
    saved = [HOME] if now == desktop else [ROOT / "_last" / desktop, ROOT / desktop]
    src = next((s for s in saved if s == HOME or (s / "manifest.txt").is_file()), None)
    if not src:
        raise Problem(f"You don't have {desktop} set up.")
    mon, screen = monitor()
    print("Keeping a copy of your desktop...")
    if not (LOOKS / "before.json").exists():
        remember()
    new = LOOKS / "current"
    copy_desktop(src, new)

    path, _ = SETTINGS[desktop]
    if look.get("settings"):
        write_json(new / path, merge(read_json(new / path, {}), look["settings"]))
    if desktop == "serpantinum":
        for k, p in WHOLE.items():
            if look.get(k):
                write_json(new / p, merge(read_json(new / p, {}), look[k]))
        if "widgets" in look and mon:
            write_json(new / SERP_STATE / "widgets" / mon / "layout.json",
                       scale_widgets(look["widgets"], look.get("screen"), screen))
        if look.get("lockscreen"):
            write_json(new / LOCK, look["lockscreen"])

    picture = None
    if wall:
        picture = LOOKS / "wallpapers" / (look["name"] + Path(wall.filename).suffix)
        picture.parent.mkdir(parents=True, exist_ok=True)
        with z.open(wall) as a, open(picture, "wb") as b:
            shutil.copyfileobj(a, b)
        kind = subprocess.run(["file", "-b", "--mime-type", str(picture)], capture_output=True, text=True).stdout
        if not kind.startswith(("image/", "video/")) or "svg" in kind:
            picture.unlink()
            picture = None

    print("Putting the look on, the screen will flicker for a few seconds...")
    switch(desktop, new)
    if picture:
        set_wallpaper(desktop, picture)
    if look.get("scheme"):
        set_scheme(look["scheme"])
    print("\nDone. Don't like it? Pick 'Undo' in the menu, or run: rice undo-look")


def undo():
    b = read_json(LOOKS / "before.json")
    if not b or not (LOOKS / "before/manifest.txt").is_file():
        raise Problem("There's no look to undo.")
    print("Putting your desktop back...")
    switch(b["desktop"], LOOKS / "before")
    if b.get("wallpaper") and Path(b["wallpaper"]).is_file():
        set_wallpaper(b["desktop"], b["wallpaper"])
    if b["desktop"] == "caelestia" and b.get("scheme"):
        set_scheme(b["scheme"])
    (LOOKS / "before.json").unlink()
    print("Done, it's how it was before.")


def main():
    cmd, args = (sys.argv[1] if len(sys.argv) > 1 else ""), sys.argv[2:]
    if cmd == "share" and len(args) == 2:
        share(args[0], Path(args[1]))
    elif cmd == "info" and len(args) == 1:
        _, look, wall = open_look(args[0])
        print(f"{look['name']}, a look for {look['desktop']}")
        print("Changes: " + ", ".join(describe(look, wall is not None)))
    elif cmd == "list" and len(args) == 1:
        files = sorted(Path(args[0]).glob("*.bitelook"), key=lambda p: p.stat().st_mtime, reverse=True)[:30]
        for f in files:
            try:
                _, look, wall = open_look(f)
            except Problem:
                continue
            print("\t".join([str(f), look["name"], look["desktop"], ", ".join(describe(look, wall is not None))]))
        print("UNDO\t" + ("1" if (LOOKS / "before.json").exists() else "0"))
    elif cmd == "try" and len(args) == 1:
        try_look(args[0])
    elif cmd == "undo":
        undo()
    elif cmd == "keep":
        (LOOKS / "before.json").unlink(missing_ok=True)
    else:
        raise Problem("usage: look.py share <name> <folder> | info <file> | try <file> | undo | keep")


try:
    main()
except Problem as e:
    print(e, file=sys.stderr)
    sys.exit(1)
except subprocess.CalledProcessError:
    print("Couldn't copy your desktop (is the disk full?). Nothing was changed.", file=sys.stderr)
    sys.exit(1)
