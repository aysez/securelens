"""Eşleştirilmiş karşılaştırmalar (kesin McNemar) ve döngü tanılamaları. Çıktı: results/stats.md
Aynı sözleşmede iki kolun sonucu karşılaştırılır (mitigated / değil); yalnız iki kolda da değerlendirilmiş sözleşmeler sayılır."""
import csv, json, glob, math, pathlib, collections
ROOT = pathlib.Path(__file__).resolve().parent.parent
NEW = "access_control arithmetic bad_randomness denial_of_service front_running other time_manipulation unchecked_low_level_calls".split()
MODELS = [("gpt-6.3-astra", "gpt-6.3-astra", "GPT-6.3 Astra"), ("claude-opus-5-5", "claude-opus-5-5", "Claude Opus 5.5"),
          ("gemini-4-neon-medium", "gemini-4-neon-medium+tests-claude-opus-5-5", "Gemini 4 Neon*")]
GROUPS = [("Reentrancy (26)", ["reentrancy"]), ("Yeni 65", NEW), ("Tümü (91)", ["reentrancy"] + NEW)]

def ev(prefix, model, cat, full=False):
    f = ROOT / f"results/eval/{prefix}{model}_{cat}.csv"
    if not f.exists(): return {}
    return {r["contract"]: (r["status"] if full else r["status"] == "mitigated")
            for r in csv.DictReader(open(f)) if r["patch"].endswith("_1round.sol")}

def mcnemar(b, c):  # iki yönlü kesin binom testi
    n = b + c
    if n == 0: return 1.0
    return min(1.0, 2 * sum(math.comb(n, i) for i in range(min(b, c) + 1)) / 2 ** n)

out = ["# Eşleştirilmiş karşılaştırmalar ve döngü tanılamaları (otomatik: scripts/make_stats.py)\n",
       "\\* Gemini döngüsü Claude'un testleriyle koştu.\n",
       "## Kesin McNemar testi\n",
       "b = yalnız A'da engellenen, c = yalnız B'de engellenen sözleşme sayısı.\n",
       "| Model | Küme | A → B | b | c | p |", "|---|---|---|---|---|---|"]
for m, lm, label in MODELS:
    for g, cats in GROUPS:
        for (pa, ma), (pb, mb), nm in [(("", m), ("ablation_", m), "1. tur → yalnız yönerge"),
                                       (("", m), ("loop_", lm), "1. tur → döngü"),
                                       (("ablation_", m), ("loop_", lm), "yalnız yönerge → döngü")]:
            b = c = 0
            for cat in cats:
                A, B = ev(pa, ma, cat), ev(pb, mb, cat)
                for k in A.keys() & B.keys():
                    b += A[k] and not B[k]; c += B[k] and not A[k]
            out.append(f"| {label} | {g} | {nm} | {b} | {c} | {mcnemar(b, c):.4f} |")

out += ["\n## Döngü tanılamaları\n",
        "| Model | Küme | geçerli test yok | 0. turda LLM testini geçti | onarım turu gerekti | LLM testi geçti ama hakem: functional_fail | LLM testi geçti ama hakem: not_mitigated |",
        "|---|---|---|---|---|---|---|"]
for m, lm, label in MODELS:
    for g, cats in GROUPS[:2]:
        C = collections.Counter()
        for cat in cats:
            ref = ev("loop_", lm, cat, full=True)
            for f in glob.glob(str(ROOT / f"results/loop/{lm}/{cat}/*/summary.json")):
                s = json.load(open(f))
                if not s["tests_valid"]: C["notest"] += 1; continue
                C["iter0" if s["history"] and s["history"][0]["llm_pass"] else "repair"] += 1
                if s["llm_pass_final"] and ref.get(s["contract"]) in ("functional_fail", "not_mitigated"):
                    C[ref[s["contract"]]] += 1
        out.append(f"| {label} | {g} | {C['notest']} | {C['iter0']} | {C['repair']} | {C['functional_fail']} | {C['not_mitigated']} |")
(ROOT / "results/stats.md").write_text("\n".join(out) + "\n")
print("\n".join(out))
