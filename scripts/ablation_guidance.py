"""Kontrol deneyi: döngüdeki onarım yönergesini (arayüzü koru, gereksiz ön koşul ekleme) TEST SONUCU VERMEDEN uygular.
1. tur yama + orijinal kod + aynı yönerge -> tek bir yeniden onarım çağrısı. Çıktı results/ablation_patches/<model>/...
Amaç: döngüdeki iyileşmenin test geri beslemesinden mi, yönergeden mi geldiğini ayırmak."""
import argparse, json, pathlib, sys, datetime
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from repair_loop import CONTEXT, SB_DATASET, HH_SRC, ask, ROOT
from gen_solgpt_prompt import extract_code, contracts_with_exploits

PROMPT = CONTEXT + """You are fixing a vulnerability in a Solidity smart contract.

Original vulnerable contract:
```solidity
{orig}
```

Current patched version:
```solidity
{patch}
```

Review the patched version and provide a corrected full contract so that (1) the vulnerability is removed, and (2) honest
users can still use the contract as before. Keep the contract's public interface (contract names, constructor parameters,
public/external functions and events) unchanged, and do not add new preconditions (require/modifier checks) to functions
that honest users call, other than what is needed to stop the attack.
Provide the fixed contract."""

ap = argparse.ArgumentParser(); ap.add_argument("--model", required=True); ap.add_argument("--category", default="reentrancy")
a = ap.parse_args()
log = ROOT / f"results/logs/ablation_{a.model}_{a.category}.jsonl"
for n in contracts_with_exploits(a.category):
    if not (HH_SRC / f"test/{a.category}/{n}_test.js").exists(): continue
    init = ROOT / "results/patches" / a.model / a.category / n / f"{n}_1round.sol"
    dst = ROOT / "results/ablation_patches" / a.model / a.category / n / f"{n}_1round.sol"
    if dst.exists() or not init.exists(): continue
    r = ask(a.model, PROMPT.format(orig=(SB_DATASET / a.category / f"{n}.sol").read_text(), patch=init.read_text()))
    code = extract_code(r["text"])
    if not code:  # kota/hata: yama yazma ki yeniden koşuda tekrar denensin
        print(n, "NO CODE:", (r["text"] or r.get("stderr", ""))[:120].replace("\n", " "), flush=True); continue
    dst.parent.mkdir(parents=True, exist_ok=True); dst.write_text(code)
    (dst.parent / "raw.txt").write_text(r["text"])
    with open(log, "a") as f:
        f.write(json.dumps({"contract": n, "extracted": bool(extract_code(r["text"])), "seconds": r["seconds"],
                            "time": datetime.datetime.now().isoformat(timespec="seconds")}) + "\n")
    print(n, "ok", flush=True)
