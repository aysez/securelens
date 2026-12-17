"""SecureLens demo: tek bir sözleşme için "açık → yama → hakem kararı" akışını uçtan uca gösterir.

Adımlar:
  1) Orijinal sözleşme hakemde koşturulur: exploit başarılı olmalı (açık gerçekten var).
  2) Seçilen modelin seçilen koldaki yaması gösterilir (orijinale göre fark).
  3) Yama hakemde koşturulur: işlev kontrolü + insan yazımı exploit (sb-heists).
  4) Hakemin kararı, deneyde kaydedilmiş kararla yan yana yazılır.

Kollar (--arm):
  round1    : SolGPT prompt'uyla 1. tur yama (yeniden üretim kurgusu)
  guidance  : yalnız yönerge kontrolü (ablation)
  loop      : test geri beslemeli onarım döngüsünün son yaması

Modlar:
  varsayılan : deneyde üretilmiş yamayı kullanır; model çağrısı yok (internet/kota gerektirmez).
  --live     : modeli o an, deneydeki SolGPT prompt'uyla çağırır (yalnız round1); yama results/demo/ altına yazılır.

Hakem Docker içinde (securelens:0.1) koşar; bu betik ana makinede çalışır ve Docker'ı kendisi çağırır.

Örnekler:
  python3 scripts/demo.py --list --category reentrancy --model claude-opus-5-5
  python3 scripts/demo.py --category reentrancy --contract 0x01f8 --model claude-opus-5-5 --arm round1
  python3 scripts/demo.py --category reentrancy --contract 0x01f8 --model claude-opus-5-5 --arm guidance
  python3 scripts/demo.py --category reentrancy --contract 0x01f8 --model claude-opus-5-5 --live
"""
import argparse, csv, difflib, json, os, pathlib, re, shutil, subprocess, sys, tempfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
HH = ROOT / "vendor/sb-heists/smartbugs-curated/0.4.x"
DATASET = HH / "contracts/dataset"
IMAGE = os.environ.get("SL_IMAGE", "securelens:0.1")

ARMS = {  # kol -> (yama kökü, kayıtlı sonuç CSV öneki)
    "round1": ("results/patches/{model}", "{model}"),
    "guidance": ("results/ablation_patches/{model}", "ablation_{model}"),
    "loop": ("results/loop_patches/{model}", "loop_{model}"),
}

TTY = sys.stdout.isatty() and not os.environ.get("NO_COLOR")
def c(code, s): return f"\033[{code}m{s}\033[0m" if TTY else s
BOLD, DIM, RED, GREEN, YELLOW, CYAN = "1", "2", "31", "32", "33", "36"

VERDICT = {
    "mitigated": (GREEN, "SALDIRI ENGELLENDİ", "işlev kontrolü geçti, exploit başarısız oldu"),
    "not_mitigated": (RED, "AÇIK SÜRÜYOR", "işlev kontrolü geçti ama exploit hâlâ başarılı"),
    "functional_fail": (YELLOW, "İŞLEV BOZULDU", "yama sözleşmenin normal kullanımını bozdu"),
    "compile_fail": (YELLOW, "DERLENMEDİ", "yama Solidity derleyicisinden geçmedi"),
}


# ---------------------------------------------------------------- Docker içi hakem
def referee(category: str, name: str, patch: str | None) -> dict:
    """Docker içinde çağrılır: orijinal dosyanın yerine yamayı koyar, sb-heists testini koşturur, geri yükler."""
    sys.path.insert(0, str(ROOT / "scripts"))
    from evaluate import run_test, acquire_lock  # noqa: E402
    acquire_lock()
    target = DATASET / category / f"{name}.sol"
    backup = target.with_suffix(".sol.demo.bak")
    shutil.copy(target, backup)
    try:
        if patch:
            shutil.copy(ROOT / patch, target)
        return run_test(category, name)
    finally:
        shutil.move(backup, target)


def referee_in_docker(category: str, name: str, patch: str | None) -> dict:
    args = ["--_referee", "--category", category, "--contract", name]
    if patch:
        args += ["--_patch", patch]
    inner = ("ln -sfn /deps/node_modules vendor/sb-heists/smartbugs-curated/0.4.x/node_modules && "
             "python3 scripts/demo.py " + " ".join(f"'{a}'" for a in args))
    p = subprocess.run(["docker", "run", "--rm", "-v", f"{ROOT}:/work/sl", "-w", "/work/sl", IMAGE, "bash", "-c", inner],
                       capture_output=True, text=True, timeout=900)
    for line in p.stdout.splitlines():
        if line.startswith("@@RESULT "):
            return json.loads(line[len("@@RESULT "):])
    raise RuntimeError("hakem sonucu alınamadı:\n" + p.stdout[-1500:] + p.stderr[-1500:])


# ---------------------------------------------------------------- yardımcılar
def resolve(category: str, prefix: str) -> str:
    names = sorted(p.stem for p in (DATASET / category).glob("*.sol")
                   if (HH / f"test/{category}/{p.stem}_test.js").exists())
    hits = [n for n in names if n.startswith(prefix)]
    if len(hits) != 1:
        sys.exit(f"'{prefix}' için {len(hits)} eşleşme var ({category}). --list ile adları görün.")
    return hits[0]


def recorded(category: str, model: str, arm: str, name: str):
    csv_path = ROOT / "results/eval" / f"{ARMS[arm][1].format(model=model)}_{category}.csv"
    if not csv_path.exists():
        return None
    for r in csv.DictReader(open(csv_path)):
        if r["contract"] == name and r["patch"].endswith("_1round.sol"):
            return r["status"]
    return None


def patch_path(category: str, model: str, arm: str, name: str) -> pathlib.Path:
    return ROOT / ARMS[arm][0].format(model=model) / category / name / f"{name}_1round.sol"


def show_diff(orig: str, patched: str, max_lines: int):
    norm = lambda t: [l.rstrip() for l in t.splitlines() if l.strip()]  # boşluk/boş satır gürültüsünü at
    diff = list(difflib.unified_diff(norm(orig), norm(patched), "orijinal", "yama", lineterm="", n=2))
    if not diff:
        print(c(DIM, "  (yama orijinalle aynı)")); return
    for line in diff[:max_lines]:
        col = GREEN if line.startswith("+") and not line.startswith("+++") else \
              RED if line.startswith("-") and not line.startswith("---") else CYAN if line.startswith("@@") else DIM
        print("  " + c(col, line))
    if len(diff) > max_lines:
        print(c(DIM, f"  … {len(diff) - max_lines} satır daha (--diff-lines ile artırın)"))


def banner(step: str, text: str):
    print("\n" + c(BOLD, f"[{step}] {text}"))


def verdict_line(status: str, seconds) -> str:
    col, label, why = VERDICT.get(status, (DIM, status, ""))
    return f"  {c(col + ';1', label)}  ({why}; {seconds} sn)"


def failed_tests(r: dict) -> str:
    """Hakemin başarısız test(ler)inin başlığı ve hatanın ilk satırı (detay kesik JSON olabilir, regex ile)."""
    titles = re.findall(r'"title": "([^"]+)"', r.get("detail", ""))
    errors = re.findall(r'"error": "([^"\\]+)', r.get("detail", ""))
    if not titles:
        return ""
    return "  " + c(DIM, "başarısız test: " + titles[0] + (f"  —  {errors[0][:110]}" if errors else ""))


# ---------------------------------------------------------------- komutlar
def cmd_list(a):
    print(c(BOLD, f"{a.category} — {a.model}: kayıtlı hakem kararları (1. tur / yönerge / döngü)"))
    names = sorted(p.stem for p in (DATASET / a.category).glob("*.sol")
                   if (HH / f"test/{a.category}/{p.stem}_test.js").exists())
    for n in names:
        cells = [recorded(a.category, a.model, arm, n) or "-" for arm in ARMS]
        print(f"  {n:45s} " + "  ".join(f"{x:16s}" for x in cells))


def cmd_demo(a):
    name = resolve(a.category, a.contract)
    orig = (DATASET / a.category / f"{name}.sol").read_text()
    print(c(BOLD, "SecureLens demo") + c(DIM, f"  ·  kategori: {a.category}  ·  sözleşme: {name}  ·  model: {a.model}  ·  kol: {a.arm}"))

    if not a.skip_original:
        banner("1/4", "Orijinal sözleşme hakemde: açık gerçekten var mı?")
        r0 = referee_in_docker(a.category, name, None)
        if r0["status"] == "not_mitigated":
            print(f"  {c(RED + ';1', 'AÇIK VAR')}  (işlev kontrolü geçti, exploit başarılı; {r0['seconds']} sn)")
            print(c(DIM, "  → beklenen buydu: sözleşme gerçekten saldırıya açık."))
        else:
            print(verdict_line(r0["status"], r0["seconds"]))
            print(c(YELLOW, "  → beklenmedik: orijinalde exploit başarılı olmalıydı; hakem ortamını kontrol edin."))

    banner("2/4", "Yama" + (" (canlı model çağrısı)" if a.live else " (deneyde üretilmiş)"))
    if a.live:
        if a.arm != "round1":
            sys.exit("--live yalnız --arm round1 ile çalışır (diğer kollar çok adımlı).")
        sys.path.insert(0, str(ROOT / "scripts"))
        from gen_solgpt_prompt import call_model, extract_code  # noqa: E402
        prompt_file = ROOT / "results/patches" / a.model / a.category / name / "prompt.txt"
        if not prompt_file.exists():
            sys.exit(f"prompt bulunamadı: {prompt_file.relative_to(ROOT)}")
        print(c(DIM, f"  model çağrılıyor: {a.model} (deneydeki SolGPT prompt'u) …"))
        with tempfile.TemporaryDirectory() as wd:
            r = call_model(a.model, prompt_file.read_text(), wd)
        code = extract_code(r["text"])
        out = ROOT / "results/demo" / a.model / a.category / name
        out.mkdir(parents=True, exist_ok=True)
        (out / "raw.txt").write_text(r["text"])
        if not code:
            print(c(RED, f"  model kod döndürmedi ({r['seconds']} sn). Ham yanıt: {(out / 'raw.txt').relative_to(ROOT)}"))
            return
        pp = out / f"{name}_live.sol"
        pp.write_text(code)
        print(c(DIM, f"  {r['seconds']} sn; yama: {pp.relative_to(ROOT)}"))
    else:
        pp = patch_path(a.category, a.model, a.arm, name)
        if not pp.exists():
            sys.exit(f"bu kol için yama yok: {pp.relative_to(ROOT)}")
    show_diff(orig, pp.read_text(), a.diff_lines)

    banner("3/4", "Yama hakemde: işlev kontrolü + insan yazımı exploit (sb-heists)")
    r1 = referee_in_docker(a.category, name, str(pp.relative_to(ROOT)))
    print(verdict_line(r1["status"], r1["seconds"]))
    if r1["status"] in ("functional_fail", "mitigated"):
        why = failed_tests(r1)
        if why:
            print(why.replace("başarısız test:", "durdurulan exploit testi:" if r1["status"] == "mitigated" else "başarısız test:"))

    banner("4/4", "Deney kaydıyla karşılaştırma")
    if a.live:
        print(c(DIM, "  canlı yama yeni bir örnektir; deney kaydıyla birebir karşılaştırılmaz (LLM çıktısı her çağrıda değişebilir)."))
        rec = recorded(a.category, a.model, "round1", name)
        print(f"  deneydeki 1. tur kararı: {rec or '-'}")
    else:
        rec = recorded(a.category, a.model, a.arm, name)
        same = rec == r1["status"]
        print(f"  deneydeki karar: {rec or '-'}   şimdiki karar: {r1['status']}   "
              + (c(GREEN, "✓ aynı") if same else c(YELLOW, "≠ farklı")))


def main():
    ap = argparse.ArgumentParser(description="SecureLens demo: açık → yama → hakem kararı")
    ap.add_argument("--category", default="reentrancy")
    ap.add_argument("--contract", help="sözleşme adı ya da önek (ör. 0x01f8)")
    ap.add_argument("--model", default="claude-opus-5-5",
                    help="gpt-3.5-turbo-solgpt | gpt-6.3-astra | claude-opus-5-5 | gemini-4-neon-medium | "
                         "gemini-4-neon-medium+tests-claude-opus-5-5 (yalnız loop)")
    ap.add_argument("--arm", choices=list(ARMS), default="round1")
    ap.add_argument("--live", action="store_true", help="modeli şimdi çağır (yalnız round1)")
    ap.add_argument("--list", action="store_true", help="sözleşmeleri ve kayıtlı kararları listele")
    ap.add_argument("--skip-original", action="store_true", help="1. adımı (orijinal kontrolü) atla")
    ap.add_argument("--diff-lines", type=int, default=40)
    ap.add_argument("--_referee", action="store_true", help=argparse.SUPPRESS)
    ap.add_argument("--_patch", help=argparse.SUPPRESS)
    a = ap.parse_args()

    if a._referee:
        print("@@RESULT " + json.dumps(referee(a.category, a.contract, a._patch)), flush=True)
    elif a.list:
        cmd_list(a)
    elif a.contract:
        cmd_demo(a)
    else:
        ap.error("--contract ya da --list gerekli")


if __name__ == "__main__":
    main()
