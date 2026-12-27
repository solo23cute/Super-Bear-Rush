#!/usr/bin/env python3
"""Verify the Companion Puffle GLBs in assets/companions/ obey Solo's rules:
1. ONE BODY: the body primitive's vertex positions are BYTE-IDENTICAL to the
   source GLB (~/workspace/puffle-rush-web-publish/assets/characters/puffle.glb).
2. FACE UNTOUCHED: face-region texels (eye-white square x384-511/y384-511 +
   muzzle rect x416-479/y128-255 of the atlas) identical to the source atlas.
Accessory primitives (Paige glasses, Mastered crown) are allowed and reported.
"""
import struct, json, io, os, sys
import numpy as np
from PIL import Image

SRC = '/home/hatch/workspace/puffle-rush-web-publish/assets/characters/puffle.glb'
DIR = os.path.join(os.path.dirname(__file__), '..', 'assets', 'companions')

def load(path):
    return load_bytes(open(path, 'rb').read())

def load_b64(path):
    import base64
    return load_bytes(base64.b64decode(open(path).read()))

def load_bytes(d):
    clen, _ = struct.unpack('<II', d[12:20])
    gltf = json.loads(d[20:20+clen])
    off = 20 + clen
    blen, _ = struct.unpack('<II', d[off:off+8])
    return gltf, d[off+8:off+8+blen]

def acc_bytes(gltf, binchunk, ai):
    a = gltf['accessors'][ai]; v = gltf['bufferViews'][a['bufferView']]
    o = v.get('byteOffset', 0) + a.get('byteOffset', 0)
    n = a['count'] * {'VEC3': 3, 'VEC2': 2, 'SCALAR': 1}[a['type']]
    dt = {5126: np.float32, 5123: np.uint16, 5125: np.uint32}[a['componentType']]
    return np.frombuffer(binchunk, dtype=dt, count=n, offset=o).copy()

def atlas(gltf, binchunk):
    img = gltf['images'][0]; v = gltf['bufferViews'][img['bufferView']]
    o = v.get('byteOffset', 0)
    return np.asarray(Image.open(io.BytesIO(binchunk[o:o+v['byteLength']])).convert('RGB')).astype(int)

sg, sb = load(SRC)
src_pos = acc_bytes(sg, sb, sg['meshes'][0]['primitives'][0]['attributes']['POSITION'])
src_img = atlas(sg, sb)
FACE = np.zeros(src_img.shape[:2], bool)
FACE[384:512, 384:512] = True
FACE[128:256, 416:480] = True

ok_all = True
for f in sorted(os.listdir(DIR)):
    if not f.endswith('.glb.b64'):
        continue
    g, b = load_b64(os.path.join(DIR, f))
    prims = g['meshes'][0]['primitives']
    pos = acc_bytes(g, b, prims[0]['attributes']['POSITION'])
    body_ok = pos.shape == src_pos.shape and pos.tobytes() == src_pos.tobytes()
    img = atlas(g, b)
    face_diff = int(np.abs(img[FACE] - src_img[FACE]).max()) if img.shape == src_img.shape else -1
    print(f"{f}: prims={len(prims)} body_byte_identical={body_ok} face_max_diff={face_diff}")
    ok_all &= body_ok and face_diff == 0
print('VERIFY_ALL_OK' if ok_all else 'VERIFY_FAILED')
sys.exit(0 if ok_all else 1)
