#!/usr/bin/python3 -I
import hashlib, ipaddress, json, os, re, resource, shutil, socket, subprocess, sys, tempfile, time, zipfile
from pathlib import Path
from urllib.parse import quote, urljoin, urlsplit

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
                  ["appearance", "background", "bar", "border", "dashboard", "launcher", "lock", "notifs", "osd", "sidebar",
                   "utilities"]),
    "serpantinum": (".config/serpantinum/settings.json",
                    ["bar", "dock", "launcher", "theme", "osd", "notifications", "lockscreen", "widgets", "wallpaperPicker",
                     "wallpaperTransition"]),
}
KEEP = {"bar.monitors", "bar.workspaces", "dock.apps", "dock.editing", "theme.apps", "theme.activePreset", "notifications.dnd",
        "notifications.sound", "notifications.soundFile", "notifications.timeoutLow", "notifications.timeoutNormal",
        "notifications.timeoutCritical", "notifications.overrideAppTimeouts", "notifications.rightClickClose"}
LOCK_KEYS = {"lock": {"useWallpaper", "recolourLogo"},
             "lockscreen": {"backgroundMode", "introMode", "introPool", "promptBackdropMode", "wallpaperBlur"}}
WHOLE = {"style": ".config/serpantinum/bite-style.json",
         "widget_options": ".config/serpantinum/bite-widgets.json",
         "colors": SERP_STATE + "/qs_colors.json"}
PARTS = {"wallpaper": "wallpaper", "colours": "colours", "bar": "bar and menus", "widgets": "desktop widgets",
         "lock": "lock screen", "windows": "window style", "terminal": "terminal", "effects": "effects"}
SETTING_PART = {"theme": "colours", "background": "widgets", "widgets": "widgets", "lock": "lock", "lockscreen": "lock"}
LOCK_STYLE = ("lockStyle", "unlockFx", "lockLayer")
STYLE = {"caelestia": ".config/caelestia/bite-style.json", "serpantinum": WHOLE["style"]}
FOOT = ".config/foot/foot.ini"
TERMINAL = {"font": ("main", "font", r"[\w .-]{1,60}:size=\d{1,2}(\.\d{1,2})?"),
            "pad": ("main", "pad", r"\d{1,3}x\d{1,3}"),
            "cursor": ("cursor", "style", r"beam|block|underline"),
            "alpha": ("colors-dark", "alpha", r"0?\.\d{1,3}|0|1(\.0+)?")}
WINDOWS = {"gaps_in": ("general:gaps_in", 100), "gaps_out": ("general:gaps_out", 200),
           "border": ("general:border_size", 20), "rounding": ("decoration:rounding", 60),
           "active_opacity": ("decoration:active_opacity", 1), "inactive_opacity": ("decoration:inactive_opacity", 1),
           "blur": ("decoration:blur:enabled", 1), "blur_size": ("decoration:blur:size", 20),
           "blur_passes": ("decoration:blur:passes", 5), "shadow": ("decoration:shadow:enabled", 1),
           "dim": ("decoration:dim_inactive", 1), "animations": ("animations:enabled", 1)}
WINDOWS_FILE = ".config/hypr/look.conf"
BORDER = re.compile(r"^(rgba\([0-9a-f]{8}\) ?){1,6}(\d{1,3}deg)?$")
PICS = {"desktop": "your desktop", "bar": "the bar", "lock": "the lock screen", "terminal": "a terminal",
        "launcher": "the launcher (shows your apps)"}
SHOTS = ("desktop", "bar", "lock", "login", "terminal", "launcher")
THUMBS = CACHE / "bite-os/looks"
LOCK = SERP_STATE + "/lockscreen/layout.json"
IMAGES = {".png", ".jpg", ".jpeg", ".webp"}
VIDEOS = {".mp4", ".webm", ".mkv", ".mov"}
MAX_WALL = 150 * 1024 * 1024
MAX_JSON = 1024 * 1024

BAD_KEY = re.compile(r"command|exec|script|path|file|url|text|note|content|(?<!pa)city|latitude|longitude|location|"
                     r"mail|user(name)?$|token|key$|pass|secret|^ip$|__proto__", re.I)
COLOR = re.compile(r"^#[0-9a-fA-F]{3,8}$")
GOOD_KEY = re.compile(r"^[\w.-]{1,60}$")
GOOD_TEXT = re.compile("^[\\w #.,:+%()!?\u2022\u00b7\u2013\u2014\ue000-\uf8ff\U000f0000-\U000ffffd-]{0,120}$")


SITE = os.environ.get("BITE_SITE", "").rstrip("/")
LOCAL = bool(re.fullmatch(r"http://localhost:\d{2,5}", SITE))
SITE = SITE if LOCAL else "https://bite-os.github.io"
WANTED = THUMBS / "open"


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
    if isinstance(out.get("settings"), dict):
        out["settings"] = {k: allowed(k, v) for k, v in out["settings"].items()}
    if isinstance(raw.get("style"), dict):
        out["style"] = clean(raw["style"])
    t = raw.get("terminal")
    if isinstance(t, dict):
        out["terminal"] = {k: t[k] for k, (_, _, ok) in TERMINAL.items() if isinstance(t.get(k), str) and re.fullmatch(ok, t[k])}
    w = raw.get("windows")
    if isinstance(w, dict):
        out["windows"] = clean_windows(w)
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


def no_lists(v):
    return {k: no_lists(x) if isinstance(x, dict) else x for k, x in v.items() if not isinstance(x, list)}


def allowed(path, v):
    if path == "launcher" and isinstance(v, dict):
        v = no_lists(v)
    if not isinstance(v, dict):
        return v
    only_these = LOCK_KEYS.get(path)
    return {k: allowed(f"{path}.{k}", x) for k, x in v.items() if f"{path}.{k}" not in KEEP and (not only_these or k in only_these)}


def swap(path, old, new):
    if not isinstance(new, dict) or not isinstance(old, dict):
        return new
    out = dict(new)
    for k, v in old.items():
        p = f"{path}.{k}"
        top = path.split(".")[0]
        mine = p in KEEP or BAD_KEY.search(k) or top == "launcher" and isinstance(v, list) or path in LOCK_KEYS and k not in LOCK_KEYS[path]
        if k in out:
            out[k] = swap(p, v, out[k])
        elif mine or isinstance(v, dict) and any(BAD_KEY.search(x) or f"{p}.{x}" in KEEP for x in v):
            out[k] = v if mine else {x: y for x, y in v.items() if BAD_KEY.search(x) or f"{p}.{x}" in KEEP}
    return out


def clean_windows(w):
    out = {}
    for k, (_, top) in WINDOWS.items():
        v = w.get(k)
        v = v if isinstance(v, list) else [v]
        if len(v) in (1, 4) and all(isinstance(n, (int, float)) and 0 <= n <= top for n in v):
            out[k] = v if len(v) == 4 and k.startswith("gaps") else v[0]
    for k in ("border_active", "border_inactive"):
        if isinstance(w.get(k), str) and BORDER.fullmatch(w[k]):
            out[k] = w[k]
    return out


def parts_of(look, wall):
    settings, style = look.get("settings") or {}, look.get("style") or {}
    has = {SETTING_PART.get(k, "bar") for k in settings}
    if wall:
        has.add("wallpaper")
    if look.get("scheme") or look.get("colors"):
        has.add("colours")
    if look.get("widgets") or look.get("widget_options"):
        has.add("widgets")
    if look.get("lockscreen") or any(k in style for k in LOCK_STYLE):
        has.add("lock")
    if any(k not in LOCK_STYLE for k in style):
        has.add("effects")
    return [p for p in PARTS if p in has or look.get(p) and p in ("windows", "terminal")]


def read_terminal():
    try:
        lines = (HOME / FOOT).read_text().splitlines()
    except OSError:
        return {}
    found, section = {}, "main"
    for line in lines:
        line = line.strip()
        if line.startswith("[") and line.endswith("]"):
            section = line[1:-1]
        elif "=" in line and not line.startswith("#"):
            k, v = line.split("=", 1)
            found[section, k.strip()] = v.strip()
    return {n: found[s, k] for n, (s, k, _) in TERMINAL.items() if (s, k) in found}


def with_terminal(text, new):
    lines = text.splitlines()
    for name, value in new.items():
        want, key, _ = TERMINAL[name]
        section, at, end = "main", None, 0 if want == "main" else None
        for i, line in enumerate(lines):
            s = line.strip()
            if s.startswith("[") and s.endswith("]"):
                section = s[1:-1]
            if section == want:
                if s:
                    end = i + 1
                if s.split("=", 1)[0].strip() == key and "=" in s:
                    at = i
        if at is not None:
            lines[at] = f"{key}={value}"
        elif end is not None:
            lines.insert(end, f"{key}={value}")
        else:
            lines += ["", f"[{want}]", f"{key}={value}"]
    return "\n".join(lines) + "\n"


def option(name):
    try:
        o = json.loads(hypr("-j", "getoption", name))
    except (OSError, ValueError, subprocess.SubprocessError):
        return None
    return next((o[k] for k in ("css", "gradient", "custom", "int", "float", "bool") if k in o), None)


def read_windows(desktop):
    out = {}
    for k, (name, _) in WINDOWS.items():
        v = option(name)
        if isinstance(v, str):
            try:
                v = [int(n) for n in v.split()]
            except ValueError:
                continue
        out[k] = int(v) if isinstance(v, bool) else round(v, 3) if isinstance(v, float) else v
    if desktop == "caelestia":
        for k, name in (("border_active", "general:col.active_border"), ("border_inactive", "general:col.inactive_border")):
            v = option(name)
            if isinstance(v, str):
                out[k] = re.sub(r"\b([0-9a-f]{2})([0-9a-f]{6})\b", r"rgba(\2\1)", v)
    return out


def windows_text(w):
    lines = []
    for k, (name, _) in WINDOWS.items():
        if k in w:
            v = w[k]
            v = ", ".join(str(round(n)) for n in v) if isinstance(v, list) else v
            if name.endswith("enabled") or k == "dim":
                v = "true" if v else "false"
            lines.append(f"{name} = {v}")
    for k, name in (("border_active", "general:col.active_border"), ("border_inactive", "general:col.inactive_border")):
        if k in w:
            lines.append(f"{name} = {w[k]}")
    return "\n".join(lines) + "\n"


def write_windows(root, _):
    main_file = root / ".config/hypr/hyprland.conf"
    text = main_file.read_text()
    if "hypr/look.conf" not in text:
        main_file.write_text(text.rstrip("\n") + "\n\nsource = ~/.config/hypr/look.conf\n")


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
        with Image.open(src, formats=("JPEG", "PNG", "WEBP")) as im:
            fmt = im.format
            if fmt == "JPEG":
                turn = im.getexif().get(274, 1)
                if turn == 1:
                    im.save(dst, "JPEG", quality="keep", comment=b"", exif=b"", icc_profile=None)
                else:
                    from PIL import ImageOps
                    ImageOps.exif_transpose(im).save(dst, "JPEG", quality=95, exif=b"", comment=b"", icc_profile=None)
            elif fmt == "PNG":
                from PIL.PngImagePlugin import PngInfo
                im.info = {k: v for k, v in im.info.items() if k in ("transparency", "gamma", "srgb")}
                im.save(dst, "PNG", pnginfo=PngInfo())
            elif fmt == "WEBP":
                im.save(dst, "WEBP", quality=95, exif=b"", xmp=b"", icc_profile=None)
            else:
                return False
        return True
    except (OSError, ValueError):
        return False


def hypr(*args):
    env = dict(os.environ, PATH="/usr/lib/bite-os/compat:" + os.environ.get("PATH", "/usr/bin"))
    return subprocess.run(["hyprctl", *args], capture_output=True, text=True, timeout=5, env=env).stdout


def shrink(src, dst):
    from PIL import Image
    try:
        with Image.open(src, formats=("JPEG", "PNG", "WEBP")) as im:
            if im.width * im.height > 60_000_000:
                return False
            im = im.convert("RGB")
            im.thumbnail((1280, 1280))
            clean_copy = Image.new("RGB", im.size)
            clean_copy.paste(im)
            clean_copy.save(dst, "JPEG", quality=82)
        return True
    except (OSError, ValueError, SyntaxError, Image.DecompressionBombError):
        return False


def boxed(job, src, dst):
    src, dst = Path(src), Path(dst)
    with tempfile.TemporaryDirectory() as t:
        inside, made = "/in" + src.suffix.lower(), Path(t) / ("out" + dst.suffix.lower())
        cmd = ["bwrap", "--unshare-all", "--die-with-parent", "--new-session", "--clearenv", "--setenv", "PATH", "/usr/bin",
               "--setenv", "HOME", "/tmp", "--ro-bind", "/usr", "/usr", "--symlink", "usr/lib", "/lib", "--symlink", "usr/lib", "/lib64",
               "--symlink", "usr/bin", "/bin", "--proc", "/proc", "--dev", "/dev", "--tmpfs", "/tmp",
               "--ro-bind", os.path.realpath(__file__), "/look.py", "--ro-bind", str(src), inside, "--bind", t, "/out",
               "/usr/bin/python3", "-I", "/look.py", job, inside, "/out/" + made.name]
        limit = lambda: resource.setrlimit(resource.RLIMIT_FSIZE, (2 * MAX_WALL, 2 * MAX_WALL))
        try:
            ok = subprocess.run(cmd, capture_output=True, timeout=60, preexec_fn=limit).returncode == 0
        except (OSError, subprocess.SubprocessError):
            return False
        if not ok or made.is_symlink() or not made.is_file():
            return False
        shutil.copyfile(made, dst)
        return True


def picture_of(wall, dst):
    if Path(wall).suffix.lower() not in VIDEOS:
        return shrink(wall, dst)
    with tempfile.TemporaryDirectory() as t:
        for at in ("3", "0"):
            f = Path(t) / "frame.png"
            subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-ss", at, "-i", str(wall), "-frames:v", "1", str(f)],
                           capture_output=True, timeout=20)
            if f.is_file():
                return shrink(f, dst)
    return False


def serp_settings(action):
    subprocess.run(["quickshell", "-p", serp_qml(), "ipc", "call", "main", "embeddedSettings", action,
                    "BITE-OS:BiteShare"], capture_output=True, timeout=5)


def hex_color(v, fallback):
    v = str(v or "").lstrip("#")
    return tuple(int(v[i:i + 2], 16) for i in (0, 2, 4)) if re.fullmatch(r"[0-9a-fA-F]{6}", v) else fallback


def palette(desktop):
    if desktop == "caelestia":
        c = (read_json(STATE / "caelestia/scheme.json") or {}).get("colours") or {}
        names = ("surface", "onSurface", "primary", "secondary", "tertiary", "error", "primaryContainer")
    else:
        c = read_json(HOME / WHOLE["colors"]) or {}
        names = ("base", "text", "mauve", "blue", "green", "red", "surface2")
    spare = [(18, 18, 24), (230, 230, 236), (190, 160, 250), (130, 170, 250), (150, 220, 160), (240, 130, 150), (70, 70, 90)]
    return [hex_color(c.get(n), d) for n, d in zip(names, spare)]


def font(size, bold=True):
    from PIL import ImageFont
    for f in (f"JetBrainsMonoNerdFont-{'Bold' if bold else 'Regular'}.ttf", "DejaVuSans.ttf"):
        try:
            return ImageFont.truetype(f, size)
        except OSError:
            continue
    return ImageFont.load_default(size)


DEMO = r"""[ -x ~/.config/glitch/bin/term-colors ] && ~/.config/glitch/bin/term-colors seq
printf '\e[?25l\e[1;35m%s\e[0m\n\e[90m%s\e[0m\n\n' "$1" "$2 on BITE-OS"
printf '\e[1;34mdrwx\e[0m \e[34mmusic\e[0m\n\e[1;34mdrwx\e[0m \e[34mpictures\e[0m\n\e[32m-rwx\e[0m hack.sh\n\e[33m-rw-\e[0m notes.md\n\n'
for i in 0 1 2 3 4 5 6 7; do printf '\e[4%sm    ' $i; done; printf '\e[0m\n'
for i in 0 1 2 3 4 5 6 7; do printf '\e[10%sm    ' $i; done; printf '\e[0m\n\n\e[1;32m>\e[0m '
sleep 20"""


def shell_ipc(desktop, *args):
    cmd = ["quickshell", "-p", serp_qml()] if desktop == "serpantinum" else ["qs", "-c", "caelestia"]
    r = subprocess.run([*cmd, "ipc", "call", *args], capture_output=True, text=True, timeout=5)
    return r.returncode == 0 and "not found" not in (r.stdout + r.stderr).lower()


def launcher(desktop, action):
    if desktop == "serpantinum":
        return shell_ipc(desktop, "main", "handleCommand", action, "launcher", "")
    return shell_ipc(desktop, "drawers", "toggle", "launcher")


def grim(mon, path):
    subprocess.run(["grim", "-o", mon, str(path)], capture_output=True, timeout=10)
    return path.is_file()


def open_terminal(name, desktop, me, w, h):
    env = {k: v for k, v in os.environ.items() if k != "HL_INITIAL_WORKSPACE_TOKEN"}
    try:
        term = subprocess.Popen(["foot", "-a", "bite-look-demo", "-e", "bash", "-c", DEMO, "demo", name, desktop],
                                env=env, cwd=HOME, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    except OSError:
        return None
    for _ in range(20):
        time.sleep(0.1)
        if any(c["pid"] == term.pid for c in json.loads(hypr("-j", "clients"))):
            who = f"pid:{term.pid}"
            hypr("dispatch", "setfloating", who)
            hypr("dispatch", "resizewindowpixel", f"exact {round(w * .29)} {round(h * .44)},{who}")
            hypr("dispatch", "movewindowpixel", f"exact {round(me['x'] + w * .68)} {round(me['y'] + h * .47)},{who}")
            break
    return term


def take_shots(desktop, name, mon, want, folder):
    shots, term, moved, here = {}, None, False, None
    try:
        me = next(m for m in json.loads(hypr("-j", "monitors")) if m["name"] == mon)
        if me.get("specialWorkspace", {}).get("name") or any(c.get("pinned") for c in json.loads(hypr("-j", "clients"))):
            return shots
        used = {w["id"] for w in json.loads(hypr("-j", "workspaces"))}
        here = me["activeWorkspace"]["id"]
        free = next(n for n in range(1, 100) if n not in used)
        w, h = me["width"] / me["scale"], me["height"] / me["scale"]
        if me.get("transform", 0) % 2:
            w, h = h, w

        def alone():
            now = next(m for m in json.loads(hypr("-j", "monitors")) if m["name"] == mon)
            there = [c["pid"] for c in json.loads(hypr("-j", "clients")) if c["workspace"]["id"] == free]
            return now["activeWorkspace"]["id"] == free and all(term and p == term.pid for p in there)

        def shoot(key):
            f = folder / f"{key}.png"
            if alone() and grim(mon, f):
                if alone():
                    shots[key] = f
                else:
                    f.unlink()

        shell_ipc(desktop, "lookShot", "hush", "true")
        if desktop == "serpantinum":
            serp_settings("close")
        moved = True
        hypr("dispatch", "workspace", str(free))
        time.sleep(1.3)
        if {"desktop", "bar"} & set(want):
            shoot("desktop")
        if "launcher" in want and launcher(desktop, "open"):
            time.sleep(1.2)
            shoot("launcher")
            launcher(desktop, "close")
            time.sleep(0.6)
        if "lock" in want:
            for key in ("lock", "login") if desktop == "serpantinum" else ("lock",):
                if not shell_ipc(desktop, "lookShot", "pose", key):
                    break
                time.sleep(1.8)
                shoot(key)
            shell_ipc(desktop, "lookShot", "hide")
            time.sleep(0.3)
        if "terminal" in want:
            term = open_terminal(name, desktop, me, w, h)
            if term:
                time.sleep(1.1)
                shoot("terminal")
        if "bar" in want and "desktop" in shots:
            f = folder / "bar.png"
            if bar_picture(shots["desktop"], [round(n * me["scale"]) for n in me.get("reserved") or [0] * 4], f):
                shots["bar"] = f
        if "desktop" not in want:
            shots.pop("desktop", None)
    except (OSError, ValueError, KeyError, StopIteration, subprocess.SubprocessError):
        pass
    finally:
        if term:
            term.terminate()
        if moved:
            hypr("dispatch", "workspace", str(here))
        try:
            shell_ipc(desktop, "lookShot", "hush", "false")
        except (OSError, subprocess.SubprocessError):
            pass
    return shots


def bar_picture(desk, reserved, dst):
    from PIL import Image, ImageEnhance, ImageFilter
    size = max(reserved)
    if size < 16:
        return False
    side = reserved.index(size)
    with Image.open(desk) as im:
        im = im.convert("RGB")
    W, H = 1280, 720
    w, h = im.size
    out = ImageEnhance.Brightness(im.resize((W, H)).filter(ImageFilter.GaussianBlur(24))).enhance(0.5)
    tall = side in (0, 2)
    x, y = (w - size if side == 2 else 0), (h - size if side == 3 else 0)
    long = h if tall else w
    room = 620 if tall else 1200
    whole = im.crop((x, 0, x + size, h) if tall else (0, y, w, y + size))
    fit = (680 / h) if tall else (1240 / w)
    whole = whole.resize((round(whole.width * fit), round(whole.height * fit)), Image.LANCZOS)
    out.paste(whole, (70, 20) if tall else (20, 90))
    for i in range(3):
        a, b = long * i // 3, long * (i + 1) // 3
        piece = im.crop((x, a, x + size, b) if tall else (a, y, b, y + size))
        zoom = min(room / (b - a), 2.6)
        piece = piece.resize((round(piece.width * zoom), round(piece.height * zoom)), Image.LANCZOS)
        mid = (420 + i * 300, H / 2) if tall else (W / 2, H * .58 + (i - 1) * (piece.height + 44))
        out.paste(piece, (round(mid[0] - piece.width / 2), round(mid[1] - piece.height / 2)))
    out.save(dst)
    return True


def draw_lock(back, look, colors):
    import random
    from PIL import Image, ImageDraw, ImageEnhance, ImageFilter
    base, text, accent = colors[:3]
    W, H = back.size
    im = ImageEnhance.Brightness(back.filter(ImageFilter.GaussianBlur(14))).enhance(0.45)
    style = (look.get("style") or {}).get("lockStyle", "matrix")
    d = ImageDraw.Draw(im, "RGBA")
    if style in ("matrix", "dedsec"):
        rnd, f = random.Random(4), font(13, False)
        for x in range(0, W, 14):
            head, size = rnd.randrange(H), rnd.randrange(8, 26)
            for i in range(size):
                y = head - i * 16
                if y > -16:
                    d.text((x, y), rnd.choice("0123456789ABCDEF<>/#$+=*"), font=f, fill=(text if i == 0 else accent) + (int(190 * (1 - i / size)),))
    if look["desktop"] == "serpantinum":
        lay = look.get("lockscreen") or {}
        ref = lay.get("ref") if isinstance(lay.get("ref"), dict) else {}
        rw, rh = ref.get("w") or 1920, ref.get("h") or 1080
        items = [(i.get("itype"), i.get("ix"), i.get("iy"), i.get("iw"), i.get("ih"))
                 for i in lay.get("screen") or [] if isinstance(i, dict)] or [("clock", 750, 289, 420, 200)]
    else:
        rw, rh = 1920, 1080
        d.rounded_rectangle((W * .2, H * .15, W * .8, H * .85), 34, fill=base + (225,), outline=accent + (60,))
        items = [("clock", 750, 210, 420, 190), ("avatar", 850, 450, 220, 220), ("password", 760, 740, 400, 62)]
    fx, fy = W / rw, H / rh
    for kind, x, y, w, h in items:
        if not all(isinstance(n, (int, float)) and -5000 < n < 20000 for n in (x, y, w, h)) or w < 20 or h < 20:
            continue
        box = (x * fx, y * fy, (x + w) * fx, (y + h) * fy)
        mid = ((box[0] + box[2]) / 2, (box[1] + box[3]) / 2)
        tall = box[3] - box[1]
        if kind == "clock":
            size = min(int(tall * .55), int((box[2] - box[0]) / 3.1))
            d.text((mid[0], mid[1] - tall * .08), "13:37", font=font(max(12, size)), fill=text + (255,), anchor="mm")
            d.text((mid[0], mid[1] + tall * .34), "locked", font=font(max(10, size // 4), False), fill=accent + (255,), anchor="mm")
        elif kind in ("avatar", "fingerprint"):
            r = min(box[2] - box[0], tall) / 2
            d.ellipse((mid[0] - r, mid[1] - r, mid[0] + r, mid[1] + r), fill=accent + (60,), outline=accent + (255,), width=2)
            if kind == "avatar":
                d.ellipse((mid[0] - r * .3, mid[1] - r * .5, mid[0] + r * .3, mid[1] + r * .1), fill=accent + (255,))
                d.pieslice((mid[0] - r * .55, mid[1] + r * .18, mid[0] + r * .55, mid[1] + r * 1.1), 180, 360, fill=accent + (255,))
        elif kind == "password":
            d.rounded_rectangle(box, tall / 2, fill=base + (230,), outline=accent + (160,))
            for i in range(-3, 4):
                d.ellipse((mid[0] + i * 16 - 4, mid[1] - 4, mid[0] + i * 16 + 4, mid[1] + 4), fill=text + (255,))
        else:
            d.rounded_rectangle(box, 12, fill=base + (150,), outline=accent + (70,))
    return im


def mix(look, shots, wall, want, dst):
    from PIL import Image, ImageDraw, ImageOps
    W, H, lean = 1280, 720, 0.1
    colors = palette(look["desktop"])
    try:
        def load(p):
            with Image.open(p, formats=("JPEG", "PNG", "WEBP")) as im:
                return ImageOps.fit(im.convert("RGB"), (W, H))
        back = load(wall) if wall else Image.new("RGB", (W, H), colors[0])
        layers = []
        main_ones = [k for k in ("desktop", "lock", "terminal") if k in shots or k == "lock" and k in want]
        for key in ("desktop", "launcher", "lock", "terminal"):
            if key == "launcher" and len(main_ones) > 2:
                continue
            if key in shots:
                layers.append((key, load(shots[key])))
            elif key == "lock" and key in want:
                layers.append((key, draw_lock(back, look, colors)))
        if not layers:
            layers = [("bar", load(shots["bar"]))] if "bar" in shots else [("wall", back)]
        n = len(layers)
        out = layers[0][1].copy()
        edges = [(i / n + lean / 2, i / n - lean / 2) for i in range(1, n)] + [(1 + lean, 1 + lean)]
        if [k for k, _ in layers] == ["desktop", "lock", "terminal"]:
            edges[:2] = [(.42, .32), (.68, .58)]
        for i, (key, im) in enumerate(layers[1:]):
            (a, b), (c, d) = edges[i], edges[i + 1]
            mask = Image.new("L", (W * 2, H * 2), 0)
            ImageDraw.Draw(mask).polygon([(a * W * 2, 0), (c * W * 2, 0), (d * W * 2, H * 2), (b * W * 2, H * 2)], fill=255)
            off = 0
            if key in ("lock", "launcher"):
                off = round(((a + b + min(c, 1) + min(d, 1)) / 4 - .5) * W)
            out.paste(im, (off, 0), mask.resize((W, H)).crop((off, 0, off + W, H)))
        layer = Image.new("RGBA", (W * 2, H * 2))
        d = ImageDraw.Draw(layer)
        for top, bottom in edges[:-1]:
            d.line((top * W * 2, -4, bottom * W * 2, H * 2 + 4), fill=colors[2] + (255,), width=6)
        c = len(colors)
        x, y, step = 0.18 * W * 2 - c * 26, H * 2 - 116, 52
        d.rounded_rectangle((x - 14, y - 14, x + c * step + 6, y + 54), 34, fill=(0, 0, 0, 150))
        for i, color in enumerate(colors):
            d.ellipse((x + i * step, y, x + i * step + 40, y + 40), fill=color + (255,), outline=(255, 255, 255, 70), width=2)
        layer = layer.resize((W, H), Image.LANCZOS)
        out.paste(layer, (0, 0), layer)
        out.save(dst, "JPEG", quality=86)
        return True
    except (OSError, ValueError, SyntaxError, Image.DecompressionBombError):
        return False


def preview(file, z, wall):
    st = Path(file).stat()
    out = THUMBS / (hashlib.sha256(f"{file}\n{st.st_mtime_ns}\n{st.st_size}".encode()).hexdigest()[:24] + ".jpg")
    if out.is_file():
        return str(out)
    THUMBS.mkdir(parents=True, exist_ok=True)
    for old in THUMBS.glob("*.jpg"):
        if old.stat().st_mtime < time.time() - 30 * 86400:
            old.unlink(missing_ok=True)
    inside = next((i for i in z.infolist() if i.filename == "preview.jpg" and i.file_size <= 8 * 1024 * 1024), None)
    with tempfile.TemporaryDirectory() as t:
        for item in (inside, wall):
            if not item:
                continue
            f = Path(t) / ("item" + Path(item.filename).suffix)
            try:
                with z.open(item) as a, open(f, "wb") as b:
                    shutil.copyfileobj(a, b)
                if boxed("_shrink" if item is inside else "_picture", f, out):
                    return str(out)
            except (OSError, zipfile.BadZipFile, RuntimeError, subprocess.SubprocessError):
                continue
    return ""


def pictures(z, cover):
    out = {}
    for key in SHOTS if cover else ():
        to = Path(cover).with_name(f"{Path(cover).stem}-{key}.jpg")
        if not to.is_file():
            item = next((i for i in z.infolist() if i.filename == f"picture-{key}.jpg" and i.file_size <= 8 * 1024 * 1024), None)
            if not item:
                continue
            with tempfile.TemporaryDirectory() as t:
                f = Path(t) / "item.jpg"
                try:
                    f.write_bytes(z.read(item))
                except (OSError, zipfile.BadZipFile, RuntimeError):
                    continue
                if not boxed("_shrink", f, to):
                    continue
        out[key] = str(to)
    return out


def safe_url(url):
    if LOCAL and url.startswith(SITE + "/"):
        return url
    u = urlsplit(url)
    if u.scheme != "https" or not u.hostname or u.username or u.port not in (None, 443):
        raise Problem("Only normal https:// links work.")
    try:
        found = {i[4][0] for i in socket.getaddrinfo(u.hostname, 443, type=socket.SOCK_STREAM)}
    except (OSError, UnicodeError):
        raise Problem("Can't find that site. Is the link right, and are you online?")
    if not found or not all(ipaddress.ip_address(a.split("%")[0]).is_global for a in found):
        raise Problem("That link points inside a private network, so it's blocked.")
    return url


def fetch(url, dst, most=MAX_WALL + 20 * 1024 * 1024):
    import http.client
    import urllib.error
    import urllib.request

    class Careful(urllib.request.HTTPRedirectHandler):
        def redirect_request(self, req, fp, code, msg, headers, new):
            return super().redirect_request(req, fp, code, msg, headers, safe_url(urljoin(req.full_url, new)))

    def connect(address, *a, **k):
        for wait in (1, 2, 0):
            try:
                sock = socket.create_connection(address, *a, **k)
                break
            except OSError:
                if not wait:
                    raise
                time.sleep(wait)
        if not ipaddress.ip_address(sock.getpeername()[0].split("%")[0]).is_global:
            sock.close()
            raise Problem("That link points inside a private network, so it's blocked.")
        return sock

    class Direct(http.client.HTTPSConnection):
        def __init__(self, *a, **k):
            super().__init__(*a, **k)
            self._create_connection = connect

    class Secure(urllib.request.HTTPSHandler):
        def https_open(self, req):
            return self.do_open(Direct, req)

    if re.match(r"https://github\.com/[^/]+/[^/]+/blob/", url):
        url = url.split("?")[0].replace("/blob/", "/raw/", 1)
    req = urllib.request.Request(safe_url(url), headers={"User-Agent": "bite-os"})
    end, size = time.time() + 300, 0
    try:
        with urllib.request.build_opener(urllib.request.ProxyHandler({}), Careful, Secure).open(req, timeout=20) as a, open(dst, "wb") as b:
            while chunk := a.read(256 * 1024):
                size += len(chunk)
                if size > most:
                    raise Problem("That file is too big to be a look.")
                if time.time() > end:
                    raise Problem("That took too long, try again later.")
                b.write(chunk)
    except urllib.error.HTTPError as e:
        raise Problem(f"The site said no ({e.code}). The link may be old.")
    except (OSError, ValueError):
        raise Problem("The download didn't work. Check the link and try again.")


def api_of(data):
    api = data.get("api") if isinstance(data, dict) else ""
    if LOCAL:
        return SITE + "/api"
    return api.rstrip("/") if isinstance(api, str) and re.fullmatch(r"https://[a-z0-9.-]+(/[a-z0-9/-]*)?", api) else ""


def read_online(url):
    with tempfile.TemporaryDirectory() as t:
        f = Path(t) / "list.json"
        fetch(url, f, 2 * MAX_JSON)
        data = read_json(f)
    if not isinstance(data, dict):
        raise Problem("The BITE-OS site sent something odd, try again later.")
    return data


def catalogue():
    home = read_online(SITE + "/looks/index.json")
    api, out = api_of(home), []
    lists = [(home.get("looks"), SITE + "/looks/{}.bitelook", SITE + "/looks/{}/preview.webp")]
    if api:
        try:
            lists.insert(0, (read_online(api + "/v1/looks").get("looks"), api + "/v1/looks/{}/file", api + "/v1/looks/{}/pic/preview"))
        except Problem:
            pass
    for looks, file, shot in lists:
        for k in looks if isinstance(looks, list) else []:
            if isinstance(k, dict) and re.fullmatch(r"[a-z0-9]{6,32}", str(k.get("id"))) and k.get("desktop") in SETTINGS:
                word = lambda v: re.sub(r"[^\w .,!+&'()-]", "", str(v or ""))[:40].strip()
                out.append({"id": k["id"], "desktop": k["desktop"], "name": word(k.get("name")) or k["id"],
                            "author": word(k.get("author")) or "someone", "file": file.format(k["id"]), "shot": shot.format(k["id"])})
    return out, api


def online(desktop):
    folder = THUMBS / "online"
    folder.mkdir(parents=True, exist_ok=True)
    for k in [k for k in catalogue()[0] if k["desktop"] == desktop][:30]:
        pic = folder / (k["id"] + ".jpg")
        if not pic.is_file():
            with tempfile.TemporaryDirectory() as t:
                f = Path(t) / "pic.webp"
                try:
                    fetch(k["shot"], f, 8 * 1024 * 1024)
                    boxed("_shrink", f, pic)
                except Problem:
                    pass
        print("\t".join([k["id"], k["name"], k["author"], str(pic) if pic.is_file() else ""]), flush=True)


def follow(url):
    m = re.fullmatch(r"bite-os://look/([a-z0-9]{6,32})/?", url) or re.fullmatch(re.escape(SITE) + r"/look\.html\?id=([a-z0-9]{6,32})", url)
    if not m:
        if url.startswith("bite-os:"):
            raise Problem("That link isn't a look.")
        return url
    looks, api = catalogue()
    hit = next((k["file"] for k in looks if k["id"] == m[1]), None)
    if not hit and not api:
        raise Problem("That look isn't on the site anymore.")
    return hit or f"{api}/v1/looks/{m[1]}/file"


def open_link(url, folder):
    if not url.startswith("bite-os://look/"):
        raise Problem("That link isn't a look.")
    desktop = active()
    out, look = get(url, folder)
    if look["desktop"] != desktop:
        return
    THUMBS.mkdir(parents=True, exist_ok=True)
    WANTED.write_text(str(out))
    if desktop == "serpantinum":
        serp_settings("open")
    else:
        shell_ipc(desktop, "nexus", "share")


def get(url, folder):
    with tempfile.TemporaryDirectory() as t:
        t = Path(t)
        raw = t / "raw.zip"
        fetch(follow(url.strip()), raw)
        with open(raw, "rb") as f:
            if f.read(200).lstrip().startswith(b"<"):
                raise Problem("That link opens a web page, not the file. Use the direct download link.")
        z, look, wall = open_look(raw)
        keep = []
        items = [(wall, "_strip")] if wall else []
        items += [(i, "_shrink") for i in z.infolist() if i.file_size <= 8 * 1024 * 1024
                  and i.filename in {"preview.jpg", *(f"picture-{k}.jpg" for k in SHOTS)}]
        for item, job in items[:10]:
            dirty, fine = t / ("dirty" + Path(item.filename).suffix), t / item.filename
            try:
                with z.open(item) as a, open(dirty, "wb") as b:
                    shutil.copyfileobj(a, b)
            except (OSError, zipfile.BadZipFile, RuntimeError):
                continue
            if boxed(job, dirty, fine) and fine not in keep:
                keep.append(fine)
        folder.mkdir(parents=True, exist_ok=True)
        out, n = folder / (look["name"] + ".bitelook"), 2
        while out.exists():
            out, n = folder / f"{look['name']}-{n}.bitelook", n + 1
        with zipfile.ZipFile(out, "x", zipfile.ZIP_DEFLATED) as new:
            new.writestr("look.json", json.dumps(look, indent=2, ensure_ascii=False))
            for f in keep:
                new.write(f, f.name, zipfile.ZIP_STORED)
    where = "" if look["desktop"] == active() else f". It's for {look['desktop']}, switch there to see it"
    print(f"Got {look['name']}{where}")
    return out, look


def remove(file, folder):
    p = Path(file)
    if p.suffix != ".bitelook" or p.is_symlink() or not p.is_file() or p.resolve().parent != Path(folder).resolve():
        raise Problem("That's not a look in your downloads folder.")
    if subprocess.run(["gio", "trash", str(p)], capture_output=True).returncode:
        bin_ = Path(os.environ.get("XDG_DATA_HOME") or HOME / ".local/share") / "Trash"
        name, n = p.name, 2
        while (bin_ / "files" / name).exists() or (bin_ / "info" / (name + ".trashinfo")).exists():
            name, n = f"{p.stem}-{n}{p.suffix}", n + 1
        try:
            for d in ("files", "info"):
                (bin_ / d).mkdir(parents=True, exist_ok=True)
            (bin_ / "info" / (name + ".trashinfo")).write_text(
                f"[Trash Info]\nPath={quote(str(p))}\nDeletionDate={time.strftime('%Y-%m-%dT%H:%M:%S')}\n")
            shutil.move(str(p), str(bin_ / "files" / name))
        except OSError:
            raise Problem("Couldn't move it to the trash.")
    print("Moved to the trash.")


def share(name, folder, want=("desktop", "bar", "lock", "terminal")):
    desktop = active()
    mon, screen = monitor()
    path, _ = SETTINGS[desktop]
    from_settings = desktop == "serpantinum" and not sys.stdin.isatty()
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
        look["style"] = {"glitch": "subtle", "lockStyle": "matrix", "unlockFx": "unzip", "holdPower": True,
                         **(read_json(HOME / STYLE[desktop]) or {})}
    look["terminal"] = read_terminal()
    look["windows"] = read_windows(desktop)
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
        shot = Path(t) / "preview.jpg"
        back = Path(t) / "back.jpg"
        shots = take_shots(desktop, look["name"], mon, want, Path(t)) if mon and want else {}
        seen = mix(look, shots, back if put and picture_of(put, back) else None, want, shot)
        with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
            z.writestr("look.json", json.dumps(look, indent=2, ensure_ascii=False))
            if put:
                z.write(put, put.name, zipfile.ZIP_STORED)
            if seen:
                z.write(shot, shot.name, zipfile.ZIP_STORED)
            for key, f in shots.items():
                small = f.with_suffix(".jpg")
                if shrink(f, small):
                    z.write(small, f"picture-{key}.jpg", zipfile.ZIP_STORED)
    if from_settings:
        serp_settings("open")
    print(f"\nSaved: {out}  ({max(1, out.stat().st_size // 1024)} KB)")
    print("Inside: " + ", ".join(describe(parts_of(look, put is not None))))
    if not put:
        print("The wallpaper couldn't be added, so it's not in the file.")
    print("Not inside: your clipboard, notes, location, keybinds, scripts and file names.")
    if shots:
        print("Pictures of: " + ", ".join(shots) + ". Your open windows are never in them, but look through them before you send it.")
    print("If your wallpaper is a personal photo, remember you're sharing it too.")


def describe(parts):
    return [PARTS[p] for p in parts] or ["nothing yet"]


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


def undo_file(desktop):
    return LOOKS / f"undo-{desktop}.json"


def mine(desktop, part, mon):
    settings = read_json(HOME / SETTINGS[desktop][0], {}) or {}
    style = read_json(HOME / STYLE[desktop], {}) or {}
    out = {"settings": {k: settings.get(k) for k in SETTINGS[desktop][1] if SETTING_PART.get(k, "bar") == part}}
    if part in ("lock", "effects"):
        out["style"] = {k: v for k, v in style.items() if (k in LOCK_STYLE) == (part == "lock")}
    if part == "wallpaper":
        wall = current_wallpaper(desktop, mon)
        out["wallpaper"] = str(wall) if wall else ""
    if part == "terminal":
        out["foot"] = (HOME / FOOT).read_text() if (HOME / FOOT).is_file() else ""
    if part == "windows":
        out["windows"] = (HOME / WINDOWS_FILE).read_text() if (HOME / WINDOWS_FILE).is_file() else ""
    if part == "colours" and desktop == "caelestia":
        out["scheme"] = clean_look({"bite_look": 1, "desktop": desktop, "scheme": read_json(STATE / "caelestia/scheme.json")}).get("scheme")
    if desktop == "serpantinum":
        if part == "widgets":
            out["widgets"] = read_json(HOME / SERP_STATE / "widgets" / mon / "layout.json", []) if mon else None
            out["widget_options"] = read_json(HOME / WHOLE["widget_options"])
        if part == "lock":
            out["lockscreen"] = read_json(HOME / LOCK)
    return out


def replace_file(path, text):
    path.parent.mkdir(parents=True, exist_ok=True)
    tmp = path.with_name(path.name + ".new")
    tmp.write_text(text)
    if path.is_file():
        shutil.copymode(path, tmp)
    os.replace(tmp, path.resolve() if path.is_symlink() else path)


def put(desktop, parts, mon):
    settings, send = {}, {"monitor": mon or ""}
    for p in parts.values():
        settings.update(p.get("settings") or {})
    if desktop == "serpantinum":
        for p in parts.values():
            send.update({k: p[k] for k in ("widgets", "lockscreen", "wallpaper") if p.get(k) is not None and p.get(k) != ""})
        send["settings"] = settings
        job = LOOKS / "put-on.json"
        write_json(job, send)
        if not shell_ipc(desktop, "lookShot", "apply", str(job)):
            raise Problem("Your desktop is still running from before the update. Log out and back in, then try again. Nothing was changed.")
    elif settings:
        file = HOME / SETTINGS[desktop][0]
        now = read_json(file)
        if now is None and file.is_file():
            raise Problem("Your settings file has a mistake in it, so nothing was changed.")
        now = {**(now or {}), **settings}
        replace_file(file, json.dumps({k: v for k, v in now.items() if v is not None}, indent=2, ensure_ascii=False))
    for part in ("lock", "effects"):
        if part in parts:
            now = read_json(HOME / STYLE[desktop], {}) or {}
            now = {k: v for k, v in now.items() if (k in LOCK_STYLE) != (part == "lock")}
            replace_file(HOME / STYLE[desktop], json.dumps({**now, **parts[part]["style"]}, indent=2))
    options = parts.get("widgets", {}).get("widget_options")
    if options:
        replace_file(HOME / WHOLE["widget_options"], json.dumps(options, indent=2))
    if parts.get("terminal", {}).get("foot"):
        replace_file(HOME / FOOT, parts["terminal"]["foot"])
    if "windows" in parts:
        (HOME / WINDOWS_FILE).write_text(parts["windows"]["windows"])
        write_windows(HOME, None)
        hypr("reload", "config-only")
    if desktop == "caelestia":
        wall, scheme = parts.get("wallpaper", {}).get("wallpaper"), parts.get("colours", {}).get("scheme")
        if wall and Path(wall).is_file():
            set_wallpaper(desktop, wall)
        if scheme:
            set_scheme(scheme)


def try_look(file, keep=None):
    z, look, wall = open_look(file)
    desktop = look["desktop"]
    if active() != desktop:
        raise Problem(f"This look is for {desktop}. Switch to {desktop} first (SUPER+ESC), then try it. Nothing was changed.")
    has = parts_of(look, wall is not None)
    if keep is not None and (not keep or not set(keep) <= set(PARTS)):
        raise Problem("Pick at least one thing to change.")
    picked = [p for p in has if keep is None or p in keep]
    if not picked:
        raise Problem("There's nothing in this look to put on.")
    mon, screen = monitor()
    old = {p: mine(desktop, p, mon) for p in picked}
    new = {}
    for p in picked:
        now, part = old[p], {}
        part["settings"] = {k: swap(k, now["settings"].get(k), look["settings"][k]) for k in now["settings"] if k in (look.get("settings") or {})}
        if "style" in now:
            got = {k: v for k, v in (look.get("style") or {}).items() if (k in LOCK_STYLE) == (p == "lock")}
            part["style"] = {**now["style"], **got}
        new[p] = part
    if "wallpaper" in new:
        with tempfile.TemporaryDirectory() as t:
            ext = Path(wall.filename).suffix
            raw, clean_one = Path(t) / ("raw" + ext), Path(t) / ("clean" + ext)
            with z.open(wall) as a, open(raw, "wb") as b:
                shutil.copyfileobj(a, b)
            if not boxed("_strip", raw, clean_one):
                raise Problem("The wallpaper in this look is damaged, so nothing was changed.")
            with open(clean_one, "rb") as f:
                mark = hashlib.file_digest(f, "sha256").hexdigest()[:8]
            picture = LOOKS / "wallpapers" / f"{look['name']}-{mark}{ext}"
            picture.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(clean_one, picture)
        new["wallpaper"]["wallpaper"] = str(picture)
    if "colours" in new:
        if look.get("scheme"):
            new["colours"]["scheme"] = look["scheme"]
        theme = new["colours"]["settings"].get("theme")
        if isinstance(theme, dict) and theme.get("matugen") and "wallpaper" not in new and look.get("colors"):
            theme["matugen"] = False
            theme["colors"] = {**(theme.get("colors") or {}), **{k: v for k, v in look["colors"].items() if isinstance(v, str) and COLOR.match(v)}}
    if "widgets" in new and desktop == "serpantinum":
        if "widgets" in look:
            new["widgets"]["widgets"] = scale_widgets(look["widgets"], look.get("screen"), screen)
        if look.get("widget_options"):
            new["widgets"]["widget_options"] = merge(old["widgets"]["widget_options"] or {}, look["widget_options"])
    if "lock" in new and look.get("lockscreen"):
        new["lock"]["lockscreen"] = look["lockscreen"]
    if "terminal" in new:
        new["terminal"]["foot"] = with_terminal(old["terminal"]["foot"], look["terminal"])
    if "windows" in new:
        new["windows"]["windows"] = windows_text(look["windows"])
    saved = read_json(undo_file(desktop), {}) or {}
    write_json(undo_file(desktop), {**old, **saved})
    try:
        put(desktop, new, mon)
    except Problem:
        if saved:
            write_json(undo_file(desktop), saved)
        else:
            undo_file(desktop).unlink(missing_ok=True)
        raise
    print("It's on. Don't like it? Pick 'Undo', or run: rice undo-look")


def can_undo(desktop):
    return undo_file(desktop).is_file() or (read_json(LOOKS / "before.json") or {}).get("desktop") == desktop


def undo():
    desktop = active()
    saved = read_json(undo_file(desktop))
    if saved:
        put(desktop, saved, monitor()[0])
        undo_file(desktop).unlink()
        print("Done, it's how it was before.")
        return
    b = read_json(LOOKS / "before.json")
    if not b or not (LOOKS / "before/manifest.txt").is_file():
        raise Problem("There's no look to undo.")
    if active() != b["desktop"]:
        raise Problem(f"You tried that look on {b['desktop']}. Switch there first (SUPER+ESC), then undo it.")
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
    if cmd == "share" and len(args) in (2, 3):
        want = [p for p in PICS if p in args[2].split(",")] if len(args) == 3 else ("desktop", "bar", "lock", "terminal")
        share(args[0], Path(args[1]), want)
    elif cmd == "pics":
        for k, v in PICS.items():
            print(f"{k}\t{v}")
    elif cmd == "info" and len(args) == 1:
        _, look, wall = open_look(args[0])
        print(f"{look['name']}, a look for {look['desktop']}")
        print("Has: " + ", ".join(describe(parts_of(look, wall is not None))))
    elif cmd == "list" and len(args) == 1:
        files = sorted(Path(args[0]).glob("*.bitelook"), key=lambda p: p.stat().st_mtime, reverse=True)[:30]
        desktop, other = active(), 0
        for f in files:
            try:
                z, look, wall = open_look(f)
                if look["desktop"] != desktop:
                    other += 1
                    continue
                shot = preview(f, z, wall)
                shots = pictures(z, shot)
                parts = parts_of(look, wall is not None)
            except (Problem, OSError):
                continue
            print("\t".join([str(f), look["name"], look["desktop"], ", ".join(describe(parts)), shot, ",".join(parts), json.dumps(shots)]))
        print("UNDO\t" + ("1" if can_undo(desktop) else "0"))
        print(f"OTHER\t{other}")
        if WANTED.is_file() and time.time() - WANTED.stat().st_mtime < 30:
            print("OPEN\t" + WANTED.read_text().strip())
    elif cmd == "parts" and len(args) == 1:
        _, look, wall = open_look(args[0])
        for p in parts_of(look, wall is not None):
            print(f"{p}\t{PARTS[p]}")
    elif cmd == "try" and len(args) in (1, 2):
        try_look(args[0], [p for p in args[1].split(",") if p] if len(args) == 2 else None)
    elif cmd == "remove" and len(args) == 2:
        remove(args[0], args[1])
    elif cmd == "undo":
        undo()
    elif cmd == "keep":
        undo_file(active()).unlink(missing_ok=True)
        if can_undo(active()):
            (LOOKS / "before.json").unlink(missing_ok=True)
    elif cmd == "can-undo":
        sys.exit(0 if can_undo(active()) else 1)
    elif cmd == "online" and not args:
        online(active())
    elif cmd == "open" and len(args) == 2:
        open_link(args[0], Path(args[1]))
    elif cmd == "get" and len(args) == 2:
        get(args[0], Path(args[1]))
    elif cmd in ("_shrink", "_picture", "_strip") and len(args) == 2:
        job = {"_shrink": shrink, "_picture": picture_of, "_strip": strip_wallpaper}[cmd]
        sys.exit(0 if job(Path(args[0]), Path(args[1])) else 1)
    else:
        raise Problem("usage: look.py share <name> <folder> [pictures] | pics | info <file> | parts <file> | try <file> [parts] | remove <file> <folder> | get <link> <folder> | undo | keep")


try:
    main()
except Problem as e:
    print(e, file=sys.stderr)
    sys.exit(1)
except subprocess.CalledProcessError:
    print("Couldn't copy your desktop (is the disk full?). Nothing was changed.", file=sys.stderr)
    sys.exit(1)
