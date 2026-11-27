#!/usr/bin/env python3
"""Project integrity verifier for Gas Empire: Idle Tycoon (Godot 4)."""
import json
import os
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def check_json_files() -> list[str]:
    errors: list[str] = []
    data_dir = ROOT / "data"
    loaded: dict[str, dict] = {}
    for p in sorted(data_dir.rglob("*.json")):
        try:
            loaded[str(p.relative_to(ROOT)).replace("\\", "/")] = json.loads(p.read_text(encoding="utf-8"))
        except Exception as exc:
            errors.append(f"Invalid JSON {p}: {exc}")

    vi = loaded.get("data/localization/vi.json", {})
    en = loaded.get("data/localization/en.json", {})
    vi_keys = set(vi.keys())
    en_keys = set(en.keys())
    for k in sorted(vi_keys - en_keys):
        errors.append(f"Localization key missing in en.json: {k}")
    for k in sorted(en_keys - vi_keys):
        errors.append(f"Localization key missing in vi.json: {k}")

    # Cross-check stage references
    stage1 = loaded.get("data/stages/stage_1.json", {})
    upgs = {u["id"]: u for u in loaded.get("data/upgrades/upgrades.json", {}).get("upgrades", [])}
    vehs = {v["id"]: v for v in loaded.get("data/vehicles/vehicles.json", {}).get("vehicles", [])}
    evts = {e["id"]: e for e in loaded.get("data/events/events.json", {}).get("events", [])}

    for uid in stage1.get("upgrade_ids", []):
        if uid not in upgs:
            errors.append(f"stage_1 references missing upgrade: {uid}")
        else:
            for kfield in ("name_key", "desc_key"):
                if upgs[uid][kfield] not in vi_keys:
                    errors.append(f"Upgrade {uid} missing loc key: {upgs[uid][kfield]}")

    for vid in stage1.get("vehicle_ids", []):
        if vid not in vehs:
            errors.append(f"stage_1 references missing vehicle: {vid}")
        elif vehs[vid]["name_key"] not in vi_keys:
            errors.append(f"Vehicle {vid} missing loc key: {vehs[vid]['name_key']}")

    for eid in stage1.get("event_ids", []):
        if eid not in evts:
            errors.append(f"stage_1 references missing event: {eid}")
        else:
            for kfield in ("name_key", "desc_key"):
                if evts[eid][kfield] not in vi_keys:
                    errors.append(f"Event {eid} missing loc key: {evts[eid][kfield]}")

    # Check prestige skills
    skills_doc = loaded.get("data/prestige/skills.json", {})
    for br in skills_doc.get("branches", []):
        if br["name_key"] not in vi_keys:
            errors.append(f"Branch missing loc key: {br['name_key']}")
        nodes = br.get("nodes", [])
        if len(nodes) < 4:
            errors.append(f"Branch {br['id']} has fewer than 4 nodes ({len(nodes)})")
        for nd in nodes:
            for kfield in ("name_key", "desc_key"):
                if nd[kfield] not in vi_keys:
                    errors.append(f"Skill {nd['id']} missing loc key: {nd[kfield]}")

    # Check missions
    mis_doc = loaded.get("data/missions/missions.json", {})
    for group in ("missions", "achievements"):
        for item in mis_doc.get(group, []):
            if item["name_key"] not in vi_keys:
                errors.append(f"Mission/Ach {item['id']} missing loc key: {item['name_key']}")

    # Check city branches JSON & localization keys
    br_doc = loaded.get("data/city/branches.json", {})
    for br in br_doc.get("branches", []):
        for kfield in ("name_key", "district_key", "desc_key"):
            if br[kfield] not in vi_keys:
                errors.append(f"Branch {br['id']} missing loc key: {br[kfield]}")

    # Check font glyph coverage and strict BMFont syntax (no spaces after '=')
    fnt_path = ROOT / "assets/fonts/pixel_vi.fnt"
    if fnt_path.exists():
        fnt_text = fnt_path.read_text(encoding="utf-8")
        if re.search(r"char\s+.*=\s+", fnt_text):
            errors.append("pixel_vi.fnt contains whitespace after '=' which breaks Godot 4 BMFont parser!")
        fnt_ids = {int(m.group(1)) for m in re.finditer(r"char id=(\d+)", fnt_text)}
        missing_chars: set[str] = set()
        for loc_dict in (vi, en):
            for text in loc_dict.values():
                for ch in str(text):
                    if ch in ("\n", "\r", "\t"):
                        continue
                    if ord(ch) not in fnt_ids:
                        missing_chars.add(ch)
        if missing_chars:
            errors.append(f"pixel_vi.fnt missing glyphs used in localization: {''.join(sorted(missing_chars))}")
        else:
            print(f"[OK] Verified pixel_vi.fnt covers 100% of characters in vi.json & en.json ({len(fnt_ids)} glyphs).")

    # Check icon & vehicle sprite existence
    for uid, u in upgs.items():
        ip = ROOT / f"assets/sprites/ui/{u['icon']}.png"
        if not ip.exists():
            errors.append(f"Upgrade {uid} missing icon sprite: {ip.relative_to(ROOT)}")
    for eid, e in evts.items():
        ip = ROOT / f"assets/sprites/ui/{e['icon']}.png"
        if not ip.exists():
            errors.append(f"Event {eid} missing icon sprite: {ip.relative_to(ROOT)}")
    for vid, v in vehs.items():
        prefixes = [v["sprite_prefix"]]
        if v.get("alt_sprite_prefix"):
            prefixes.append(v["alt_sprite_prefix"])
        for pref in prefixes:
            for f in range(1, int(v.get("frames", 4)) + 1):
                vp = ROOT / f"assets/sprites/vehicles/{pref}_run_0{f}.png"
                if not vp.exists():
                    errors.append(f"Vehicle {vid} missing sprite frame: {vp.relative_to(ROOT)}")

    print(f"[OK] Checked {len(loaded)} JSON files, {len(vi_keys)} localization keys.")
    return errors


def check_gdscripts(strict_assets: bool = False) -> list[str]:
    errors: list[str] = []
    # Read autoload names from project.godot
    proj_text = (ROOT / "project.godot").read_text(encoding="utf-8")
    autoloads: dict[str, str] = {}
    in_autoload = False
    for line in proj_text.splitlines():
        if line.strip() == "[autoload]":
            in_autoload = True
            continue
        if line.startswith("[") and in_autoload:
            in_autoload = False
        if in_autoload and "=" in line:
            name, rhs = line.split("=", 1)
            path = rhs.strip().strip('"').lstrip("*")
            autoloads[name.strip()] = path

    for name, res_path in autoloads.items():
        disk_path = ROOT / res_path.replace("res://", "")
        if not disk_path.exists():
            errors.append(f"Autoload {name} target missing: {res_path}")
        else:
            txt = disk_path.read_text(encoding="utf-8")
            if re.search(rf"^class_name\s+{re.escape(name)}\b", txt, re.M):
                errors.append(f"Autoload {name} must NOT declare conflicting class_name {name}")

    gd_files = sorted(ROOT.rglob("*.gd"))
    res_pattern = re.compile(r'"(res://[^"%{}]+)"')
    for gd in gd_files:
        txt = gd.read_text(encoding="utf-8")
        # Check res:// references
        for m in res_pattern.finditer(txt):
            rpath = m.group(1)
            if rpath.endswith("/"):
                continue
            target = ROOT / rpath.replace("res://", "")
            if not target.exists():
                if not strict_assets and (rpath.startswith("res://assets/") or rpath.startswith("res://scenes/")):
                    continue
                errors.append(f"{gd.relative_to(ROOT)} references missing file: {rpath}")
        # Check for long hardcoded get_node paths
        if re.search(r'get_node\s*\(\s*"[^"]*/[^"]*/', txt):
            errors.append(f"{gd.relative_to(ROOT)} uses deep hardcoded get_node() path")

    # Check .tscn ext_resource paths, load_steps, and @onready $NodePath bindings
    tscn_files = sorted(ROOT.rglob("*.tscn"))
    ext_pat = re.compile(r'path="(res://[^"]+)"')
    for tscn in tscn_files:
        txt = tscn.read_text(encoding="utf-8")
        for m in ext_pat.finditer(txt):
            rpath = m.group(1)
            target = ROOT / rpath.replace("res://", "")
            if not target.exists():
                errors.append(f"{tscn.relative_to(ROOT)} references missing resource: {rpath}")
        exts = len(re.findall(r"^\[ext_resource ", txt, re.M))
        subs = len(re.findall(r"^\[sub_resource ", txt, re.M))
        m_ls = re.search(r"load_steps=(\d+)", txt)
        if m_ls:
            expected_ls = exts + subs + 1
            if int(m_ls.group(1)) != expected_ls:
                errors.append(f"{tscn.relative_to(ROOT)}: load_steps={m_ls.group(1)} != {expected_ls}")
        nodes: set[str] = set()
        for nm_m in re.finditer(r'^\[node name="([^"]+)"(?:[^\]]*parent="([^"]*)")?', txt, re.M):
            nm, par = nm_m.group(1), nm_m.group(2)
            if par is None:
                continue
            nodes.add(nm if par == "." else f"{par}/{nm}")
        m_scr = re.search(r'\[ext_resource type="Script" path="res://([^"]+)" id="1"\]', txt)
        if m_scr:
            gd = ROOT / m_scr.group(1)
            if gd.exists():
                gd_txt = gd.read_text(encoding="utf-8")
                for m_on in re.finditer(r"@onready\s+var\s+\w+[^=]*=\s*\$([A-Za-z0-9_/]+)", gd_txt):
                    np = m_on.group(1)
                    if np not in nodes:
                        errors.append(f"{gd.relative_to(ROOT)} @onready ${np} not found in {tscn.relative_to(ROOT)}")

    print(f"[OK] Checked {len(gd_files)} GDScript files and {len(tscn_files)} scenes (all load_steps & @onready paths verified).")
    return errors


def main() -> int:
    strict = "--strict-assets" in sys.argv
    errors = check_json_files() + check_gdscripts(strict_assets=strict)
    if errors:
        print("ERRORS FOUND:")
        for e in errors:
            print("  -", e)
        return 1
    print("ALL CHECKS PASSED!")
    return 0


if __name__ == "__main__":
    sys.exit(main())
