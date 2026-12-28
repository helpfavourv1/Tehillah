"""Cut a glTF binary down to the animation clips one role actually plays.

Usage: strip_clips.py SRC.glb DST.glb clip_a,clip_b,... [nofingers]

With `nofingers` the 40 finger joints get no animation channels, so they stay
in the rest pose: 60% of the channels, and the load time that goes with them,
disappear, and at play distance a hand is a few pixels.

The clips that stay are copied byte for byte, so they play exactly as in the
source. Clips that are dropped, and the buffer data only they used, disappear.
Loading cost grows with total clip length, so each role loads its own file.
"""
import json
import re
import struct
import sys


def read_glb(path):
    data = open(path, 'rb').read()
    json_len = struct.unpack('<I', data[12:16])[0]
    doc = json.loads(data[20:20 + json_len])
    off = 20 + json_len
    bin_len = struct.unpack('<I', data[off:off + 4])[0]
    binary = data[off + 8:off + 8 + bin_len]
    return doc, binary


def write_glb(path, doc, binary):
    js = json.dumps(doc, separators=(',', ':')).encode()
    js += b' ' * (-len(js) % 4)
    binary += b'\0' * (-len(binary) % 4)
    total = 12 + 8 + len(js) + 8 + len(binary)
    out = struct.pack('<III', 0x46546C67, 2, total)
    out += struct.pack('<II', len(js), 0x4E4F534A) + js
    out += struct.pack('<II', len(binary), 0x004E4942) + binary
    open(path, 'wb').write(out)


def main(src, dst, keep, no_fingers=False):
    doc, binary = read_glb(src)
    wanted = set(keep.split(','))
    names = [a['name'] for a in doc['animations']]
    missing = wanted - set(names)
    if missing:
        sys.exit('clips not in source: %s' % sorted(missing))
    doc['animations'] = [a for a in doc['animations'] if a['name'] in wanted]
    if no_fingers:
        finger = re.compile(r'(Thumb|Index|Middle|Ring|Pinky)\d?_')
        fingers = {i for i, n in enumerate(doc['nodes']) if finger.search(n.get('name') or '')}
        for anim in doc['animations']:
            anim['channels'] = [c for c in anim['channels'] if c['target']['node'] not in fingers]
            used_samplers = sorted({c['sampler'] for c in anim['channels']})
            remap = {old: new for new, old in enumerate(used_samplers)}
            anim['samplers'] = [anim['samplers'][i] for i in used_samplers]
            for c in anim['channels']:
                c['sampler'] = remap[c['sampler']]

    # Accessors still referenced.
    used = set()
    for mesh in doc.get('meshes', []):
        for prim in mesh['primitives']:
            used.update(prim['attributes'].values())
            if 'indices' in prim:
                used.add(prim['indices'])
            for target in prim.get('targets', []):
                used.update(target.values())
    for skin in doc.get('skins', []):
        if 'inverseBindMatrices' in skin:
            used.add(skin['inverseBindMatrices'])
    for anim in doc['animations']:
        for smp in anim['samplers']:
            used.add(smp['input'])
            used.add(smp['output'])
    acc_map = {old: new for new, old in enumerate(sorted(used))}
    accessors = [doc['accessors'][old] for old in sorted(used)]
    for acc in accessors:
        if 'sparse' in acc:
            sys.exit('sparse accessors are not handled')

    # Buffer views still referenced (accessors and images).
    used_views = set(a['bufferView'] for a in accessors if 'bufferView' in a)
    used_views.update(i['bufferView'] for i in doc.get('images', []) if 'bufferView' in i)
    view_map = {old: new for new, old in enumerate(sorted(used_views))}
    new_bin = bytearray()
    views = []
    for old in sorted(used_views):
        v = dict(doc['bufferViews'][old])
        start = v.get('byteOffset', 0)
        chunk = binary[start:start + v['byteLength']]
        new_bin += b'\0' * (-len(new_bin) % 4)
        v['byteOffset'] = len(new_bin)
        v['buffer'] = 0
        new_bin += chunk
        views.append(v)
    for acc in accessors:
        if 'bufferView' in acc:
            acc['bufferView'] = view_map[acc['bufferView']]
    for img in doc.get('images', []):
        if 'bufferView' in img:
            img['bufferView'] = view_map[img['bufferView']]
    for mesh in doc.get('meshes', []):
        for prim in mesh['primitives']:
            prim['attributes'] = {k: acc_map[v] for k, v in prim['attributes'].items()}
            if 'indices' in prim:
                prim['indices'] = acc_map[prim['indices']]
            for t in prim.get('targets', []):
                for k in list(t):
                    t[k] = acc_map[t[k]]
    for skin in doc.get('skins', []):
        if 'inverseBindMatrices' in skin:
            skin['inverseBindMatrices'] = acc_map[skin['inverseBindMatrices']]
    for anim in doc['animations']:
        for smp in anim['samplers']:
            smp['input'] = acc_map[smp['input']]
            smp['output'] = acc_map[smp['output']]
    doc['accessors'] = accessors
    doc['bufferViews'] = views
    doc['buffers'] = [{'byteLength': len(new_bin)}]
    write_glb(dst, doc, bytes(new_bin))
    print('%s: %d clips, %d bytes' % (dst, len(doc['animations']), len(new_bin)))


if __name__ == '__main__':
    if len(sys.argv) not in (4, 5):
        sys.exit(__doc__)
    main(sys.argv[1], sys.argv[2], sys.argv[3], len(sys.argv) == 5 and sys.argv[4] == 'nofingers')
