# SecureLens sonuç tabloları (otomatik üretildi: scripts/make_tables.py)

## Reentrancy (26 sözleşme)

| Model / yöntem | n | mitigated | functional_fail | compile_fail | not_mitigated |
|---|---|---|---|---|---|
| gpt-3.5-turbo-solgpt — 1. tur (SolGPT prompt) | 26 | 25 | 0 | 0 | 1 |
| gpt-3.5-turbo-solgpt — yalnız yönerge (kontrol) | – | – | – | – | – |
| gpt-3.5-turbo-solgpt — test geri beslemeli döngü | – | – | – | – | – |
| gpt-6.3-astra — 1. tur (SolGPT prompt) | 26 | 18 | 8 | 0 | 0 |
| gpt-6.3-astra — yalnız yönerge (kontrol) | 26 | 26 | 0 | 0 | 0 |
| gpt-6.3-astra — test geri beslemeli döngü | 26 | 24 | 2 | 0 | 0 |
| claude-opus-5-5 — 1. tur (SolGPT prompt) | 26 | 7 | 17 | 2 | 0 |
| claude-opus-5-5 — yalnız yönerge (kontrol) | 26 | 26 | 0 | 0 | 0 |
| claude-opus-5-5 — test geri beslemeli döngü | 26 | 25 | 1 | 0 | 0 |
| gemini-4-neon-medium — 1. tur (SolGPT prompt) | 26 | 20 | 6 | 0 | 0 |
| gemini-4-neon-medium — yalnız yönerge (kontrol) | 26 | 26 | 0 | 0 | 0 |
| gemini-4-neon-medium — test geri beslemeli döngü | – | – | – | – | – |
| gemini-4-neon-medium — döngü (Claude'un testleriyle) | 26 | 25 | 1 | 0 | 0 |

## Yeni 8 açık türü (65 sözleşme)

| Model / yöntem | n | mitigated | functional_fail | compile_fail | not_mitigated |
|---|---|---|---|---|---|
| gpt-3.5-turbo-solgpt — 1. tur (SolGPT prompt) | 61 | 37 | 8 | 3 | 13 |
| gpt-3.5-turbo-solgpt — yalnız yönerge (kontrol) | – | – | – | – | – |
| gpt-3.5-turbo-solgpt — test geri beslemeli döngü | – | – | – | – | – |
| gpt-6.3-astra — 1. tur (SolGPT prompt) | 65 | 29 | 24 | 11 | 1 |
| gpt-6.3-astra — yalnız yönerge (kontrol) | 64 | 49 | 6 | 8 | 1 |
| gpt-6.3-astra — test geri beslemeli döngü | 65 | 43 | 16 | 3 | 3 |
| claude-opus-5-5 — 1. tur (SolGPT prompt) | 65 | 29 | 17 | 16 | 3 |
| claude-opus-5-5 — yalnız yönerge (kontrol) | 65 | 57 | 4 | 2 | 2 |
| claude-opus-5-5 — test geri beslemeli döngü | 64 | 54 | 7 | 0 | 3 |
| gemini-4-neon-medium — 1. tur (SolGPT prompt) | 65 | 43 | 19 | 3 | 0 |
| gemini-4-neon-medium — yalnız yönerge (kontrol) | 65 | 54 | 3 | 6 | 2 |
| gemini-4-neon-medium — test geri beslemeli döngü | – | – | – | – | – |
| gemini-4-neon-medium — döngü (Claude'un testleriyle) | 65 | 53 | 9 | 0 | 3 |

## Döngü maliyeti ve LLM testlerinin geçerliliği

| Model | Kategori | n | geçerli test | LLM testini geçen | toplam LLM çağrısı | reddetme |
|---|---|---|---|---|---|---|
| claude-opus-5-5 | reentrancy | 26 | 26 | 26 | 50 | 0 |
| claude-opus-5-5 | yeni 65 | 64 | 64 | 64 | 109 | 0 |
| gemini-4-neon-medium+tests-claude-opus-5-5 | reentrancy | 26 | 26 | 26 | 6 | 0 |
| gemini-4-neon-medium+tests-claude-opus-5-5 | yeni 65 | 65 | 64 | 64 | 19 | 0 |
| gpt-6.3-astra | reentrancy | 26 | 24 | 23 | 58 | 0 |
| gpt-6.3-astra | yeni 65 | 65 | 36 | 10 | 245 | 0 |
