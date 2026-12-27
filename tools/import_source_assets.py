#!/usr/bin/env python3
"""Copy approved game asset folders from the three source repos without touching their originals."""
from pathlib import Path
import json
import shutil

ROOT = Path(__file__).resolve().parents[1]
SOURCES = {
    "candy-rush": {
        "root": ROOT / "_asset_sources" / "candy-rush",
        "paths": [
            "app/src/main/assets",
            "app/src/main/res/raw",
            "app/src/main/res/font",
        ],
        "extra_globs": ["app/src/main/res/drawable/level_design*"],
    },
    "puffle-rush": {
        "root": ROOT / "_asset_sources" / "puffle-rush",
        "paths": [
            "app/src/main/res/drawable",
            "app/src/main/res/font",
            "app/src/main/assets",
        ],
        "extra_globs": [],
    },
    "spritehollow": {
        "root": ROOT / "_asset_sources" / "spritehollow",
        "paths": ["assets"],
        "extra_globs": [],
    },
}
DEST = ROOT / "assets" / "imported"
ALLOWED = {
    ".png", ".jpg", ".jpeg", ".webp", ".svg", ".glb", ".gltf", ".bin",
    ".obj", ".fbx", ".blend", ".wav", ".ogg", ".mp3", ".ttf", ".otf",
    ".json", ".tres", ".res", ".gdshader", ".material",
}
records = []
for source_name, spec in SOURCES.items():
    source_root = spec["root"]
    candidates = []
    for rel in spec["paths"]:
        p = source_root / rel
        if p.is_file():
            candidates.append(p)
        elif p.is_dir():
            candidates.extend(x for x in p.rglob("*") if x.is_file())
    for pattern in spec["extra_globs"]:
        candidates.extend(x for x in source_root.glob(pattern) if x.is_file())
    seen = set()
    for src in sorted(candidates):
        if src in seen or src.suffix.lower() not in ALLOWED:
            continue
        seen.add(src)
        rel = src.relative_to(source_root)
        dst = DEST / source_name / rel
        dst.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(src, dst)
        records.append({
            "source": source_name,
            "path": dst.relative_to(ROOT).as_posix(),
            "original_path": rel.as_posix(),
            "bytes": dst.stat().st_size,
            "extension": dst.suffix.lower(),
        })
manifest = {
    "purpose": "Source-preserving copies of game assets. Original repositories are never modified.",
    "sources": {
        "candy-rush": "solo23cute/Candy-Rush-mobile-game- (main)",
        "puffle-rush": "solo23cute/puffle-rush (main)",
        "spritehollow": "solo23cute/SpriteHollow (main)",
    },
    "asset_count": len(records),
    "total_bytes": sum(x["bytes"] for x in records),
    "counts_by_source": {
        name: sum(1 for x in records if x["source"] == name)
        for name in SOURCES
    },
    "counts_by_extension": {
        ext: sum(1 for x in records if x["extension"] == ext)
        for ext in sorted({x["extension"] for x in records})
    },
    "assets": records,
}
out = DEST / "ASSET_IMPORT_MANIFEST.json"
out.parent.mkdir(parents=True, exist_ok=True)
out.write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
print(f"Imported {len(records)} asset files ({manifest['total_bytes']} bytes).")
for name, count in manifest["counts_by_source"].items():
    print(f"  {name}: {count}")
