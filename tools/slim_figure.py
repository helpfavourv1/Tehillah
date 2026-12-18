#!/usr/bin/env python3
"""Slims app/assets/models/figure.glb for fast loading.

Drops animation clips the game never plays and replaces the embedded base
colour picture with a 4x4 one: every figure is re-textured from the kit images
at run time, so the original was only decoded and thrown away. The normal map
is kept as it is.

It also thins every animation channel: keyframes that a straight line between
their neighbours reproduces (within TOLERANCE) are removed. Unpacking those
keyframes is what made the model slow to load, not its geometry or textures.

Usage: tools/slim_figure.py <in.glb> <out.glb>
"""
import io
import json
import struct
import sys

import numpy as np
from PIL import Image

DROP_ANIMATIONS = {"defeat_b", "victory_b", "idle_transition"}
TOLERANCE = 5e-4


def read_f32(doc, binary, index, width):
    a = doc["accessors"][index]
    v = doc["bufferViews"][a["bufferView"]]
    offset = v.get("byteOffset", 0) + a.get("byteOffset", 0)
    assert a["componentType"] == 5126
    return np.frombuffer(bytes(binary), dtype="<f4", count=a["count"] * width, offset=offset).reshape(a["count"], width).astype(np.float64)


def keep_mask(times, values, step):
    """Indices of the keys to keep: ends plus any key the line between its
    kept neighbours does not reproduce."""
    n = len(times)
    keep = np.zeros(n, bool)
    keep[0] = keep[-1] = True
    if step:
        for i in range(1, n):
            keep[i] = not np.allclose(values[i], values[i - 1], atol=TOLERANCE, rtol=0)
        return keep
    stack = [(0, n - 1)]
    while stack:
        lo, hi = stack.pop()
        if hi - lo < 2:
            continue
        t = (times[lo + 1:hi] - times[lo]) / max(times[hi] - times[lo], 1e-9)
        line = values[lo] + (values[hi] - values[lo]) * t[:, None]
        err = np.abs(values[lo + 1:hi] - line).max(axis=1)
        worst = int(err.argmax())
        if err[worst] > TOLERANCE:
            mid = lo + 1 + worst
            keep[mid] = True
            stack.append((lo, mid))
            stack.append((mid, hi))
    return keep


def thin_animations(doc, binary):
    before = after = 0
    for anim in doc["animations"]:
        new_samplers = []
        for sampler in anim["samplers"]:
            times = read_f32(doc, binary, sampler["input"], 1)[:, 0]
            out_acc = doc["accessors"][sampler["output"]]
            width = {"SCALAR": 1, "VEC3": 3, "VEC4": 4}[out_acc["type"]]
            values = read_f32(doc, binary, sampler["output"], width)
            keep = keep_mask(times, values, sampler.get("interpolation") == "STEP")
            before += len(times)
            after += int(keep.sum())
            t_new = times[keep].astype("<f4")
            v_new = values[keep].astype("<f4")
            ids = []
            for data, kind, comp in ((t_new, "SCALAR", 1), (v_new, out_acc["type"], width)):
                while len(binary) % 4:
                    binary.append(0)
                raw = data.tobytes()
                doc["bufferViews"].append({"buffer": 0, "byteOffset": len(binary), "byteLength": len(raw)})
                binary.extend(raw)
                accessor = {"bufferView": len(doc["bufferViews"]) - 1, "componentType": 5126, "count": int(len(data)), "type": kind}
                if kind == "SCALAR":
                    accessor["min"] = [float(t_new.min())]
                    accessor["max"] = [float(t_new.max())]
                doc["accessors"].append(accessor)
                ids.append(len(doc["accessors"]) - 1)
            new = dict(sampler)
            new["input"], new["output"] = ids
            new_samplers.append(new)
        anim["samplers"] = new_samplers
    print(f"keyframes {before} -> {after}")


def main(src: str, dst: str) -> None:
    data = open(src, "rb").read()
    jlen = struct.unpack("<I", data[12:16])[0]
    doc = json.loads(data[20:20 + jlen])
    blen = struct.unpack("<I", data[20 + jlen:24 + jlen])[0]
    binary = data[28 + jlen:28 + jlen + blen]

    doc["animations"] = [a for a in doc["animations"] if a["name"] not in DROP_ANIMATIONS]
    binary = bytearray(binary)
    thin_animations(doc, binary)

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
