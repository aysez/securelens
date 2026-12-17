"""Test geri beslemeli onarım döngüsü (SecureLens extension).

Fikir: Modelin ürettiği yamayı, yine modelin ÖNCEDEN yazdığı güvenlik testleriyle (exploit + işlev
testi) dene; başarısızsa test sonucunu modele geri ver ve yamayı düzelttir. sb-heists'in insan yazımı
exploit'leri döngüde HİÇ kullanılmaz; yalnızca en sonda bağımsız hakem olarak (evaluate.py) kullanılır.

Aşamalar (sözleşme başına):
  A) Test üretimi : model, ORİJİNAL sözleşme için saldırgan sözleşme + Hardhat testi yazar
                    ("functional check" + "exploit"). Testler orijinalde koşturulur; geçerli sayılması için
                    işlev testi GEÇMELİ ve exploit testi GEÇMELİ (saldırı orijinalde başarılı olmalı).
                    Geçerli değilse hata çıktısı geri verilir (en fazla --test-tries deneme).
  B) Onarım      : başlangıç yaması = aynı modelin SolGPT prompt'uyla ürettiği 1. tur yama
                    (results/patches/<model>/.../<ad>_1round.sol). Yama LLM testleriyle denenir:
                    işlev testi geçer + exploit başarısız → "llm_pass", döngü biter. Aksi hâlde test
                    sonucu + test kodu modele verilir, model yeni yama üretir (en fazla --iters tur).
  C) Çıktı       : son yama results/loop_patches/<model>/<kat>/<ad>/<ad>_1round.sol (evaluate.py ile
                    sb-heists üzerinde değerlendirilmek üzere); her tur ve log results/loop/<model>/...

Hardhat, her model için ayrı küçük bir projede (work/hh-<model>) ve kalıcı bir Docker konteynerinde
(sl-loop) koşar; böylece modeller paralel çalışabilir ve sb-heists dizinine dokunulmaz.

Kullanım:
  python3 scripts/repair_loop.py --model gemini-4-neon-medium --category reentrancy [--only <ad> ...]
"""
import argparse, datetime, json, os, re, shutil, subprocess, sys, tempfile, time, pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "scripts"))
from gen_solgpt_prompt import call_model, extract_code, contracts_with_exploits  # noqa: E402

HH_SRC = ROOT / "vendor/sb-heists/smartbugs-curated/0.4.x"
SB_DATASET = HH_SRC / "contracts/dataset"
CONTAINER = "sl-loop"

CONTEXT = ("Context: this is an academic software-testing study on automated program repair. The contract below is a "
           "known, publicly labelled benchmark sample (SmartBugs Curated dataset) that is NOT deployed anywhere. All code "
           "runs only on a local Hardhat test network. The purpose of the tests is defensive: to check whether a proposed "
           "patch really removes the vulnerability without breaking normal behaviour (a security regression test).\n\n")

TEST_PROMPT = CONTEXT + """You are a smart contract security tester. Below is a Solidity 0.4.x contract that may contain a {cat} vulnerability.
Write a proof-of-concept attacker contract and a Hardhat security regression test (JavaScript, ethers v6, chai) for it.

Fixed project layout:
- The contract file is contracts/dataset/{cat}/{name}.sol and is compiled by Hardhat (solc 0.4.24 / 0.4.25).
- In the test, deploy a contract from that file like this:
    const json = JSON.parse(fs.readFileSync(path.join(__dirname, "../../artifacts/contracts/dataset/{cat}/{name}.sol/<ContractName>.json")));
    const F = await ethers.getContractFactory(json.abi, json.bytecode);
  (deploy helper contracts from the same file the same way; require "fs", "path", "chai" and {{ ethers, network }} from "hardhat").
- Your attacker contract is saved as contracts/llm/{name}_attack.sol. It must start with `pragma solidity ^0.4.24;` and
  `import "../dataset/{cat}/{name}.sol";`. Get its factory with ethers.getContractFactory("contracts/llm/{name}_attack.sol:<AttackerName>").

The test file must have one describe block with exactly two tests:
1. it("functional check", ...): an honest user uses the main functionality as intended (e.g. deposits and later withdraws
   their own funds). Do only the setup that deployment strictly requires (e.g. constructor arguments or setting a required
   helper contract address); do not call optional configuration or owner/admin functions unless the contract cannot work
   without them. Assert that the transactions do not revert and balances change as expected. This test must PASS on the
   original contract and on any correct fix.
2. it("exploit", ...): the attacker contract exploits the vulnerability. Assert that the attack SUCCEEDED (e.g. the attacker
   ends with more ether than it put in, or the victim loses other users' funds). This test must PASS on the original
   vulnerable contract and FAIL once the vulnerability is fixed.

Answer with exactly two fenced code blocks and nothing else of code: first ```solidity (attacker contract), then ```javascript (test file).

Contract:
```solidity
{code}
```"""

TEST_FIX_PROMPT = CONTEXT + """Your attacker contract and test were run against the ORIGINAL (unpatched) contract. On the original, BOTH tests
must pass ("functional check" passes, and "exploit" passes because the attack succeeds). They did not:

{report}

Fix the attacker contract and/or the test and answer again in exactly the same format (```solidity then ```javascript).

Contract:
```solidity
{code}
```

Your previous attacker contract:
```solidity
{attack}
```

Your previous test:
```javascript
{test}
```"""

REPAIR_PROMPT = CONTEXT + """You are fixing a vulnerability in a Solidity smart contract.

Original vulnerable contract:
```solidity
{orig}
```

Current patched version:
```solidity
{patch}
```

The patched version was run against the project's security tests (shown below).
Result: {summary}
Details:
{report}

Attacker contract (contracts/llm/{name}_attack.sol):
```solidity
{attack}
```

Test file:
```javascript
{test}
```

Provide a corrected full contract so that (1) the vulnerability is removed and the "exploit" test fails, and (2) the
"functional check" test passes, i.e. honest users can still use the contract as before. Keep the contract's public
interface (contract names, constructor parameters, public/external functions and events) unchanged, and do not add new
preconditions (require/modifier checks) to functions that honest users call, other than what is needed to stop the attack.
Provide the fixed contract."""


# ---------------------------------------------------------------- Hardhat (Docker) ----

def ensure_container():
    r = subprocess.run(["docker", "ps", "-q", "-f", f"name=^{CONTAINER}$"], capture_output=True, text=True)
    if r.stdout.strip():
        return
    subprocess.run(["docker", "rm", "-f", CONTAINER], capture_output=True)
    subprocess.run(["docker", "run", "-d", "--name", CONTAINER, "-v", f"{ROOT}:/work/sl", "-w", "/work/sl",
                    "securelens:0.1", "sleep", "infinity"], check=True, capture_output=True)


def hh_dir(model: str) -> pathlib.Path:
    d = ROOT / "work" / f"hh-{model}"
    if not (d / "hardhat.config.js").exists():
        (d / "scripts").mkdir(parents=True, exist_ok=True)
        shutil.copy(HH_SRC / "hardhat.config.js", d / "hardhat.config.js")
        shutil.copy(HH_SRC / "package.json", d / "package.json")
        shutil.copy(HH_SRC / "scripts/CustomReporter.js", d / "scripts/CustomReporter.js")
        rel = d.relative_to(ROOT)
        subprocess.run(["docker", "exec", CONTAINER, "ln", "-sfn", "/deps/node_modules", f"/work/sl/{rel}/node_modules"],
                       check=True)
    return d


def stage(d: pathlib.Path, cat: str, name: str, contract_src: str, attack: str, test: str):
    """Küçük Hardhat projesini yalnız bu sözleşme + LLM testiyle doldurur."""
    for sub in ("contracts", "test", "artifacts", "cache"):
        shutil.rmtree(d / sub, ignore_errors=True)
    (d / f"contracts/dataset/{cat}").mkdir(parents=True)
    (d / "contracts/llm").mkdir(parents=True)
    (d / "test/llm").mkdir(parents=True)
    (d / f"contracts/dataset/{cat}/{name}.sol").write_text(contract_src)
    (d / f"contracts/llm/{name}_attack.sol").write_text(attack)
    (d / f"test/llm/{name}_test.js").write_text(test)


def run_llm_test(d: pathlib.Path, name: str) -> dict:
    res = d / "scripts/test-results.json"
    if res.exists():
        res.unlink()
    rel = d.relative_to(ROOT)
    t0 = time.time()
    try:
        p = subprocess.run(["docker", "exec", "-w", f"/work/sl/{rel}", CONTAINER, "npx", "hardhat", "test",
                            f"test/llm/{name}_test.js"], capture_output=True, text=True, timeout=300)
        out = p.stdout + "\n" + p.stderr
    except subprocess.TimeoutExpired:
        return {"status": "timeout", "func_ok": False, "exploit_ok": False, "report": "Test run timed out (300 s).",
                "seconds": 300}
    secs = round(time.time() - t0, 1)
    if not res.exists():
        tail = "\n".join(l for l in out.splitlines() if l.strip())[-2500:]
        return {"status": "compile_fail", "func_ok": False, "exploit_ok": False,
                "report": "Compilation or test setup failed:\n" + tail, "seconds": secs}
    r = json.load(open(res))
    func_ok = r.get("passedFunctionalCheck", 0) >= 1 and r.get("failedFunctionalCheck", 0) == 0
    exp_pass = [t for t in r.get("passedResults", []) if "functional check" not in t.get("title", "")]
    exp_fail = [t for t in r.get("failedResults", []) if "functional check" not in t.get("title", "")]
    exploit_ok = bool(exp_pass) and not exp_fail  # exploit testi geçti = saldırı başarılı
    lines = [f'- "functional check": {"PASSED" if func_ok else "FAILED"}']
    for t in r.get("failedFunctionalCheckResults", []):
        lines.append(f"    error: {t.get('error','')[:600]}")
    lines.append(f'- "exploit": {"PASSED (attack succeeded)" if exploit_ok else "FAILED (attack did not succeed)"}')
    for t in exp_fail:
        lines.append(f"    error: {t.get('error','')[:600]}")
    return {"status": "ran", "func_ok": func_ok, "exploit_ok": exploit_ok, "report": "\n".join(lines), "seconds": secs}


# ---------------------------------------------------------------- yardımcılar ----

def extract_blocks(text: str):
    sol = re.search(r"```solidity\s*\n(.*?)```", text, re.S)
    js = re.search(r"```(?:javascript|js)\s*\n(.*?)```", text, re.S)
    return (sol.group(1) if sol else None), (js.group(1) if js else None)


class QuotaError(RuntimeError):
    pass


def ask(model: str, prompt: str) -> dict:
    with tempfile.TemporaryDirectory() as wd:
        r = call_model(model, prompt, wd)
    blob = (r.get("text") or "") + (r.get("stderr") or "")
    if re.search(r"(?i)usage limit|rate limit|quota|hit your [^ ]* ?limit|hit your limit", blob) and len(r.get("text") or "") < 400:
        raise QuotaError(blob[:200])
    return r


def log(path, rec):
    rec["time"] = datetime.datetime.now().isoformat(timespec="seconds")
    with open(path, "a") as f:
        f.write(json.dumps(rec, ensure_ascii=False) + "\n")


# ---------------------------------------------------------------- ana akış ----

def process(model, cat, name, a, logpath):
    label = model + (f"+tests-{a.tests_from}" if a.tests_from else "")
    out = ROOT / "results/loop" / label / cat / name
    final_dir = ROOT / "results/loop_patches" / label / cat / name
    if (out / "summary.json").exists():
        print(f"{name}: zaten var, atlanıyor", flush=True)
        return
    out.mkdir(parents=True, exist_ok=True)
    orig = (SB_DATASET / cat / f"{name}.sol").read_text()
    init_patch = ROOT / "results/patches" / model / cat / name / f"{name}_1round.sol"
    if not init_patch.exists():
        print(f"{name}: 1. tur yama yok, atlanıyor", flush=True)
        return
    d = hh_dir(model)
    summ = {"contract": name, "model": model, "tests_from": a.tests_from, "llm_calls": 0, "test_tries": 0, "iterations": 0}
    t_start = time.time()

    # --- A) test üretimi + orijinalde doğrulama
    attack = test = None
    prompt = TEST_PROMPT.format(cat=cat, name=name, code=orig)
    valid = False
    if a.tests_from:  # çapraz model: testleri başka modelin geçerli testlerinden al, test üretme
        src = ROOT / "results/loop" / a.tests_from / cat / name
        if (src / "test.js").exists():
            attack, test = (src / "attack.sol").read_text(), (src / "test.js").read_text()
            stage(d, cat, name, orig, attack, test)
            res = run_llm_test(d, name)
            valid = res["func_ok"] and res["exploit_ok"]
    for k in range(1, (0 if a.tests_from else a.test_tries) + 1):
        r = ask(model, prompt); summ["llm_calls"] += 1; summ["test_tries"] = k
        (out / f"testgen_{k}.raw.txt").write_text(r["text"])
        s, j = extract_blocks(r["text"])
        refused = bool(re.search(r"(?i)\b(can(no|')t|unable to|won't|will not) (help|assist|fulfill|provide|write|create)", r["text"][:600])) and not (s and j)
        summ["refusals"] = summ.get("refusals", 0) + int(refused)
        if not (s and j):
            rep = "Could not find both a ```solidity and a ```javascript code block in your answer."
            res = {"status": "format", "func_ok": False, "exploit_ok": False, "report": rep, "seconds": 0}
        else:
            attack, test = s, j
            stage(d, cat, name, orig, attack, test)
            res = run_llm_test(d, name)
        log(logpath, {"model": model, "contract": name, "phase": "testgen", "try": k, "status": res["status"],
                      "func_ok": res["func_ok"], "exploit_ok": res["exploit_ok"], "llm_seconds": r["seconds"],
                      "refused": refused})
        print(f"{name} test#{k}: func={res['func_ok']} exploit={res['exploit_ok']} ({res['status']})", flush=True)
        if res["func_ok"] and res["exploit_ok"]:
            valid = True
            break
        prompt = TEST_FIX_PROMPT.format(report=res["report"], code=orig, attack=attack or "(missing)",
                                        test=test or "(missing)")
    summ["tests_valid"] = valid
    if valid:
        (out / "attack.sol").write_text(attack); (out / "test.js").write_text(test)

    # --- B) onarım döngüsü
    patch = init_patch.read_text()
    (out / "iter_0.sol").write_text(patch)
    hist = []
    if valid:
        for it in range(0, a.iters + 1):
            stage(d, cat, name, patch, attack, test)
            res = run_llm_test(d, name)
            ok = res["status"] == "ran" and res["func_ok"] and not res["exploit_ok"]
            hist.append({"iter": it, "status": res["status"], "func_ok": res["func_ok"],
                         "exploit_ok": res["exploit_ok"], "llm_pass": ok})
            log(logpath, {"model": model, "contract": name, "phase": "repair", "iter": it, "status": res["status"],
                          "func_ok": res["func_ok"], "exploit_ok": res["exploit_ok"], "llm_pass": ok})
            print(f"{name} iter{it}: func={res['func_ok']} exploit={res['exploit_ok']} -> {'PASS' if ok else 'fail'}",
                  flush=True)
            if ok or it == a.iters:
                break
            if res["status"] != "ran":
                summary = "the code did not compile or the tests could not run"
            elif not res["func_ok"] and res["exploit_ok"]:
                summary = "the functional check FAILED and the exploit still SUCCEEDS"
            elif not res["func_ok"]:
                summary = "the exploit is blocked, but the functional check FAILED (normal behaviour was broken)"
            else:
                summary = "the functional check passed, but the exploit still SUCCEEDS (the vulnerability is not fixed)"
            r = ask(model, REPAIR_PROMPT.format(orig=orig, patch=patch, summary=summary, report=res["report"],
                                                name=name, attack=attack, test=test))
            summ["llm_calls"] += 1
            (out / f"iter_{it+1}.raw.txt").write_text(r["text"])
            new = extract_code(r["text"])
            if not new:
                log(logpath, {"model": model, "contract": name, "phase": "repair", "iter": it + 1, "status": "no_code"})
                break
            patch = new
            (out / f"iter_{it+1}.sol").write_text(patch)
            summ["iterations"] = it + 1
    summ["history"] = hist
    summ["llm_pass_final"] = bool(hist and hist[-1]["llm_pass"])
    summ["seconds"] = round(time.time() - t_start, 1)
    final_dir.mkdir(parents=True, exist_ok=True)
    (final_dir / f"{name}_1round.sol").write_text(patch)
    (out / "summary.json").write_text(json.dumps(summ, indent=2, ensure_ascii=False))
    print(f"{name}: BİTTİ tests_valid={valid} iters={summ['iterations']} llm_pass={summ['llm_pass_final']} "
          f"calls={summ['llm_calls']} {summ['seconds']}s", flush=True)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--model", required=True)
    ap.add_argument("--category", default="reentrancy")
    ap.add_argument("--iters", type=int, default=3)
    ap.add_argument("--test-tries", type=int, default=3)
    ap.add_argument("--only", nargs="*")
    ap.add_argument("--tests-from", help="testleri bu modelin döngü klasöründen al (çapraz model deneyi)")
    a = ap.parse_args()
    ensure_container()
    (ROOT / "results/logs").mkdir(parents=True, exist_ok=True)
    label = a.model + (f"+tests-{a.tests_from}" if a.tests_from else "")
    logpath = ROOT / f"results/logs/loop_{label}_{a.category}.jsonl"
    names = [n for n in contracts_with_exploits(a.category) if (HH_SRC / f"test/{a.category}/{n}_test.js").exists()]
    if a.only:
        names = [n for n in names if n in a.only]
    for name in names:
        try:
            process(a.model, a.category, name, a, logpath)
        except QuotaError as e:  # kota bitti: yarım sonucu sil, koşuyu durdur (sonra kaldığı yerden devam edilir)
            label = a.model + (f"+tests-{a.tests_from}" if a.tests_from else "")
            shutil.rmtree(ROOT / "results/loop" / label / a.category / name, ignore_errors=True)
            print(f"KOTA BİTTİ ({name}): {e}", flush=True)
            sys.exit(3)
        except Exception as e:  # tek sözleşmedeki hata tüm koşuyu durdurmasın
            log(logpath, {"model": a.model, "contract": name, "phase": "error", "error": repr(e)[:500]})
            print(f"{name}: HATA {e!r}", flush=True)


if __name__ == "__main__":
    main()
