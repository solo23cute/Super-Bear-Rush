# Screenshots — stored as text (.png.b64)

The 30 proof screenshots in this folder are stored in the GitHub repo
as base64 text files (`<name>.png.b64`), because the GitHub push path
used for this repo accepts UTF-8 text only — the same convention the
project uses for its 3D models (`assets/companions/*.glb.b64`).

Each `.png.b64` decodes byte-identical to the original PNG. To view
one, decode it back:

```sh
base64 -d 3d-proof-glitch-nest.png.b64 > 3d-proof-glitch-nest.png
```

(or open the `.b64` file in any base64 decoder). Nothing was dropped:
all 30 screenshots from the local project are here in this form.
