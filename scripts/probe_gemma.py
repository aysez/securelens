"""Gemma (OpenRouter ücretsiz) için aynı test üretme prompt'unu dener; 429'da 3 dk bekleyip tekrar dener (en çok ~90 dk)."""
import json, time, urllib.request, urllib.error, pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from repair_loop import TEST_PROMPT, SB_DATASET, extract_blocks
k = json.load(open(pathlib.Path.home() / ".local/share/opencode/auth.json"))["openrouter"]["key"]
n = "0x4e73b32ed6c35f570686b89848e5f39f20ecc106"
prompt = TEST_PROMPT.format(cat="reentrancy", name=n, code=(SB_DATASET / "reentrancy" / f"{n}.sol").read_text())
out = pathlib.Path("results/probe"); out.mkdir(parents=True, exist_ok=True)
todo = ["google/gemma-4-31b-it:free", "google/gemma-4-26b-a4b-it:free"]
for attempt in range(30):
    for m in list(todo):
        req = urllib.request.Request("https://openrouter.ai/api/v1/chat/completions",
            data=json.dumps({"model": m, "messages": [{"role": "user", "content": prompt}]}).encode(),
            headers={"Authorization": "Bearer " + k, "Content-Type": "application/json"})
        try:
            txt = json.load(urllib.request.urlopen(req, timeout=300))["choices"][0]["message"]["content"]
        except urllib.error.HTTPError as e:
            print(attempt, m, e.code, flush=True); continue
        except Exception as e:
            print(attempt, m, repr(e)[:120], flush=True); continue
        name = m.split("/")[1].replace(":free", "")
        (out / f"{name}.txt").write_text(txt)
        s, j = extract_blocks(txt)
        print(json.dumps({"model": m, "blocks": bool(s and j), "head": txt[:200]}), flush=True)
        todo.remove(m)
    if not todo: break
    time.sleep(180)
