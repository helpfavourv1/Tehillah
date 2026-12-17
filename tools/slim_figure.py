#!/usr/bin/env python3
"""Slims app/assets/models/figure.glb for fast loading.

Drops animation clips the game never plays and replaces the embedded base
colour picture with a 4x4 one: every figure is re-textured from the kit images
at run time, so the original was only decoded and thrown away. The normal map
is kept as it is.

Usage: tools/slim_figure.py <in.glb> <out.glb>
"""
import io
import json
import struct
import sys

from PIL import Image

DROP_ANIMATIONS = {"defeat_b", "victory_b", "idle_transition"}


def main(src: str, dst: str) -> None:
    data = open(src, "rb").read()
    jlen = struct.unpack("<I", data[12:16])[0]
    doc = json.loads(data[20:20 + jlen])
    blen = struct.unpack("<I", data[20 + jlen:24 + jlen])[0]
    binary = data[28 + jlen:28 + jlen + blen]

    doc["animations"] = [a for a in doc["animations"] if a["name"] not in DROP_ANIMATIONS]

    tiny = io.BytesIO()
    Image.new("RGB", (4, 4), (200, 200, 200)).save(tiny, "PNG")
    tiny_bytes = tiny.getvalue()
    base_sources = {
        doc["textures"][m["pbrMetallicRoughness"]["baseColorTexture"]["index"]]["source"]
        for m in doc["materials"]
        if "baseColorTexture" in m.get("pbrMetallicRoughness", {})
    }
    replaced_views = {doc["images"][i]["bufferView"] for i in base_sources}
    all_image_views = {img["bufferView"] for img in doc["images"]}

    # Keep only accessors still used, then only bufferViews still used.
    used_acc = set()
    for mesh in doc["meshes"]:
        for p in mesh["primitives"]:
            used_acc.update(p["attributes"].values())
            if "indices" in p:
                used_acc.add(p["indices"])
            for t in p.get("targets", []):
                used_acc.update(t.values())
    for skin in doc.get("skins", []):
        if "inverseBindMatrices" in skin:
            used_acc.add(skin["inverseBindMatrices"])
    for anim in doc["animations"]:
        for s in anim["samplers"]:
            used_acc.update((s["input"], s["output"]))
    acc_map = {}
    new_acc = []
    for i, a in enumerate(doc["accessors"]):
        if i in used_acc:
            acc_map[i] = len(new_acc)
            new_acc.append(a)
    for mesh in doc["meshes"]:
        for p in mesh["primitives"]:
            p["attributes"] = {k: acc_map[v] for k, v in p["attributes"].items()}
            if "indices" in p:
                p["indices"] = acc_map[p["indices"]]
            for t in p.get("targets", []):
                for k in t:
                    t[k] = acc_map[t[k]]
    for skin in doc.get("skins", []):
        if "inverseBindMatrices" in skin:
            skin["inverseBindMatrices"] = acc_map[skin["inverseBindMatrices"]]
    for anim in doc["animations"]:
        for s in anim["samplers"]:
            s["input"] = acc_map[s["input"]]
            s["output"] = acc_map[s["output"]]
    doc["accessors"] = new_acc

    used_views = {a["bufferView"] for a in new_acc if "bufferView" in a} | all_image_views
    out = bytearray()
    view_map = {}
    new_views = []
    for i, v in enumerate(doc["bufferViews"]):
        if i not in used_views:
            continue
        chunk = tiny_bytes if i in replaced_views else binary[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]]
        while len(out) % 4:
            out.append(0)
        nv = dict(v)
        nv["byteOffset"] = len(out)
        nv["byteLength"] = len(chunk)
        view_map[i] = len(new_views)
        new_views.append(nv)
        out.extend(chunk)
    for a in new_acc:
        if "bufferView" in a:
            a["bufferView"] = view_map[a["bufferView"]]
    for img in doc["images"]:
        img["bufferView"] = view_map[img["bufferView"]]
    doc["bufferViews"] = new_views
    while len(out) % 4:
        out.append(0)
    doc["buffers"] = [{"byteLength": len(out)}]

    js = json.dumps(doc, separators=(",", ":")).encode()
    js += b" " * (-len(js) % 4)
    total = 12 + 8 + len(js) + 8 + len(out)
    with open(dst, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, total))
        f.write(struct.pack("<I4s", len(js), b"JSON") + js)
        f.write(struct.pack("<I4s", len(out), b"BIN\0") + bytes(out))
    print(f"{src}: {len(data)} -> {dst}: {total} bytes; animations {len(doc['animations'])}")


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
