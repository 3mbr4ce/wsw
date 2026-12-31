#!/usr/bin/env python3
"""Turns the author's filled form into WSW_Sentences.lua. Lines left empty are taken from defaults.txt.
usage: make_sentences.py form.txt defaults.txt out.lua"""
import re, sys
KEYS = ["motw", "fort", "kings", "might", "wisdom", "intellect", "spirit", "thorns", "shadow", "fearward", "amplify",
        "dampen", "unending", "waterbreath", "waterwalk", "detect", "stormwind", "ironforge", "darnassus",
        "orgrimmar", "undercity", "thunderbluff", "thanks"]
def read(path):
    out, cur = {}, None
    for line in open(path, encoding="utf-8-sig"):
        m = re.match(r"\[(\d+) (EN|DE)\]", line)
        if m: cur = (KEYS[int(m[1]) - 1], m[2].lower()); out[cur] = [""] * 5; continue
        m = re.match(r"([1-5])\.\s*(.*\S)?\s*$", line)
        if m and cur: out[cur][int(m[1]) - 1] = m[2] or ""
    return out
form, base = read(sys.argv[1]), read(sys.argv[2])
bad, mine = [], 0
o = ["-- WSW: Whisper Some Wishes - the author's whispers, 5 for every buff, every portal and for thanks, in English and German.",
     "-- {name} becomes the first name of the player you ask.", "local ADDON, WSW = ...", "", "WSW.TEMPLATES = {"]
for lang in ("en", "de"):
    o.append(f"  {lang} = {{")
    for k in KEYS:
        o.append(f"    {k} = {{")
        for i in range(5):
            s = form.get((k, lang), [""] * 5)[i]
            if not s: s = base[(k, lang)][i]; mine += 1
            if not s or len(s.encode()) > 220 or "|" in s or "\\" in s: bad.append((k, lang, i + 1, s))
            o.append('      "' + s.replace('"', '\\"') + '",')
        o.append("    },")
    o.append("  },")
o.append("}")
for b in bad: print("CHECK", b)
open(sys.argv[3], "w", encoding="utf-8").write("\n".join(o) + "\n")
print("written;", mine, "of", 10 * len(KEYS), "lines came from the defaults")
sys.exit(bool(bad))
