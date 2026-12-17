"""Rapor grafiklerini results/eval/*.csv ve results/loop/*/summary.json'dan üretir (elle sayı yazılmaz).
Çıktı: results/figures/*.png (+ .svg). Kullanım: python3 scripts/make_figures.py"""
import csv, collections, pathlib, glob, json
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

ROOT = pathlib.Path(__file__).resolve().parent.parent
E = ROOT / "results/eval"
OUT = ROOT / "results/figures"; OUT.mkdir(parents=True, exist_ok=True)
NEW = "access_control arithmetic bad_randomness denial_of_service front_running other time_manipulation unchecked_low_level_calls".split()
ST = ["mitigated", "functional_fail", "compile_fail", "not_mitigated"]
ST_TR = {"mitigated": "Saldırı engellendi (mitigated)", "functional_fail": "İşlev bozuldu (functional_fail)",
         "compile_fail": "Derlenmedi (compile_fail)", "not_mitigated": "Saldırı sürüyor (not_mitigated)"}
# dataviz varsayılan kategorik palet, sabit sıra (validate_palette.js: light modda tüm kontroller PASS)
C4 = ["#257de0", "#f47230", "#00b894", "#f2a600"]
TXT, TXT2, GRID = "#191919", "#666666", "#e6e6e6"
MODELS = [("gpt-6.3-astra", "GPT-6.3 Astra"), ("claude-opus-5-5", "Claude Opus 5.5"), ("gemini-4-neon-medium", "Gemini 4 Neon")]
GEM_LOOP = "gemini-4-neon-medium+tests-claude-opus-5-5"
METHODS = [("", "1. tur (SolGPT istemi)"), ("ablation_", "Yalnız yönerge (kontrol)"), ("loop_", "Test geri beslemeli döngü")]

plt.rcParams.update({"font.family": "Helvetica", "font.size": 10, "axes.edgecolor": TXT2, "axes.labelcolor": TXT,
                     "xtick.color": TXT2, "ytick.color": TXT2, "axes.spines.top": False, "axes.spines.right": False})

def load(prefix, model, cats):
    C = collections.Counter(); n = 0
    for c in cats:
        f = E / f"{prefix}{model}_{c}.csv"
        if not f.exists(): return None
        for r in csv.DictReader(open(f)):
            if not r["patch"].endswith("_1round.sol"): continue
            C[r["status"]] += 1; n += 1
    return C, n

def loop_model(m):  # Gemini döngüsü Claude'un testleriyle koştu
    return GEM_LOOP if m == "gemini-4-neon-medium" else m

def save(fig, name):
    for ext in ("png", "svg"):
        fig.savefig(OUT / f"{name}.{ext}", dpi=200, bbox_inches="tight", facecolor="white")
    plt.close(fig)

# --- Şekil 1: yöntem karşılaştırması (mitigated oranı) ---
fig, axes = plt.subplots(1, 2, figsize=(11, 4.2), sharey=True)
for ax, (title, cats) in zip(axes, [("Reentrancy (26 sözleşme)", ["reentrancy"]), ("Yeni 8 açık türü (65 sözleşme)", NEW)]):
    groups = [("gpt-3.5-turbo-solgpt", "gpt-3.5\n(SolGPT, makale)")] + MODELS
    w = 0.26
    for gi, (m, label) in enumerate(groups):
        for mi, (pre, mname) in enumerate(METHODS):
            res = load(pre, loop_model(m) if pre == "loop_" else m, cats)
            if not res: continue
            C, n = res
            pct = 100 * C["mitigated"] / n
            x = gi + (mi - 1) * w
            ax.bar(x, pct, w - 0.03, color=C4[mi], label=mname if gi == 1 else None, zorder=2)
            ax.text(x, pct + 1.2, f"{C['mitigated']}/{n}", ha="center", va="bottom", fontsize=7, color=TXT)
    ax.set_xticks(range(len(groups)), [g[1] for g in groups], fontsize=9)
    ax.set_title(title, fontsize=11, color=TXT, loc="left")
    ax.set_ylim(0, 110); ax.yaxis.grid(True, color=GRID, zorder=0)
axes[0].set_ylabel("Saldırısı engellenen yama oranı (%)")
fig.legend(*axes[0].get_legend_handles_labels(), loc="upper center", ncol=3, frameon=False, bbox_to_anchor=(0.5, 1.04))
fig.text(0.01, -0.04, "Hakem: sb-heists Hardhat testleri (işlev kontrolü + exploit). Çubuk üstü: engellenen/değerlendirilen. "
         "Gemini döngüsü Claude'un yazdığı testlerle koştu (Gemini test yazmayı reddetti). gpt-3.5 için yalnız 1. tur vardır.",
         fontsize=7.5, color=TXT2)
save(fig, "fig1_yontem_karsilastirma")

# --- Şekil 2: sonuç türü dağılımı, yeni 65 sözleşme ---
rows = []
for m, label in MODELS:
    for pre, mname in METHODS:
        res = load(pre, loop_model(m) if pre == "loop_" else m, NEW)
        if res: rows.append((f"{label} — {mname}" + (" (Claude'un testleri)" if pre == "loop_" and m == "gemini-4-neon-medium" else ""), res))
res = load("", "gpt-3.5-turbo-solgpt", NEW)
rows.insert(0, ("gpt-3.5 (SolGPT, makale) — 1. tur", res))
fig, ax = plt.subplots(figsize=(10, 5.2))
for i, (label, (C, n)) in enumerate(rows):
    left = 0
    for si, s in enumerate(ST):
        v = 100 * C[s] / n
        ax.barh(i, v, left=left, color=C4[si], edgecolor="white", linewidth=2, label=ST_TR[s] if i == 0 else None, zorder=2)
        if C[s] >= 3:
            ax.text(left + v / 2, i, str(C[s]), ha="center", va="center", fontsize=7.5, color="white" if si == 0 else TXT)
        left += v
    ax.text(101, i, f"n={n}", va="center", fontsize=7.5, color=TXT2)
ax.set_yticks(range(len(rows)), [r[0] for r in rows], fontsize=8.5); ax.invert_yaxis()
ax.set_xlim(0, 108); ax.set_xlabel("Yamaların yüzdesi (%) — kutu içi: yama sayısı")
ax.xaxis.grid(True, color=GRID, zorder=0)
ax.set_title("Yeni 8 açık türü (65 sözleşme): yamaların sonuç türlerine dağılımı", fontsize=11, color=TXT, loc="left")
ax.legend(loc="upper center", ncol=2, frameon=False, bbox_to_anchor=(0.4, -0.1), fontsize=8.5)
save(fig, "fig2_sonuc_turleri")

# --- Şekil 3: döngü maliyeti (toplam LLM çağrısı) ---
fig, ax = plt.subplots(figsize=(7, 3.2))
labels = {"gpt-6.3-astra": "GPT-6.3 Astra", "claude-opus-5-5": "Claude Opus 5.5", GEM_LOOP: "Gemini 4 Neon\n(yalnız onarım; testler Claude'un)"}
w = 0.36
for gi, m in enumerate(labels):
    for ki, (grp, cats) in enumerate([("Reentrancy (26)", ["reentrancy"]), ("Yeni 65", NEW)]):
        S = [json.load(open(f)) for c in cats for f in glob.glob(str(ROOT / f"results/loop/{m}/{c}/*/summary.json"))]
        v = sum(s["llm_calls"] for s in S)
        x = gi + (ki - 0.5) * w
        ax.bar(x, v, w - 0.04, color=C4[ki], label=grp if gi == 0 else None, zorder=2)
        ax.text(x, v + 3, str(v), ha="center", va="bottom", fontsize=8, color=TXT)
ax.set_xticks(range(len(labels)), list(labels.values()), fontsize=9)
ax.set_ylabel("Toplam LLM çağrısı"); ax.yaxis.grid(True, color=GRID, zorder=0)
ax.set_title("Döngünün maliyeti: test yazma + onarım çağrıları", fontsize=11, color=TXT, loc="left")
ax.legend(frameon=False, fontsize=8.5)
save(fig, "fig3_dongu_maliyeti")
print("yazıldı:", sorted(p.name for p in OUT.iterdir()))
