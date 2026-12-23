#!/usr/bin/env python3
"""Merge Codex operator motion clips into each look GLB (PRUEBA).
Source: operator_review/ (60503a6, isolated preview). Looks share the exact
42-bone node order of Operator_motion.glb, so animation channels keep their
node indices; only buffer/accessor indices are remapped.
Run from repo root: python3 characters/operator/make_operator_glbs.py
"""
import json, struct, os

ROOT = os.path.join(os.path.dirname(__file__), "..", "..")
SRC = os.path.join(ROOT, "operator_review")
OUT = os.path.dirname(__file__)
LOOKS = {
    "operator_sand": "0_TacticalSand.glb",
    "operator_black": "1_NightBlack.glb",
    "operator_gray": "2_UrbanGray.glb",
    "operator_olive": "3_OliveOperator.glb",
    "operator_street": "4_StreetTactical.glb",
}
CLIPS = ["idle", "lobby_idle", "aim_idle", "walk_forward", "run_forward",
         "strafe_left", "strafe_right", "shoot_pistol", "reload_pistol",
         "flinch_back", "hit_front", "melee", "throw_grenade", "open_door",
         "buy_weapon", "use_mystery_box", "enter_downed", "downed_idle",
         "revive_teammate", "death_front"]

def load(path):
    d = open(path, "rb").read()
    assert d[:4] == b"glTF"
    jlen = struct.unpack("<I", d[12:16])[0]
    j = json.loads(d[20:20 + jlen])
    off = 20 + jlen
    blen = struct.unpack("<I", d[off:off + 4])[0]
    assert d[off + 4:off + 8] == b"BIN\x00"
    return j, d[off + 8:off + 8 + blen]

def save(path, j, buf):
    js = json.dumps(j, separators=(",", ":")).encode()
    js += b" " * ((4 - len(js) % 4) % 4)
    buf = buf + b"\x00" * ((4 - len(buf) % 4) % 4)
    total = 12 + 8 + len(js) + 8 + len(buf)
    with open(path, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, total))
        f.write(struct.pack("<I4s", len(js), b"JSON")); f.write(js)
        f.write(struct.pack("<I4s", len(buf), b"BIN\x00")); f.write(buf)

motion, mbuf = load(os.path.join(SRC, "Operator_motion.glb"))
by_name = {a["name"]: a for a in motion["animations"]}
missing = [c for c in CLIPS if c not in by_name]
assert not missing, missing

for out_id, src_name in LOOKS.items():
    j, buf = load(os.path.join(SRC, src_name))
    assert [n.get("name") for n in j["nodes"]][:-2] == \
           [n.get("name") for n in motion["nodes"]][:-2], src_name
    base_bv, base_acc = len(j["bufferViews"]), len(j["accessors"])
    # Append only bufferViews/accessors the chosen clips reference.
    used_bv, bv_map, acc_map = [], {}, {}
    for clip in CLIPS:
        for s in by_name[clip]["samplers"]:
            for key in ("input", "output"):
                acc_i = s[key]
                if acc_i in acc_map:
                    continue
                acc = dict(motion["accessors"][acc_i])
                bv_i = acc["bufferView"]
                if bv_i not in bv_map:
                    bv = dict(motion["bufferViews"][bv_i])
                    start = bv.get("byteOffset", 0)
                    chunk = mbuf[start:start + bv["byteLength"]]
                    pad = (4 - len(buf) % 4) % 4
                    buf += b"\x00" * pad
                    bv["byteOffset"] = len(buf)
                    buf += chunk
                    bv_map[bv_i] = base_bv + len(used_bv)
                    used_bv.append(bv)
                acc["bufferView"] = bv_map[bv_i]
                acc_map[acc_i] = base_acc + len(acc_map)
                j["accessors"].append(acc)
    j["bufferViews"].extend(used_bv)
    j["buffers"][0]["byteLength"] = len(buf)
    j["animations"] = []
    for clip in CLIPS:
        a = by_name[clip]
        j["animations"].append({
            "name": clip,
            "samplers": [{"input": acc_map[s["input"]],
                          "output": acc_map[s["output"]],
                          **({"interpolation": s["interpolation"]}
                             if "interpolation" in s else {})}
                         for s in a["samplers"]],
            "channels": a["channels"],
        })
    out = os.path.join(OUT, out_id + ".glb")
    save(out, j, buf)
    print(out_id, os.path.getsize(out), "bytes", len(CLIPS), "clips")
