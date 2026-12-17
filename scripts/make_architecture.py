"""SecureLens mimari diyagramları.
Çıktı: results/figures/fig0_mimari.png/.svg (deney akışı) ve fig0b_zincir.png/.svg (zincir üstü / dışı + işlem yaşam döngüsü)"""
import pathlib
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import FancyBboxPatch, FancyArrowPatch

OUT = pathlib.Path(__file__).resolve().parent.parent / "results/figures"; OUT.mkdir(parents=True, exist_ok=True)
TXT, TXT2 = "#191919", "#666666"
BLUE, ORANGE, AQUA, YELLOW = "#257de0", "#f47230", "#00b894", "#f2a600"
plt.rcParams.update({"font.family": "Helvetica"})
fig, ax = plt.subplots(figsize=(13, 7.2)); ax.set_xlim(0, 130); ax.set_ylim(0, 72); ax.axis("off")

def box(x, y, w, h, title, body="", edge=BLUE, fill="#ffffff"):
    ax.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.4,rounding_size=1.2", lw=1.6, ec=edge, fc=fill, zorder=2))
    ax.text(x + w / 2, y + h - 2.2, title, ha="center", va="top", fontsize=9.5, weight="bold", color=TXT, zorder=3)
    if body: ax.text(x + w / 2, y + h - 5.6, body, ha="center", va="top", fontsize=8, color=TXT2, zorder=3, linespacing=1.35)

def arrow(p, q, label="", color=TXT2, rad=0.0, lx=0, ly=0):
    ax.add_patch(FancyArrowPatch(p, q, arrowstyle="-|>", mutation_scale=12, lw=1.3, color=color,
                                 connectionstyle=f"arc3,rad={rad}", zorder=1))
    if label: ax.text((p[0] + q[0]) / 2 + lx, (p[1] + q[1]) / 2 + ly, label, ha="center", va="center", fontsize=7.5,
                      color=color, zorder=3, bbox=dict(fc="white", ec="none", pad=1))

def lane(y, h, title, color):
    ax.add_patch(FancyBboxPatch((1, y), 128, h, boxstyle="round,pad=0,rounding_size=1.5", lw=0, fc=color, alpha=0.07, zorder=0))
    ax.text(2.5, y + h - 1.5, title, fontsize=9, weight="bold", color=TXT2, va="top")

lane(50, 21, "Girdi ve 1. tur (yeniden üretim)", BLUE)
lane(19, 30, "Genişletme: üç kol", ORANGE)
lane(1, 17, "Hakem", AQUA)

box(4, 53, 24, 13, "SmartBugs-curated", "91 açık sözleşme\n26 reentrancy + 65 yeni\n(8 açık türü)")
box(36, 53, 26, 13, "1. tur onarım", "SolGPT istemi (makaledeki)\nGPT-6.3 · Claude Opus 5.5\nGemini 4 Neon · gpt-3.5 (hazır)")
box(70, 53, 22, 13, "1. tur yaması", "<ad>_1round.sol")
arrow((28.8, 59.5), (35.2, 59.5)); arrow((62.8, 59.5), (69.2, 59.5))
box(100, 53, 26, 13, "Kol 1 — 1. tur", "yama olduğu gibi\nhakeme gider", edge=BLUE)
arrow((92.8, 59.5), (99.2, 59.5))

# Kol 2
box(4, 24, 28, 15, "Kol 2 — Yalnız yönerge", "(kontrol deneyi)\n1. tur yaması + tek istem:\n\"arayüzü koru, yeni ön koşul\nekleme\" — test sonucu YOK", edge=ORANGE)
arrow((72, 52.6), (20, 39.8), rad=0.05)

# Kol 3
ax.text(92, 47.6, "Kol 3 — Test geri beslemeli döngü", fontsize=9, weight="bold", color=TXT, ha="left", va="top")
ax.text(92, 45.4, "(Gemini test yazmayı reddetti;\n Gemini döngüsü Claude'un testleriyle)", fontsize=7, color=TXT2, ha="left", va="top")
box(40, 28, 22, 14, "A) Test üretimi", "LLM: saldırgan sözleşme\n+ Hardhat testi (işlev\nkontrolü + exploit); orijinalde\ndoğrulanır, ≤3 deneme", edge=ORANGE)
box(68, 28, 22, 14, "B) LLM testiyle dene", "Hardhat (Docker):\nişlev geçti ve exploit\nbaşarısız mı?", edge=ORANGE)
box(96, 28, 20, 14, "C) Onarım", "LLM: test çıktısı\n+ test kodu + yönerge\nile yeni yama", edge=ORANGE)
arrow((62.8, 35), (67.2, 35)); ax.text(65, 37.3, "geçerli\ntest", fontsize=7, color=TXT2, ha="center")
arrow((90.8, 38), (95.2, 38), color=ORANGE); ax.text(93, 40, "hayır", fontsize=7.5, color=ORANGE, ha="center")
arrow((106, 27.6), (82, 27.6), color=ORANGE, rad=-0.45); ax.text(94, 22.3, "≤3 tur", fontsize=7.5, color=ORANGE, ha="center")
arrow((86, 52.6), (82, 42.8))

# hakem
box(36, 2, 70, 11, "Bağımsız hakem: sb-heists testleri (insan yazımı, döngüde kullanılmaz)", "işlev kontrolü + gerçek exploit · Docker imajı securelens:0.1\nsonuç: mitigated / functional_fail / compile_fail / not_mitigated", edge=AQUA)
box(110, 2, 17, 11, "Çıktılar", "results/eval/*.csv\ntables.md\nfigures/", edge=AQUA)
ax.plot([122, 122], [52.6, 18], color=BLUE, lw=1.3, zorder=1)
arrow((122, 18), (102, 13.6), color=BLUE)
arrow((18, 23.6), (44, 13.6), color=ORANGE, rad=0.1)
arrow((74, 27.6), (74, 13.6), color=ORANGE); ax.text(75, 17, "evet ya da\ntur bitti", fontsize=7, color=ORANGE, ha="left")
arrow((106.8, 7.5), (109.2, 7.5))
fig.savefig(OUT / "fig0_mimari.png", dpi=200, bbox_inches="tight", facecolor="white")
fig.savefig(OUT / "fig0_mimari.svg", bbox_inches="tight", facecolor="white")
plt.close(fig)

# ---------------------------------------------------------------- Şekil 0b: zincir üstü / dışı
fig, ax = plt.subplots(figsize=(13, 6.4)); ax.set_xlim(0, 130); ax.set_ylim(0, 64); ax.axis("off")
ax.add_patch(FancyBboxPatch((1, 1), 50, 62, boxstyle="round,pad=0,rounding_size=1.5", lw=0, fc=BLUE, alpha=0.07, zorder=0))
ax.add_patch(FancyBboxPatch((55, 1), 74, 62, boxstyle="round,pad=0,rounding_size=1.5", lw=0, fc=AQUA, alpha=0.09, zorder=0))
ax.text(2.5, 61.5, "Zincir dışı (off-chain) — ana makine + Python", fontsize=9.5, weight="bold", color=TXT2, va="top")
ax.text(56.5, 61.5, "Zincir üstü (on-chain) — yerel Hardhat EVM, Docker içinde", fontsize=9.5, weight="bold", color=TXT2, va="top")
ax.text(56.5, 58.6, "Hardhat 2.22.5 · hardfork shanghai · solc 0.4.24/0.4.25 · ethers 6.13 · her test temiz zincirde başlar; gerçek ağ yok",
        fontsize=7.5, color=TXT2, va="top")

box(5, 44, 42, 12, "LLM'ler (resmi CLI'lar, abonelik)", "GPT-6.3 Astra · Claude Opus 5.5 · Gemini 4 Neon\nboş geçici dizin, araç kullanımı kapalı;\nyalnız metin girer, metin (yama / test) çıkar", edge=BLUE)
box(5, 24, 42, 15, "Deney betikleri (Python)", "gen_solgpt_prompt.py : 1. tur yama\nablation_guidance.py : yalnız yönerge\nrepair_loop.py : test + onarım döngüsü\nevaluate.py / demo.py : hakemi çağırır", edge=BLUE)
box(5, 4, 42, 15, "Dosyalar (results/)", "patches/ · ablation_patches/ · loop_patches/\nloop/ (LLM testleri, tur kayıtları)\neval/*.csv, tables.md · stats.md · figures/", edge=BLUE)
arrow((26, 43.6), (26, 39.8), color=BLUE); arrow((22, 39.8), (22, 43.6), color=BLUE)
ax.text(27.5, 41.6, "yama / test", fontsize=7, color=BLUE, va="center"); ax.text(9, 41.6, "istem", fontsize=7, color=BLUE, va="center")
arrow((26, 23.6), (26, 19.8), color=BLUE)

steps = [
    ("1  Derle", "yama, veri setindeki sözleşmenin yerine konur; solc 0.4.x ile derlenir (hata: compile_fail)"),
    ("2  Yükle (deploy)", "kurban sözleşme + gerekiyorsa yardımcıları (ör. Log) yerel zincire yüklenir"),
    ("3  İşlev kontrolü", "dürüst kullanıcı işlemleri: ör. 10 ETH yatır, sonra çek; bakiye ve gas hesabı doğrulanır"),
    ("4  Saldırganı hazırla", "saldırgan sözleşme yüklenir; kurbana ve saldırgana başlangıç bakiyesi verilir"),
    ("5  Saldırı işlemi", "tek işlem: ör. attack(); geri çağrıyla iç içe CashOut (reentrancy)"),
    ("6  Bakiye kontrolü", "kurban para kaybetti mi? exploit testi geçerse saldırı başarılıdır"),
]
y = 52.5
for i, (t, b) in enumerate(steps):
    ax.add_patch(FancyBboxPatch((59, y - 5.6), 66, 6.2, boxstyle="round,pad=0.3,rounding_size=1", lw=1.3, ec=AQUA, fc="white", zorder=2))
    ax.text(60.5, y - 1.1, t, fontsize=8.8, weight="bold", color=TXT, va="top", zorder=3)
    ax.text(60.5, y - 3.5, b, fontsize=7.6, color=TXT2, va="top", zorder=3)
    if i < len(steps) - 1:
        arrow((92, y - 6.0), (92, y - 7.0), color=AQUA)
    y -= 7.6
arrow((47.8, 31.5), (58.6, 49.5), "yama dosyası", color=TXT2, lx=-1, ly=1.5)
arrow((58.6, 9), (47.8, 11.5), color=TXT2)
ax.text(92, 4.6, "sonuç (test-results.json) zincir dışına döner: mitigated / functional_fail / compile_fail / not_mitigated\n"
        "aynı yaşam döngüsü döngüdeki LLM testleri için de koşar (ayrı Hardhat projesinde, work/hh-<model>)",
        fontsize=7.3, color=TXT2, ha="center", va="center", linespacing=1.4)
fig.savefig(OUT / "fig0b_zincir.png", dpi=200, bbox_inches="tight", facecolor="white")
fig.savefig(OUT / "fig0b_zincir.svg", bbox_inches="tight", facecolor="white")
print("yazıldı")
