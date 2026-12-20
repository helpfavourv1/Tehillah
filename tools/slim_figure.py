#!/usr/bin/env python3
"""Slims app/assets/models/figure.glb for fast loading.

Drops animation clips the game never plays and replaces the embedded base
colour picture with a 4x4 one: every figure is re-textured from the kit images
at run time, so the original was only decoded and thrown away. The normal map
is kept as it is.

It also joins every animation clip into one long clip (see merge_animations),
thins out keys a straight line reproduces, and leaves finger and toe-tip bones
in the rest pose: the engine's unpacking time grows with the number of clips
and of keyframes. Channels that never leave the rest pose are left out.

Usage: tools/slim_figure.py <in.glb> <out.glb>
"""
import io
import re
import json
import struct
import sys

import numpy as np
from PIL import Image

DROP_ANIMATIONS = {"defeat_b", "victory_b", "idle_transition"}
REST_TOLERANCE = 1e-3

# Keys that a straight line between their neighbours reproduces to within this
# (a fifth of a degree on a rotation, two millimetres on a move) are removed.
KEY_TOLERANCE = 2e-3

# Finger and toe-tip bones are a few pixels on screen; they stay in the rest
# pose so their animation does not have to be unpacked.
TINY_BONES = re.compile(r"Hand(Index|Middle|Pinky|Ring|Thumb)\d|Toe_End")


def read_f32(doc, binary, index, width):
    a = doc["accessors"][index]
    v = doc["bufferViews"][a["bufferView"]]
    offset = v.get("byteOffset", 0) + a.get("byteOffset", 0)
    assert a["componentType"] == 5126
    return np.frombuffer(binary, dtype="<f4", count=a["count"] * width, offset=offset).reshape(a["count"], width).astype(np.float64)


GAP = 1.0
STEP_EPSILON = 1e-4
REST = {"translation": [0.0, 0.0, 0.0], "rotation": [0.0, 0.0, 0.0, 1.0], "scale": [1.0, 1.0, 1.0]}
WIDTH = {"translation": 3, "rotation": 4, "scale": 3}


def keep_mask(times, values, step):
    """Which keys to keep: the ends plus any key the line between its kept
    neighbours does not reproduce."""
    n = len(times)
    keep = np.zeros(n, bool)
    keep[0] = keep[-1] = True
    if step:
        for i in range(1, n):
            keep[i] = not np.allclose(values[i], values[i - 1], atol=KEY_TOLERANCE, rtol=0)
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
        if err[worst] > KEY_TOLERANCE:
            mid = lo + 1 + worst
            keep[mid] = True
            stack.append((lo, mid))
            stack.append((mid, hi))
    return keep


# Clips that end on a held pose are cut here (seconds). The game clamps their
# time to the new length, so the last frame simply holds. Looping clips (idle)
# are never cut.
CLIP_LIMITS = {"victory": 3.5, "defeat": 3.0}


def merge_animations(doc, binary):
    """Joins every clip into one animation called "all", end to end.

    The engine pays about half a second per animation when it unpacks a model,
    whatever the animation holds, so ten clips cost ten times what one long
    clip does. The game seeks each clip by time, so it only needs to know where
    each one starts: the offsets are printed for lib/game/scene3d/clip_offsets.dart.
    """
    clips = sorted(doc["animations"], key=lambda a: a["name"])
    spans = {}
    data = {}  # (node, path) -> {clip name: (times, values, step)}
    offset = 0.0
    for anim in clips:
        end = 0.0
        for channel in anim["channels"]:
            path = channel["target"]["path"]
            sampler = anim["samplers"][channel["sampler"]]
            times = read_f32(doc, binary, sampler["input"], 1)[:, 0]
            values = read_f32(doc, binary, sampler["output"], WIDTH[path])
            if times[0] > 0.0:  # the engine holds the first pose before the first key
                times = np.concatenate(([0.0], times))
                values = np.concatenate((values[:1], values))
            limit = CLIP_LIMITS.get(anim["name"])
            if limit is not None:
                cut = times <= limit
                times, values = times[cut], values[cut]
            end = max(end, float(times[-1]))
            if TINY_BONES.search(doc["nodes"][channel["target"]["node"]].get("name", "")):
                continue
            step = sampler.get("interpolation") == "STEP"
            keep = keep_mask(times, values, step)
            data.setdefault((channel["target"]["node"], path), {})[anim["name"]] = (times[keep], values[keep], step)
        spans[anim["name"]] = (offset, end)
        offset += end + GAP

    channels, samplers = [], []
    kept = 0
    for (node, path), per_clip in sorted(data.items()):
        rest = np.array(doc["nodes"][node].get(path, REST[path]), dtype=np.float64)
        flat = all(np.abs(v - v[0]).max() < REST_TOLERANCE and np.abs(v[0] - rest).max() < REST_TOLERANCE for _, v, _ in per_clip.values())
        if flat:
            continue
        t_all, v_all = [], []
        for name, (start, end) in sorted(spans.items(), key=lambda kv: kv[1][0]):
            if name not in per_clip:
                t_all += [start, start + end]
                v_all += [rest, rest]
                continue
            times, values, step = per_clip[name]
            for k in range(len(times)):
                t_all.append(start + float(times[k]))
                v_all.append(values[k])
                if step and k + 1 < len(times):
                    t_all.append(start + float(times[k + 1]) - STEP_EPSILON)
                    v_all.append(values[k])
        ids = []
        t_arr = np.array(t_all, dtype="<f4")
        v_arr = np.array(v_all, dtype="<f4")
        for arr, kind in ((t_arr, "SCALAR"), (v_arr, {3: "VEC3", 4: "VEC4"}[WIDTH[path]])):
            while len(binary) % 4:
                binary.append(0)
            raw = arr.tobytes()
            doc["bufferViews"].append({"buffer": 0, "byteOffset": len(binary), "byteLength": len(raw)})
            binary.extend(raw)
            accessor = {"bufferView": len(doc["bufferViews"]) - 1, "componentType": 5126, "count": int(len(arr)), "type": kind}
            if kind == "SCALAR":
                accessor["min"] = [float(t_arr.min())]
                accessor["max"] = [float(t_arr.max())]
            doc["accessors"].append(accessor)
            ids.append(len(doc["accessors"]) - 1)
        samplers.append({"input": ids[0], "output": ids[1], "interpolation": "LINEAR"})
        channels.append({"sampler": len(samplers) - 1, "target": {"node": node, "path": path}})
        kept += 1
    doc["animations"] = [{"name": "all", "channels": channels, "samplers": samplers}]
    print(f"channels kept {kept}; clip offsets (seconds):")
    for name, (start, end) in sorted(spans.items(), key=lambda kv: kv[1][0]):
        print(f"    '{name}': {start:.3f},   // lasts {end:.3f}")


def main(src: str, dst: str, mesh_only: bool = False) -> None:
    data = open(src, "rb").read()
    jlen = struct.unpack("<I", data[12:16])[0]
    doc = json.loads(data[20:20 + jlen])
    blen = struct.unpack("<I", data[20 + jlen:24 + jlen])[0]
    binary = data[28 + jlen:28 + jlen + blen]

    doc["animations"] = [a for a in doc["animations"] if a["name"] not in DROP_ANIMATIONS]
    binary = bytearray(binary)
    merge_animations(doc, binary)
    if mesh_only:
        doc["animations"] = []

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
    main(sys.argv[1], sys.argv[2], len(sys.argv) > 3 and sys.argv[3] == "--mesh-only")
