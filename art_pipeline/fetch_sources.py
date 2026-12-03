"""Download the raw Mixamo-rig sources listed in sources.json into ./raw and verify their hashes."""
import hashlib, json, pathlib, urllib.request

root = pathlib.Path(__file__).resolve().parent
out = root / "raw"
out.mkdir(exist_ok=True)
for f in json.loads((root / "sources.json").read_text())["files"]:
    target = out / f["name"]
    if not target.exists():
        urllib.request.urlretrieve(f["url"], target)
    digest = hashlib.sha256(target.read_bytes()).hexdigest()
    assert digest == f["sha256"], f"{f['name']}: hash mismatch"
    print("ok", f["name"])
