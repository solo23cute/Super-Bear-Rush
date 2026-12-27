#!/usr/bin/env python3
"""Generate assets/companion_data.json — the Beardex Companion Puffles chapter.
20 types x 8 finishes = 160 entries (DESIGN.md §2/§3). Body/accent colours are
Beardex portrait colours only; the 3D models that exist are the 13 approved
GLBs in assets/companions/ (model field names the file stem, '' when no model
was built — never claim otherwise)."""
import json, os

# type: (name, base hex, accent hex, skill key, skill name, helps-with blurb)
TYPES = [
    ("dripple",  "Dripple",  "#4FA8E0", "#BFE3F7", "splash",  "Healing Waters", "Sliding & swimming"),
    ("emburr",   "Emburr",   "#F07830", "#FFD36E", "fire",    "Ember Burst",    "Sprinting, campfires"),
    ("booberry", "Booberry", "#CFC4EE", "#EFEAFB", "veil",    "Gentle Haunt",   "Gentle scares, night paths"),
    ("vesper",   "Vesper",   "#5A4A8A", "#B9A8E8", "veil",    "Twilight Veil",  "Stealth & shade"),
    ("nanapuff", "Nanapuff", "#F5D93C", "#FFF3A0", "cheer",   "Snack Cheer",    "Snacks & energy"),
    ("ninjapaw", "Ninjapaw", "#6B6F7A", "#D8DCE6", "veil",    "Softpaw Sneak",  "Sneaking, rooftops"),
    ("paige",    "Paige",    "#4FA08C", "#FFE9A8", "treasure","Page Sense",     "Hints, maps, lore"),
    ("patcha",   "Patcha",   "#F2A7C3", "#FFF0F5", "pollen",  "Mending Pollen", "Healing & revives"),
    ("boltie",   "Boltie",   "#7A8A99", "#FFD36E", "treasure","Toolbox Sense",  "Fixing, building"),
    ("swirla",   "Swirla",   "#F7B8D0", "#FFF3F8", "cheer",   "Party Cheer",    "Treats, celebrations"),
    ("valor",    "Valor",    "#C33B3B", "#F2C14E", "shield",  "Plush Guard",    "Courage, guarding"),
    ("ribbita",  "Ribbita",  "#6FCF6A", "#D9F7D0", "cheer",   "Pond Hop Cheer", "Jumping, ponds"),
    ("scoutie",  "Scoutie",  "#8A8A5A", "#E8E4C0", "treasure","Trail Sense",    "Exploring, camping"),
    ("gloam",    "Gloam",    "#5A4458", "#FF9A5C", "veil",    "Ember-Eye Veil", "Dark places, bravery"),
    ("twirla",   "Twirla",   "#E87FB0", "#FFD9EC", "cheer",   "Dance Cheer",    "Dancing, shows"),
    ("snowbie",  "Snowbie",  "#EDF3F5", "#F59A3C", "splash",  "Snowmelt Splash","Snow days, sledding"),
    ("shardie",  "Shardie",  "#7FD4E8", "#EAFBFF", "treasure","Facet Sense",    "Mining, shiny things"),
    ("dwellie",  "Dwellie",  "#B08968", "#E8D3B0", "pollen",  "Hearth Pollen",  "Home, resting"),
    ("wickie",   "Wickie",   "#F5B84C", "#FFF0C0", "fire",    "Candle Burst",   "Light, cozy corners"),
    ("fizzit",   "Fizzit",   "#8AE08A", "#E0FFE0", "treasure","Static Sense",   "Weird luck, surprises"),
]
# finish: (name, rarity tier, blend target hex or None, blend amount)
FINISHES = [
    ("classic",  "Classic",  "Everyday friend",        None,      0.0),
    ("golden",   "Golden",   "Treasure",               "#E8B830", 0.75),
    ("gummy",    "Gummy",    "Sweet & silly",          "#FFFFFF", 0.35),
    ("galaxy",   "Galaxy",   "Cosmic",                 "#4A3A8A", 0.70),
    ("gem",      "Gem",      "Precious",               "#FFFFFF", 0.15),
    ("holofoil", "Holofoil", "Shiny card energy",      "#C9B8E8", 0.55),
    ("frozen",   "Frozen",   "Seasonal (winter events)","#BFE3F2", 0.78),
    ("infinite", "Infinite", "Ultra-rare showpiece",   "#7A4AE0", 0.70),
]
MODELS = {  # the 13 approved preview models (fix pass 2)
    "dripple_classic", "dripple_frozen", "dripple_infinite",
    "emburr_classic", "emburr_frozen", "emburr_infinite",
    "booberry_classic", "booberry_frozen", "booberry_infinite",
    "paige_classic", "paige_frozen", "paige_infinite",
}

def hx(c):
    return tuple(int(c[i:i+2], 16) for i in (1, 3, 5))

def blend(c, target, amt):
    a, b = hx(c), hx(target)
    return "#%02X%02X%02X" % tuple(round(a[i] + (b[i] - a[i]) * amt) for i in range(3))

entries = []
for key, name, base, accent, skill, skill_name, helps in TYPES:
    for fkey, fname, rarity, target, amt in FINISHES:
        body = base if target is None else blend(base, target, amt)
        stem = f"{key}_{fkey}"
        entries.append({
            "id": f"comp_{stem}", "name": f"{name} ({fname})",
            "family": "companions", "tier": rarity,
            "body": body, "accent": accent, "light": accent, "deep": body,
            "skill": skill_name, "skill_key": skill, "ability": skill,
            "blurb": f"A Companion Puffle who helps with: {helps.lower()}. "
                     f"Finish: {fname} — {rarity.lower()}. Collected by Extraction "
                     f"from hidden spots; stamped into the Beardex on extraction.",
            "personality": "Companion Puffle", "pet3d": "puffle", "silhouette": "orb",
            "companion": True, "ctype": key, "finish": fkey,
            "model": stem if stem in MODELS else "",
            "mastered_model": "dripple_mastered" if stem == "dripple_classic" else "",
        })

data = {
    "family": {"key": "companions", "name": "Companion Puffles",
               "lore": "Sprite-inspired companions (original designs): 20 types in 8 finishes, "
                       "collected by Extraction and Mastered at the Glitch Nest.",
               "set": "companions", "domain": "Rainbow Meadows"},
    "entries": entries,
}
out = os.path.join(os.path.dirname(__file__), '..', 'assets', 'companion_data.json')
with open(out, 'w') as fh:
    json.dump(data, fh, indent=1)
print("wrote", out, "entries:", len(entries))
