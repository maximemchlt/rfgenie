"""Reads the settings of Burn My Windows (its schema, its pages, its presets) into bmw/effects.json, and its French texts into bmw/fr.json.
Run by hand when they change: python -I tools/import.py <a checkout of Burn-My-Windows> bmw"""

import ast, json, re, sys
import xml.etree.ElementTree as ET
from pathlib import Path

sys.stdout.reconfigure(encoding="utf8")
src, out = Path(sys.argv[1]), Path(sys.argv[2])
read = lambda p: (src / p).read_text(encoding="utf8")

# French, and what its translation lacks
french, entry = {}, None
for block in read("po/fr.po").split("\n\n"):
    if "#, fuzzy" in block or "\n#~" in block or block.startswith("#~"):
        continue
    part = {k: "".join(ast.literal_eval(s) for s in re.findall(r'"(?:[^"\\]|\\.)*"', v))
            for k, v in re.findall(r'^(msgid|msgstr) ((?:"(?:[^"\\]|\\.)*"\s*)+)', block, re.M)}
    if part.get("msgid") and part.get("msgstr"):
        french[part["msgid"]] = part["msgstr"]
extra = out / "fr-extra.json"
if extra.exists():
    french |= json.loads(extra.read_text(encoding="utf8"))
missing, used = set(), {}
def said(text):
    text = " ".join(text.split())
    if text not in french:
        missing.add(text)
    used[text] = french.get(text, text)
    return text

schema = {}
for key in ET.fromstring(read("schemas/org.gnome.shell.extensions.burn-my-windows-profile.gschema.xml")).iter("key"):
    default = key.find("default").text.strip()
    schema[key.get("name")] = {"b": lambda d: d == "true", "s": lambda d: d.strip("\"'"), "i": int, "d": float}[key.get("type")](default)

def prop(node, name):
    return next((p for p in node.findall("property") if p.get("name") == name), None)
def text(node, name):
    p = prop(node, name)
    return said(p.text) if p is not None and p.text else ""

def row(node, page):
    r = {"title": text(node, "title")}
    if text(node, "subtitle"):
        r["subtitle"] = text(node, "subtitle")
    if node.get("class") == "AdwComboRow":
        return r | {"kind": "list", "key": node.get("id"), "items": [said(i.text) for i in node.iter("item")]}
    found = {o.get("class"): o for o in node.iter("object")}
    if "BurnMyWindowsSlider" in found:
        named = prop(found["BurnMyWindowsSlider"], "adjustment").text.strip()
        a = found["GtkAdjustment"] if "GtkAdjustment" in found else next(o for o in page.iter("object") if o.get("id") == named)
        digits = prop(found["BurnMyWindowsSlider"], "digits")
        return r | {"kind": "slider", "key": a.get("id"), "min": float(prop(a, "lower").text), "max": float(prop(a, "upper").text), "digits": int(digits.text)}
    if "GtkSwitch" in found:
        return r | {"kind": "switch", "key": found["GtkSwitch"].get("id")}
    if "GtkColorButton" in found:
        return r | {"kind": "colors", "keys": [o.get("id") for o in node.iter("object") if o.get("class") == "GtkColorButton"]}
    if "GtkMenuButton" in found:
        return r | {"kind": "presets", "label": text(found["GtkMenuButton"], "label")}
    raise SystemExit("a new kind of row: " + ET.tostring(node, "unicode"))

def presets(js, keys):
    result = []
    block = re.search(r"const presets = \[(.*?)\n\s*\];", js, re.S)
    for item in re.findall(r"\{(.*?)\}", block.group(1), re.S):
        name = said(re.search(r"name:\s*_\('(.*?)'\)", item, re.S).group(1))
        values = {}
        for field, value in re.findall(r"(\w+):\s*('[^']*'|-?[\d.]+)", item):
            if field in keys:
                v = ast.literal_eval(value)
                values[keys[field]] = float(v) if isinstance(schema[keys[field]], float) else v
        result.append({"name": name, "values": values})
    return result

effects = []
for name in re.search(r"this\._ALL_EFFECTS = \[(.*?)\];", read("prefs.js"), re.S).group(1).replace("\n", " ").split(","):
    if not name.strip():
        continue
    js = re.sub(r"^\s*//.*$", "", read(f"src/effects/{name.strip()}.js"), flags=re.M)
    nick = re.search(r"getNick\(\) \{\s*return '(.*?)'", js).group(1)
    label = said(re.search(r"getLabel\(\) \{\s*return _\('(.*?)'\)", js).group(1))
    page = ET.fromstring(read(f"resources/ui/adw/{nick}.ui"))
    rows = [row(c.find("object"), page) for c in page.find(f"object[@id='{nick}-prefs']").findall("child")]
    # which setting goes to which input, where it goes there as it is
    inputs = {}
    for uniform, key in re.findall(r"_(u\w+),\s*\d,\s*(?:\[\s*|utils\.parseColor\()\s*settings\.get_\w+\('([\w-]+)'\)", js):
        inputs[uniform] = key
    if nick == "fire":
        inputs |= {f"uGradient{i}": f"fire-color-{i}" for i in range(1, 6)}
        keys = {"scale": "fire-scale", "speed": "fire-movement-speed"} | {f"color{i}": f"fire-color-{i}" for i in range(1, 6)}
    if nick == "wisps":
        inputs |= {f"uColor{i}": f"wisps-color-{i}" for i in range(1, 4)}
    if nick == "mushroom":
        inputs |= {f"uStarColor{i}": f"mushroom-star-color-{i}" for i in range(6)}
        keys = {"ScaleStyle": "mushroom-scale-style", "SparkCount": "mushroom-spark-count", "SparkColor": "mushroom-spark-color",
                "SparkRotation": "mushroom-spark-rotation", "RayColor": "mushroom-rays-color", "RingCount": "mushroom-ring-count",
                "RingRotation": "mushroom-ring-rotation", "StarCount": "mushroom-star-count"} | {f"color{i}": f"mushroom-star-color-{i}" for i in range(6)}
    for r in rows:
        if r["kind"] == "presets":
            r["presets"] = presets(js, keys)
    mine = {k: v for k, v in schema.items() if k.startswith(nick + "-") or nick == "tv" and k.startswith("tv-") and not k.startswith("tv-glitch")}
    effects.append({"nick": nick, "label": label, "rows": rows, "inputs": inputs, "defaults": mine})

slots = json.loads((out / "slots.json").read_text(encoding="utf8"))
for e in effects:
    e["slots"] = slots[e["nick"]]
    shown = {k for r in e["rows"] for k in ([r["key"]] if "key" in r else r.get("keys", []))}
    unknown = shown - set(e["defaults"])
    print(e["nick"], "| computed:", [s for s in e["slots"] if s not in e["inputs"]], "| not shown:", sorted(set(e["defaults"]) - shown), "| UNKNOWN" if unknown else "", unknown or "")
# (not from there: drawn by src/genie.rs)
genie = {"nick": "genie", "label": said("Genie (macOS)"), "slots": [], "inputs": {}, "defaults": {"genie-enable-effect": False, "genie-animation-time": 480}}
genie["rows"] = [{"title": said("Animation Time [ms]"), "kind": "slider", "key": "genie-animation-time", "min": 100, "max": 3000, "digits": 0}]
effects.insert(0, genie)
(out / "fr.json").write_text(json.dumps(dict(sorted(used.items())), ensure_ascii=False, indent=1), encoding="utf8", newline="\n")
(out / "effects.json").write_text(json.dumps(effects, ensure_ascii=False, indent=1), encoding="utf8", newline="\n")
print("no French:", json.dumps(sorted(missing), ensure_ascii=False))
