#!/bin/bash
# Player workstation: turns each character's Cubeventory save into plain text
# (the same lists the character notes show) and sends those text files, and
# only those, up to main. The DM's machine has no Cubeventory, so its
# character notes show this text instead.
# Run after Save As in Cubeventory. Double-click "Send inventory to DM.desktop".
# Pass --no-send to just write the text files without committing anything.
cd "$(dirname "$0")" || exit 1

VIEW="views/cubeventory/view-cubventory.js"
OUT_DIR="views/cubeventory/snapshots"

finish() {
    echo
    read -rp "Press Enter to close this window."
    exit "$1"
}

# Same save locations the inventory view uses, read from the view itself.
SAVES_DIR=${CUBE_SAVES_DIR:-$(sed -n 's/^const SAVES_DIR = "\(.*\)";.*/\1/p' "$VIEW")}
SERVER_URL=${CUBE_SERVER_URL:-$(sed -n 's/^const SERVER_URL = "\(.*\)";.*/\1/p' "$VIEW")}

PY=${PYTHON:-$(command -v python3 || command -v python)}
if [ -z "$PY" ]; then
    echo "Python 3 isn't installed here, so the inventories can't be read."
    echo "Take a photo of this window and send it to the DM."
    finish 1
fi

echo "Reading Cubeventory saves..."
echo
mkdir -p "$OUT_DIR"
"$PY" - "$SAVES_DIR" "$SERVER_URL" "$OUT_DIR" <<'PYEOF'
import email.utils, json, os, re, sys, time
import urllib.parse, urllib.request
from pathlib import Path

saves_dir, server, out_dir = sys.argv[1:4]

def norm(s):
    return re.sub(r"\s+", " ", s).strip()

# Characters, from the dv.view calls in the character notes (the view falls
# back to the note's file name when no character is given).
CALL = re.compile(
    r"""dv\.view\(\s*["']views/cubeventory/view-cubventory["']"""
    r"""(?:\s*,\s*\{[^}]*?character\s*:\s*["']([^"']+)["'])?""")

names = []
for note in sorted(Path("characters").glob("*.md")):
    for m in CALL.finditer(note.read_text(encoding="utf-8")):
        name = norm(m.group(1) or note.stem)
        if name not in names:
            names.append(name)

def load_save(name):
    want = (name + " cubeventory.json").lower()
    # 1) the app's saves folder (case/spacing-insensitive, like the view)
    try:
        for entry in os.listdir(saves_dir):
            if norm(entry).lower() == want:
                path = os.path.join(saves_dir, entry)
                with open(path, encoding="utf-8") as f:
                    return f.read(), os.path.getmtime(path)
    except OSError:
        pass
    # 2) the running Cubeventory server
    candidates = [name + " cubeventory.json"]
    try:
        with urllib.request.urlopen(server + "/saves/", timeout=3) as r:
            listing = r.read().decode("utf-8", "replace")
        for href in re.findall(r'href="([^"]+)"', listing):
            href = urllib.parse.unquote(href)
            if norm(href).lower() == want and href not in candidates:
                candidates.append(href)
    except Exception:
        pass
    for c in candidates:
        try:
            with urllib.request.urlopen(
                    server + "/saves/" + urllib.parse.quote(c, safe=""), timeout=3) as r:
                modified = r.headers.get("Last-Modified")
                mtime = email.utils.parsedate_to_datetime(modified).timestamp() if modified else None
                return r.read().decode("utf-8"), mtime
        except Exception:
            continue
    return None, None

def simplified(items, mark_magic=False):
    counts = {}
    for item in items:
        a = item["attrs"]
        alt = a.get("altName")
        name = str(alt if alt not in (None, "") else a["itemName"])
        if mark_magic and a.get("magicItem") is True:
            name += " ✨"
        counts[name] = counts.get(name, 0) + 1
    ordered = sorted(counts.items(), key=lambda kv: (kv[0].casefold(), kv[0]))
    return [n + (" ×%d" % c if c > 1 else "") for n, c in ordered]

def render(raw, mtime):
    save = json.loads(raw)
    layer = save["items"]
    if isinstance(layer, str):
        layer = json.loads(layer)
    items = [c for c in (layer.get("children") or [])
             if isinstance(c.get("attrs"), dict) and "itemName" in c["attrs"]]
    equipped = [i for i in items if i["attrs"].get("equipped") is True]
    stored = [i for i in items if i["attrs"].get("equipped") is not True]
    magic = [i for i in stored if i["attrs"].get("magicItem") is True]
    ordinary = [i for i in stored if i["attrs"].get("magicItem") is not True]

    out = []
    if mtime:
        out.append("*From the Cubeventory save of %s on the player workstation.*"
                   % time.strftime("%Y-%m-%d %H:%M", time.localtime(mtime)))
        out.append("")
    for title, lst, mark in (("🛡️ Equipped Items", equipped, True),
                             ("✨ Magic Items", magic, False),
                             ("Ordinary Items", ordinary, False)):
        out.append("## " + title)
        out.append("")
        lines = simplified(lst, mark)
        out.extend("- " + l for l in lines) if lines else out.append("*none*")
        out.append("")
    return "\n".join(out)

missing = 0
for name in names:
    raw, mtime = load_save(name)
    if raw is None:
        print("  %s: no save found (left as it was)" % name)
        missing += 1
        continue
    try:
        text = render(raw, mtime)
    except Exception as e:
        print("  %s: couldn't read the save (%s)" % (name, e))
        missing += 1
        continue
    path = Path(out_dir) / (name + " inventory.md")
    old = path.read_text(encoding="utf-8") if path.exists() else None
    if old == text:
        print("  %s: unchanged" % name)
    else:
        path.write_text(text, encoding="utf-8", newline="\n")
        print("  %s: updated" % name)

if not names:
    print("  No character notes use the inventory view.")
if missing:
    print()
    print("Saves are looked for in %s, then at %s." % (saves_dir, server))
    print("Is Cubeventory running, and did you use Save As?")
PYEOF
[ $? -eq 0 ] || { echo; echo "Something went wrong. Take a photo of this window and send it to the DM."; finish 1; }

[ "$1" = "--no-send" ] && finish 0

echo
git add -- "$OUT_DIR"
if git diff --cached --quiet -- "$OUT_DIR"; then
    echo "No inventory has changed since the last send. Nothing to do."
    finish 0
fi

echo "Sending to the DM..."
git commit -q -m "Inventories from the player workstation" -- "$OUT_DIR" && \
git pull --rebase --autostash origin main && \
git push origin HEAD:main
if [ $? -eq 0 ]; then
    echo; echo "Sent."
    finish 0
else
    echo; echo "Something went wrong. Take a photo of this window and send it to the DM."
    finish 1
fi
