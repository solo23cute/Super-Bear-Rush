# Super Bear Rush — recovered archive manifest

**Source archive:** `Super-Bear-Rush-project.zip`  
**Archive SHA-256:** `63461d0b4d2c91e735b0ee7f2d1281003cc399b5a7486c4df25770ced443b877`  
**Archive size:** 12,578,036 bytes

## Verified archive inventory

The ZIP passes its integrity test with no corrupt member.

- 82 ZIP entries total, including 8 directory entries.
- 74 regular files.
- 13 original Puffle/Companion GLB models.
- 30 PNG screenshots.
- 5 Python tooling scripts.
- 5 GDScript source files.
- 3 Godot shaders.
- 2 JSON data files.
- 1 Godot project file and 1 main scene, plus supporting import/configuration files, logs and documentation.

The reported “82 files” count is therefore 82 archive entries; the actual regular-file count is 74.

## Model and screenshot conversion in this repository

The 13 original GLB filenames are represented under `assets/companions/` as `.glb.b64` text assets. The 30 PNG screenshots are represented under `screenshots/` as `.png.b64` text assets. This preserves the original binary payloads in a text-safe representation for the repository upload path.

GitHub Actions runs `python3 tools/verify_models.py`. That check confirms all 13 model payloads decode as valid GLB v2 files with mesh POSITION accessors and embedded face-atlas images. The current CI run does not compare the decoded model geometry against an external source GLB because the reference model is not included in this repository. Do not describe that as a source-identity comparison.

## Data reconciliation gap

The archive's Bear Dex contains 591 entries across 96 families and 23 named worlds; its companion data contains another 160 entries. A separately recovered legacy APK catalogue contains 487 records across SpriteHollow, Puffle Rush, and Candy Rush. These are different datasets and schemas: do not add them together or deduplicate by display name alone. Reconcile stable IDs, family/source provenance, and the README's intended canonical roster before expanding the collection.

## Backup status

The original ZIP remains available in the user's ChatGPT Library. It is not committed as a binary ZIP in this repository. The GitHub branch contains the extracted project files and text-encoded model/screenshot assets.

## Scope note

The recovered project README identifies this as a playable 3D proof slice, not the finished full game. A clean Godot import and the model-structure checks have passed in CI; the headless gameplay smoke test is still pending. Full-game art, animation, world content, touch controls, and complete level coverage remain separate work.
