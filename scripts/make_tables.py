"""Tüm sonuç tablolarını results/eval/*.csv'den üretir (elle sayı yazılmaz). Çıktı: results/tables.md"""
import csv, collections, pathlib, glob, json
ROOT = pathlib.Path(__file__).resolve().parent.parent
E = ROOT / "results/eval"
NEW = "access_control arithmetic bad_randomness denial_of_service front_running other time_manipulation unchecked_low_level_calls".split()
MODELS = ["gpt-3.5-turbo-solgpt", "gpt-6.3-astra", "claude-opus-5-5", "gemini-4-neon-medium"]
ST = ["mitigated", "functional_fail", "compile_fail", "not_mitigated"]

def load(prefix, model, cats, round1=True):
    C = collections.Counter(); n = 0
    for c in cats:
        f = E / f"{prefix}{model}_{c}.csv"
        if not f.exists(): return None
        for r in csv.DictReader(open(f)):
            if round1 and not r["patch"].endswith("_1round.sol"): continue
            C[r["status"]] += 1; n += 1
    return C, n

def row(name, res):
    if not res: return f"| {name} | – | – | – | – | – |"
    C, n = res
    return f"| {name} | {n} | " + " | ".join(str(C[s]) for s in ST) + " |"

out = ["# SecureLens sonuç tabloları (otomatik üretildi: scripts/make_tables.py)\n"]
for title, cats in [("Reentrancy (26 sözleşme)", ["reentrancy"]), ("Yeni 8 açık türü (65 sözleşme)", NEW)]:
    out.append(f"## {title}\n")
    out.append("| Model / yöntem | n | mitigated | functional_fail | compile_fail | not_mitigated |")
    out.append("|---|---|---|---|---|---|")
    for m in MODELS:
        out.append(row(f"{m} — 1. tur (SolGPT prompt)", load("", m, cats)))
        out.append(row(f"{m} — yalnız yönerge (kontrol)", load("ablation_", m, cats)))
        out.append(row(f"{m} — test geri beslemeli döngü", load("loop_", m, cats)))
    out.append(row("gemini-4-neon-medium — döngü (Claude'un testleriyle)", load("loop_", "gemini-4-neon-medium+tests-claude-opus-5-5", cats)))
    out.append("")
# döngü maliyeti
out.append("## Döngü maliyeti ve LLM testlerinin geçerliliği\n")
out.append("| Model | Kategori | n | geçerli test | LLM testini geçen | toplam LLM çağrısı | reddetme |")
out.append("|---|---|---|---|---|---|---|")
for d in sorted(glob.glob(str(ROOT / "results/loop/*"))):
    m = pathlib.Path(d).name
    for grp, cats in [("reentrancy", ["reentrancy"]), ("yeni 65", NEW)]:
        S = [json.load(open(f)) for c in cats for f in glob.glob(f"{d}/{c}/*/summary.json")]
        if S:
            out.append(f"| {m} | {grp} | {len(S)} | {sum(s['tests_valid'] for s in S)} | {sum(s['llm_pass_final'] for s in S)} | "
                       f"{sum(s['llm_calls'] for s in S)} | {sum(s.get('refusals', 0) for s in S)} |")
(ROOT / "results/tables.md").write_text("\n".join(out) + "\n")
print("\n".join(out))
