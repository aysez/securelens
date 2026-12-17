"""Yamaları sb-heists exploit düzeneğinde değerlendirir (Docker içinde çalışır).

Makaledeki (Bobadilla, Jin & Monperrus, IEEE TSE 2025) tanım:
  mitigated  = functional check GEÇTİ  ve  exploit testi BAŞARISIZ (saldırı durdu)
Her yama şu sınıflardan birini alır:
  compile_fail | functional_fail | not_mitigated | mitigated

Yöntem sb-heists/evaluator'daki SolidityPatchStrategy ile aynıdır: veri setindeki sözleşme
dosyasının yerine yama yazılır, ilgili Hardhat testi koşturulur, orijinal dosya geri yüklenir.

Kullanım (Docker içinde):
  python3 scripts/evaluate.py --patches results/patches/<tool> --category reentrancy --out results/eval/<tool>.csv
"""
import argparse, csv, glob, json, os, re, shutil, subprocess, time, pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent
HH = ROOT / "vendor/sb-heists/smartbugs-curated/0.4.x"
DATASET = HH / "contracts/dataset"


def run_test(category: str, name: str):
    test_file = f"test/{category}/{name}_test.js"
    res_json = HH / "scripts/test-results.json"
    if res_json.exists():
        res_json.unlink()
    t0 = time.time()
    p = subprocess.run(["npx", "hardhat", "test", test_file], cwd=HH, capture_output=True, text=True, timeout=600)
    secs = round(time.time() - t0, 1)
    out = p.stdout + "\n" + p.stderr
    if not res_json.exists():
        return {"status": "compile_fail", "seconds": secs, "detail": out[-1500:]}
    r = json.load(open(res_json))
    func_ok = r.get("passedFunctionalCheck", 0) >= 1 and r.get("failedFunctionalCheck", 0) == 0
    # functional check dışındaki test(ler) = exploit testi; GEÇERSE saldırı başarılı demektir
    exploit_passed = [t for t in r.get("passedResults", []) if "functional check" not in t.get("title", "")]
    exploit_failed = [t for t in r.get("failedResults", []) if "functional check" not in t.get("title", "")]
    if not func_ok:
        status = "functional_fail"
    elif exploit_passed and not exploit_failed:
        status = "not_mitigated"
    else:
        status = "mitigated"
    return {"status": status, "seconds": secs, "detail": json.dumps(r.get("failedResults", []))[:1500]}


def acquire_lock():
    """sb-heists klasörü paylaşımlı: aynı anda iki değerlendirme birbirinin yamasını derler. mkdir atomik -> basit kilit."""
    import atexit, time as _t
    lock = HH / ".eval.lock"
    while True:
        try:
            lock.mkdir(); break
        except FileExistsError:
            _t.sleep(5)
    atexit.register(lambda: lock.rmdir() if lock.exists() else None)


def main():
    acquire_lock()
    ap = argparse.ArgumentParser()
    ap.add_argument("--patches", required=True, help="results/patches/<araç> klasörü")
    ap.add_argument("--category", default="reentrancy")
    ap.add_argument("--out", required=True)
    ap.add_argument("--original", action="store_true", help="yama yerine orijinal sözleşmeyi test et (kontrol)")
    a = ap.parse_args()

    pdir = ROOT / a.patches / a.category
    rows = []
    for cdir in sorted(p for p in pdir.iterdir() if p.is_dir()):
        name = cdir.name
        target = DATASET / a.category / f"{name}.sol"
        if not target.exists() or not (HH / f"test/{a.category}/{name}_test.js").exists():
            continue  # exploit'i olmayan (non-exploitable) sözleşmeler değerlendirme dışı
        patches = [None] if a.original else sorted(glob.glob(str(cdir / f"{name}_*round.sol")))
        backup = target.with_suffix(".sol.bak")
        shutil.copy(target, backup)
        try:
            for patch in patches:
                if patch:
                    shutil.copy(patch, target)
                r = run_test(a.category, name)
                rows.append({"contract": name, "patch": os.path.basename(patch) if patch else "ORIGINAL",
                             "status": r["status"], "seconds": r["seconds"], "detail": r["detail"]})
                print(f"{name:45s} {rows[-1]['patch']:55s} {r['status']}", flush=True)
        finally:
            shutil.move(backup, target)
    os.makedirs(os.path.dirname(ROOT / a.out), exist_ok=True)
    with open(ROOT / a.out, "w", newline="") as f:
        w = csv.DictWriter(f, fieldnames=list(rows[0].keys()))
        w.writeheader(); w.writerows(rows)
    print("yazıldı:", a.out, len(rows), "satır")


if __name__ == "__main__":
    main()
