"""Açık türü bazında sonuçlar, Slither kapsamı ve derlenmeyen yamaların pragma dağılımı. Çıktı: results/types.md
Yalnız mevcut sonuçları okur; model ya da hakem çağırmaz."""
import collections, csv, json, pathlib, re
from gen_solgpt_prompt import SOLGPT, contracts_with_exploits

ROOT = pathlib.Path(__file__).resolve().parent.parent
CATS = ("reentrancy access_control arithmetic bad_randomness denial_of_service front_running other "
        "time_manipulation unchecked_low_level_calls").split()
MODELS = [("gpt-6.3-astra", "gpt-6.3-astra", "GPT"), ("claude-opus-5-5", "claude-opus-5-5", "Claude"),
          ("gemini-4-neon-medium", "gemini-4-neon-medium+tests-claude-opus-5-5", "Gemini")]


def rows(prefix, model, cat):
    with open(ROOT / f"results/eval/{prefix}{model}_{cat}.csv") as f:
        return [r for r in csv.DictReader(f) if r["patch"].endswith("_1round.sol")]


def cell(prefix, model, cat):
    r = rows(prefix, model, cat)
    return f"{sum(x['status'] == 'mitigated' for x in r)}/{len(r)}"


def slither_findings(cat, name):
    f = SOLGPT / cat / name / f"{name}_vulns_Medium.json"
    v = json.load(open(f)) if f.exists() else []
    if isinstance(v, dict):
        v = v.get("results", {}).get("detectors", [])
    return {d["check"] for d in v if d.get("impact") in ("High", "Medium")}


out = ["# Açık türü bazında sonuçlar (otomatik: scripts/make_types.py)\n",
       "Hücreler: saldırısı engellenen / değerlendirilen. Sıra: 1. tur, yalnız yönerge, döngü.\n",
       "| Tür | gpt-3.5 | " + " | ".join(f"{l} {k}" for _, _, l in MODELS for k in ("1. tur", "yönerge", "döngü")) + " |",
       "|---" * (2 + 3 * len(MODELS)) + "|"]
for c in CATS:
    out.append(f"| {c} | {cell('', 'gpt-3.5-turbo-solgpt', c)} | " +
               " | ".join(x for m, lm, _ in MODELS for x in (cell("", m, c), cell("ablation_", m, c), cell("loop_", lm, c))) + " |")

out += ["\n## Slither girdisi (High/Medium bulgular, istemde kullanılan)\n",
        "| Tür | sözleşme | bulgusu olmayan | en sık kurallar |", "|---|---|---|---|"]
for c in CATS:
    names = list(contracts_with_exploits(c)); cnt = collections.Counter(); none = 0
    for n in names:
        s = slither_findings(c, n); none += not s; cnt.update(s)
    out.append(f"| {c} | {len(names)} | {none} | " + (", ".join(f"{k} ({v})" for k, v in cnt.most_common(3)) or "–") + " |")

out += ["\n## Derlenmeyen 1. tur yamalarında pragma\n", "| Model | compile_fail | pragma 0.5 ve üstü |", "|---|---|---|"]
for m, _, label in MODELS:
    n = up = 0
    for c in CATS:
        for r in rows("", m, c):
            if r["status"] == "compile_fail":
                n += 1
                t = (ROOT / "results/patches" / m / c / r["contract"] / r["patch"]).read_text()
                up += not re.search(r"pragma solidity[^;\n]*0\.4\.", t)
    out.append(f"| {label} | {n} | {up} |")
(ROOT / "results/types.md").write_text("\n".join(out) + "\n")
print("\n".join(out))
