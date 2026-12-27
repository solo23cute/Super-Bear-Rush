#!/usr/bin/env python3
"""Validate the 13 bundled Companion Puffle GLBs.

Set PUFFLE_SOURCE_GLB or pass --source to additionally compare the body
vertices and protected face atlas regions against the original reference.
Without that external reference, this script performs strict GLB v2,
mesh-position-accessor, embedded-atlas, and catalog-count validation.
"""
import argparse
import base64
import io
import json
import os
import struct
import sys

import numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
MODEL_DIR = os.path.join(ROOT, "assets", "companions")
EXPECTED_MODELS = 13


def load_bytes(data):
    if len(data) < 20:
        raise ValueError("file is too small to be a GLB")
    magic, version, total_length = struct.unpack_from("<4sII", data, 0)
    if magic != b"glTF" or version != 2 or total_length != len(data):
        raise ValueError(
            f"invalid GLB v2 header (magic={magic!r}, version={version}, "
            f"declared={total_length}, actual={len(data)})"
        )
    pos = 12
    gltf = None
    binary = None
    while pos + 8 <= len(data):
        chunk_length, chunk_type = struct.unpack_from("<II", data, pos)
        start = pos + 8
        end = start + chunk_length
        if end > len(data):
            raise ValueError("GLB chunk extends beyond file")
        chunk = data[start:end]
        if chunk_type == 0x4E4F534A:
            gltf = json.loads(chunk.decode("utf-8").rstrip(" \t\r\n\x00"))
        elif chunk_type == 0x004E4942:
            binary = chunk
        pos = end
    if gltf is None or binary is None:
        raise ValueError("GLB must contain JSON and BIN chunks")
    return gltf, binary


def load(path):
    with open(path, "rb") as stream:
        return load_bytes(stream.read())


def load_b64(path):
    with open(path, "r", encoding="ascii") as stream:
        return load_bytes(base64.b64decode(stream.read().strip(), validate=True))


def position_accessor(gltf):
    meshes = gltf.get("meshes", [])
    if not meshes or not meshes[0].get("primitives"):
        raise ValueError("no mesh primitives")
    accessor_index = meshes[0]["primitives"][0].get("attributes", {}).get("POSITION")
    if accessor_index is None:
        raise ValueError("first mesh primitive has no POSITION accessor")
    accessor = gltf["accessors"][accessor_index]
    if accessor.get("type") != "VEC3" or accessor.get("componentType") != 5126:
        raise ValueError("POSITION accessor must be FLOAT VEC3")
    return accessor_index


def acc_bytes(gltf, binchunk, accessor_index):
    accessor = gltf["accessors"][accessor_index]
    view = gltf["bufferViews"][accessor["bufferView"]]
    offset = view.get("byteOffset", 0) + accessor.get("byteOffset", 0)
    count = accessor["count"] * 3
    return np.frombuffer(binchunk, dtype=np.float32, count=count, offset=offset).copy()


def atlas(gltf, binchunk):
    images = gltf.get("images", [])
    if not images:
        raise ValueError("no embedded face atlas image")
    image = images[0]
    if "bufferView" not in image:
        raise ValueError("atlas image is not embedded in the GLB BIN chunk")
    view = gltf["bufferViews"][image["bufferView"]]
    offset = view.get("byteOffset", 0)
    raw = binchunk[offset:offset + view["byteLength"]]
    if not raw:
        raise ValueError("embedded atlas is empty")
    return np.asarray(Image.open(io.BytesIO(raw)).convert("RGB")).astype(int)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--source", default=os.environ.get("PUFFLE_SOURCE_GLB"))
    args = parser.parse_args()

    if not os.path.isdir(MODEL_DIR):
        print(f"Missing companion directory: {MODEL_DIR}", file=sys.stderr)
        return 1
    files = sorted(name for name in os.listdir(MODEL_DIR) if name.endswith(".glb.b64"))
    if len(files) != EXPECTED_MODELS:
        print(f"Expected {EXPECTED_MODELS} companion models; found {len(files)}", file=sys.stderr)
        return 1

    source_positions = None
    source_face = None
    face_mask = None
    if args.source:
        if not os.path.isfile(args.source):
            print(f"Reference GLB not found: {args.source}", file=sys.stderr)
            return 1
        source_gltf, source_bin = load(args.source)
        source_positions = acc_bytes(source_gltf, source_bin, position_accessor(source_gltf))
        source_face = atlas(source_gltf, source_bin)
        face_mask = np.zeros(source_face.shape[:2], dtype=bool)
        face_mask[384:512, 384:512] = True
        face_mask[128:256, 416:480] = True

    failures = []
    for filename in files:
        path = os.path.join(MODEL_DIR, filename)
        try:
            gltf, binary = load_b64(path)
            positions = acc_bytes(gltf, binary, position_accessor(gltf))
            image = atlas(gltf, binary)
            body_ok = None
            face_diff = None
            if source_positions is not None:
                body_ok = positions.shape == source_positions.shape and positions.tobytes() == source_positions.tobytes()
                face_diff = (
                    int(np.abs(image[face_mask] - source_face[face_mask]).max())
                    if image.shape == source_face.shape else -1
                )
                if not body_ok or face_diff != 0:
                    failures.append(f"{filename}: source body/face comparison failed")
            print(
                f"{filename}: vertices={len(positions) // 3} "
                f"atlas={image.shape[1]}x{image.shape[0]} "
                f"body_byte_identical={body_ok} face_max_diff={face_diff}"
            )
        except Exception as exc:
            failures.append(f"{filename}: {exc}")

    if failures:
        print("\n".join(failures), file=sys.stderr)
        print("VERIFY_FAILED")
        return 1
    if args.source:
        print(f"VERIFY_ALL_OK: {len(files)} GLBs structurally valid; source body and protected face regions match.")
    else:
        print(f"VERIFY_STRUCTURE_OK: {len(files)} GLBs structurally valid. Source-identity comparison skipped: no original reference GLB is present in this repo.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
