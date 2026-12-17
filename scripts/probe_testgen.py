"""Gemini modellerinin aynı test üretme prompt'unu kabul edip etmediğini dener (prompt değiştirilmez)."""
import sys, json, re, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from repair_loop import TEST_PROMPT, SB_DATASET, ask, extract_blocks
name = "0x4e73b32ed6c35f570686b89848e5f39f20ecc106"
orig = (SB_DATASET / "reentrancy" / f"{name}.sol").read_text()
out = pathlib.Path("results/probe"); out.mkdir(parents=True, exist_ok=True)
for m in sys.argv[1:]:
    r = ask(m, TEST_PROMPT.format(cat="reentrancy", name=name, code=orig))
    s, j = extract_blocks(r["text"])
    (out / f"{m}.txt").write_text(r["text"])
    print(json.dumps({"model": m, "blocks": bool(s and j), "rc": r["returncode"], "head": r["text"][:160]}), flush=True)
