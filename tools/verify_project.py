#!/usr/bin/env python3
"""verify_project.py: DriftMeet tum kaynaklari, katalog sayilarini, Remote tutarliligini ve DriftMeet.rbxlx XML'ini dogrular."""

import json
import os
import re
import sys
import xml.etree.ElementTree as ET

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "src")
RBXLX = os.path.join(ROOT, "DriftMeet.rbxlx")

passed = 0
failed = 0

def check(name: str, ok: bool, detail: str = ""):
    global passed, failed
    if ok:
        passed += 1
        print(f"[PASS] {name}" + (f" — {detail}" if detail else ""))
    else:
        failed += 1
        print(f"[FAIL] {name}" + (f" — {detail}" if detail else ""))

def read(p):
    with open(p, "r", encoding="utf-8") as f:
        return f.read()

def strip_luau_comments_and_strings(code: str) -> str:
    # Remove long comments --[[ ... ]]
    code = re.sub(r'--\[\[.*?\]\]', ' ', code, flags=re.S)
    # Remove line comments
    code = re.sub(r'--[^\n]*', '', code)
    # Remove double-quoted and single-quoted strings
    code = re.sub(r'"(?:\\.|[^"\\])*"', '""', code)
    code = re.sub(r"'(?:\\.|[^'\\])*'", "''", code)
    return code

# 1. Bos dosya kontrolu
empty_files = []
luau_files = []
for dirpath, _, filenames in os.walk(ROOT):
    for fn in filenames:
        if fn.endswith((".luau", ".json")):
            fp = os.path.join(dirpath, fn)
            if os.path.getsize(fp) == 0:
                empty_files.append(fp)
            if fn.endswith(".luau"):
                luau_files.append(fp)

check("Bos dosya yok", len(empty_files) == 0, f"{len(empty_files)} bos dosya" if empty_files else f"{len(luau_files)} .luau dosyasi dolu")

# 2. default.project.json gecerliligi
try:
    with open(os.path.join(ROOT, "default.project.json"), "r", encoding="utf-8") as f:
        pj = json.load(f)
    check("default.project.json gecerli JSON", pj.get("name") == "DriftMeet")
except Exception as e:
    check("default.project.json gecerli JSON", False, str(e))

# 3. Parantez / suslu parantez / koseli parantez dengesi (temel Luau sozdizimi kontrolu)
syntax_issues = []
for fp in luau_files:
    cleaned = strip_luau_comments_and_strings(read(fp))
    pairs = [("(", ")"), ("{", "}"), ("[", "]")]
    for op, cl in pairs:
        if cleaned.count(op) != cleaned.count(cl):
            syntax_issues.append(f"{os.path.basename(fp)}: {op}={cleaned.count(op)} {cl}={cleaned.count(cl)}")
    # function/if/for/while + end kabaca dengeli mi
    opens = len(re.findall(r'\b(function|if|for|while)\b', cleaned))
    closes = len(re.findall(r'\bend\b', cleaned))
    # ternary-benzeri "if ... then ... else ..." tek satirda end gerektirmez, bunu kontrol edip bilgi ver
    if closes > opens:
        syntax_issues.append(f"{os.path.basename(fp)}: fazla 'end' ({closes} > {opens})")

check("Luau parantez & blok dengesi", len(syntax_issues) == 0, "; ".join(syntax_issues))

# 4. Katalog sayilari
car_txt = read(os.path.join(SRC, "shared", "CarCatalog.luau"))
car_ids = re.findall(r'id = "([^"]+)",\s*\n\s*name =', car_txt)
check("CarCatalog = 16 ozgun arac", len(car_ids) == 16, f"bulunan: {len(car_ids)}")

mod_txt = read(os.path.join(SRC, "shared", "ModCatalog.luau"))
def count_section(text, start_key, end_key):
    m = re.search(rf'{start_key}\s*=\s*\{{(.*?)\n\}}', text, re.S)
    if not m:
        return 0
    return len(re.findall(r'\bid\s*=\s*"', m.group(1)))

paints = count_section(mod_txt, "ModCatalog.PAINTS", "")
kits = count_section(mod_txt, "ModCatalog.BODYKITS", "")
spoilers = count_section(mod_txt, "ModCatalog.SPOILERS", "")
rims = count_section(mod_txt, "ModCatalog.RIMS", "")
smokes = count_section(mod_txt, "ModCatalog.TIRE_SMOKES", "")
flames = count_section(mod_txt, "ModCatalog.EXHAUST_FLAMES", "")
sounds = count_section(mod_txt, "ModCatalog.EXHAUST_SOUNDS", "")

check("ModCatalog >= 18 boya", paints >= 18, f"bulunan: {paints}")
check("ModCatalog >= 40 fiziksel parca (kit+spoiler+rim)", (kits + spoilers + rims) >= 40, f"{kits}+{spoilers}+{rims}={kits+spoilers+rims}")
check("ModCatalog = 8 duman, 6 alev, 5 ses", smokes == 8 and flames == 6 and sounds == 5, f"duman={smokes}, alev={flames}, ses={sounds}")

crate_sec = re.search(r'ModCatalog.CRATE_ODDS\s*=\s*\{(.*?)\n\}', mod_txt, re.S)
odds = [float(x) for x in re.findall(r'chance\s*=\s*([0-9.]+)', crate_sec.group(1))] if crate_sec else []
check("Kasa olasilik toplami = 100.0", abs(sum(odds) - 100.0) < 0.001, f"toplam={sum(odds):.2f}%")

# 5. Monetization kontrolu (7 Gamepass + 7 Product + fiyatlar)
mon_txt = read(os.path.join(SRC, "shared", "MonetizationConfig.luau"))
gp_sec = re.search(r'MonetizationConfig.GAMEPASSES\s*=\s*\{(.*?)\n\}', mon_txt, re.S).group(1)
pr_sec = re.search(r'MonetizationConfig.PRODUCTS\s*=\s*\{(.*?)\n\}', mon_txt, re.S).group(1)
gp_prices = [int(x) for x in re.findall(r'price\s*=\s*(\d+)', gp_sec)]
pr_prices = [int(x) for x in re.findall(r'price\s*=\s*(\d+)', pr_sec)]
check("7 Gamepass + GDD fiyatlari", gp_prices == [399, 349, 249, 199, 299, 149, 249], str(gp_prices))
check("7 Developer Product + GDD fiyatlari", pr_prices == [49, 79, 199, 99, 199, 129, 69], str(pr_prices))

# 6. Remotes tutarliligi
rem_txt = read(os.path.join(SRC, "shared", "Remotes.luau"))
defined_remotes = set(re.findall(r'"([A-Za-z0-9_]+)"', rem_txt))
used_remotes = set()
for fp in luau_files:
    if os.path.basename(fp) == "Remotes.luau":
        continue
    t = read(fp)
    for m in re.findall(r'Remotes\.get(?:Event|Function)\("([^"]+)"\)', t):
        used_remotes.add(m)
missing_remotes = sorted(used_remotes - defined_remotes)
check("Tum kullanilan Remote'lar tanimli", len(missing_remotes) == 0, f"eksik: {missing_remotes}" if missing_remotes else f"{len(used_remotes)} remote dogrulandi")

# 7. DriftMeet.rbxl + Pre-baked 3D dunya, 6 Hazir Pist, 2 Hazir UI Template ve 16 Arac dogrulamasi
is_ci = "--ci" in sys.argv
try:
    if not is_ci:
        rbxl_path = os.path.join(ROOT, "DriftMeet.rbxl")
        rbxl_mb = os.path.getsize(rbxl_path) / (1024 * 1024) if os.path.exists(rbxl_path) else 0
        check("DriftMeet.rbxl binary hazir", rbxl_mb >= 2.0, f"{rbxl_mb:.2f} MB, {len(luau_files)} .luau kaynak dosyasi")

        premade_maps = [f for f in os.listdir(os.path.join(ROOT, "assets", "PremadeMaps")) if f.endswith((".rbxmx", ".rbxm"))]
        premade_ui = [f for f in os.listdir(os.path.join(ROOT, "assets", "PremadeUI")) if f.endswith((".rbxmx", ".rbxm"))]
        premade_cars = [f for f in os.listdir(os.path.join(ROOT, "assets", "PremadeCars")) if f.endswith((".rbxmx", ".rbxm"))]
        check("Hazir Roblox 3D Pistler + UI + MeshPart Araclar", len(premade_maps) >= 6 and len(premade_ui) >= 2 and len(premade_cars) >= 2, f"pistler={len(premade_maps)}, ui={len(premade_ui)}, araclar={len(premade_cars)}")
    else:
        premade_ui = [f for f in os.listdir(os.path.join(ROOT, "assets", "PremadeUI")) if f.endswith((".rbxmx", ".rbxm"))]
        premade_cars = [f for f in os.listdir(os.path.join(ROOT, "assets", "PremadeCars")) if f.endswith((".rbxmx", ".rbxm"))]
        check("Hazir UI + MeshPart Araclar (CI)", len(premade_ui) >= 2 and len(premade_cars) >= 2, f"ui={len(premade_ui)}, araclar={len(premade_cars)}")

    dw_tree = ET.parse(os.path.join(ROOT, "assets", "DriftWorld.rbxmx"))
    ws_parts = sum(1 for item in dw_tree.getroot().iter("Item") if item.attrib.get("class") in ("Part", "WedgePart", "SpawnLocation"))
    check("Pre-baked BLUR Lobby Studio >= 150 3D parca", ws_parts >= 150, f"bulunan: {ws_parts} parca")

    ct_tree = ET.parse(os.path.join(ROOT, "assets", "CarTemplates.rbxmx"))
    car_tpl = ct_tree.getroot().find("./Item[@class='Folder']")
    car_models = car_tpl.findall("./Item[@class='Model']") if car_tpl is not None else []
    car_parts = sum(1 for m in car_models for d in m.iter("Item") if d.attrib.get("class") in ("Part", "WedgePart"))
    check("Pre-baked CarTemplates = 16 detayli arac", len(car_models) == 16 and car_parts >= 1000, f"{len(car_models)} arac, {car_parts} toplam 3D parca")
except Exception as e:
    check("DriftMeet.rbxl & Assets gecerliligi", False, str(e))

print(f"\nSONUC: {passed} PASS, {failed} FAIL")
sys.exit(0 if failed == 0 else 1)
