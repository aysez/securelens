"""SolGPT (Napoli & Gatteschi, 2023) prompt'unu birebir yeniden kurar ve
seçilen bir modele (GPT-6.3 Astra / Claude Opus 5.5 / Gemini Neon) 4 bağımsız yama ürettirir.

Prompt kaynağı: vendor/solgpt/solgpt/solgpt.py -> get_fix(with_tool=True, level="Medium")
  "Fix the vulnerability in the Solidity code.\nProvide the fixed contract" + "\"<kod>\"" +
  "\nErrors:\n- <slither açıklaması>\n" ...
Girdi sözleşmesi ve Slither bulguları, makalenin RepairComp deposundaki SolGPT klasöründen
alınır (aynı girdi -> aynı prompt; değişen tek şey model).

Kullanım:
  python3 scripts/gen_solgpt_prompt.py --model gpt-6.3-astra --category reentrancy --rounds 4
"""
import argparse, csv, json, os, re, subprocess, tempfile, time, datetime, pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent
SOLGPT = ROOT / "vendor/RepairComp/results/smartbugs/SolGPT"
EXPLOITS_CSV = ROOT / "vendor/RepairComp/results/smartbugs/data_analysis/mitigated_exploits_contract_per_tool.csv"
OUT = ROOT / "results/patches"
LOG = ROOT / "results/logs"

PROMPT_INIT = "Fix the vulnerability in the Solidity code.\nProvide the fixed contract"
SEVERITY = {"Medium": ["High", "Medium"]}


def build_prompt(sol_txt: str, vulns: list) -> str:
    prompt = PROMPT_INIT + f"\"{sol_txt}\""
    prompt += "\nErrors:\n"
    for v in vulns:
        if v.get("impact") in SEVERITY["Medium"]:
            prompt += f"- {v['description']}\n"
    return prompt


def extract_code(text: str):
    # SolGPT ile aynı çıkarım kuralı: 'pragma solidity' ile başlayıp son '}' ile biten blok
    m = re.search(r"pragma solidity.*}", text, re.DOTALL)
    return m.group(0) if m else None


def call_model(model: str, prompt: str, workdir: str) -> dict:
    """Modeli komut satırı aracıyla çağırır; araç kullanımını kapatıp sadece metin yanıtı ister."""
    guard = ("\n\n(Answer directly in a single reply. Do not run any commands, do not read or "
             "write any files.)")
    t0 = time.time()
    if model.startswith("gpt-"):
        out_file = os.path.join(workdir, "last.txt")
        cmd = ["codex", "exec", "-m", model, "-s", "read-only", "--skip-git-repo-check",
               "--ephemeral", "--ignore-user-config", "--ignore-rules", "--disable", "apps",
               "--disable", "plugins", "--json", "-C", workdir, "-o", out_file, prompt + guard]
        p = subprocess.run(cmd, stdin=subprocess.DEVNULL, capture_output=True, text=True, timeout=900)
        text = open(out_file).read() if os.path.exists(out_file) else ""
        events = p.stdout
        used_tools = any('"command_execution"' in l or '"exec_command' in l for l in events.splitlines())
    elif model.startswith("claude-"):
        # Kişisel CLAUDE.md, ayarlar ve Claude Code sistem prompt'u devre dışı: SolGPT gibi "çıplak" çağrı
        cmd = ["claude", "-p", "--model", model, "--tools", "", "--output-format", "json",
               "--setting-sources", "", "--system-prompt", "You are a helpful assistant."]
        env = dict(os.environ)
        if os.environ.get("SL_CLAUDE_CONFIG"):  # ayrı bir Claude yapılandırma dizini kullanmak için
            env["CLAUDE_CONFIG_DIR"] = os.path.expanduser(os.environ["SL_CLAUDE_CONFIG"])
        p = subprocess.run(cmd, input=prompt + guard, capture_output=True, text=True, timeout=900, cwd=workdir, env=env)
        try:
            j = json.loads(p.stdout); text = j.get("result", "")
        except Exception:
            text = p.stdout
        events, used_tools = p.stdout, False
    else:  # gemini (agy)
        cmd = ["agy", "-p", prompt + guard, "--model", model, "--sandbox"]
        p = subprocess.run(cmd, stdin=subprocess.DEVNULL, capture_output=True, text=True, timeout=900, cwd=workdir)
        text, events, used_tools = p.stdout, p.stdout, False
    return {"text": text, "returncode": p.returncode, "stderr": p.stderr[-2000:],
            "seconds": round(time.time() - t0, 1), "used_tools": used_tools, "events": events}


def contracts_with_exploits(category: str):
    with open(EXPLOITS_CSV) as f:
        for r in csv.DictReader(f):
            cat, fname = r["Contract"].split("/")
            if cat == category:
                yield fname[:-4]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--model", required=True)
    ap.add_argument("--category", default="reentrancy")
    ap.add_argument("--rounds", type=int, default=4)
    ap.add_argument("--only", nargs="*", help="sadece bu sözleşmeler (deneme koşusu)")
    a = ap.parse_args()

    names = list(contracts_with_exploits(a.category))
    if a.only:
        names = [n for n in names if n in a.only]
    LOG.mkdir(parents=True, exist_ok=True)
    meta_path = LOG / f"gen_{a.model}_{a.category}.jsonl"
    for name in names:
        src_dir = SOLGPT / a.category / name
        sol_txt = open(src_dir / f"{name}.sol").read()
        vulns = json.load(open(src_dir / f"{name}_vulns_Medium.json")) if (src_dir / f"{name}_vulns_Medium.json").exists() else []
        if isinstance(vulns, dict):
            vulns = vulns.get("results", {}).get("detectors", vulns)
        prompt = build_prompt(sol_txt, vulns)
        out_dir = OUT / a.model / a.category / name
        out_dir.mkdir(parents=True, exist_ok=True)
        (out_dir / "prompt.txt").write_text(prompt)
        for rnd in range(1, a.rounds + 1):
            target = out_dir / f"{name}_{rnd}round.sol"
            if target.exists():
                continue
            with tempfile.TemporaryDirectory() as wd:  # boş çalışma dizini: model başka dosya göremez
                r = call_model(a.model, prompt, wd)
            code = extract_code(r["text"])
            (out_dir / f"{name}_{rnd}round.raw.txt").write_text(r["text"])
            if code:
                target.write_text(code)
            rec = {"time": datetime.datetime.now().isoformat(timespec="seconds"), "model": a.model,
                   "category": a.category, "contract": name, "round": rnd, "ok": bool(code),
                   "seconds": r["seconds"], "returncode": r["returncode"], "used_tools": r["used_tools"],
                   "stderr_tail": r["stderr"][-300:]}
            with open(meta_path, "a") as f:
                f.write(json.dumps(rec, ensure_ascii=False) + "\n")
            print(f"{name} r{rnd}: {'OK' if code else 'KOD YOK'} ({r['seconds']}s, tools={r['used_tools']})", flush=True)


if __name__ == "__main__":
    main()
