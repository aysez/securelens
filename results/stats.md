# Eşleştirilmiş karşılaştırmalar ve döngü tanılamaları (otomatik: scripts/make_stats.py)

\* Gemini döngüsü Claude'un testleriyle koştu.

## Kesin McNemar testi

b = yalnız A'da engellenen, c = yalnız B'de engellenen sözleşme sayısı.

| Model | Küme | A → B | b | c | p |
|---|---|---|---|---|---|
| GPT-6.3 Astra | Reentrancy (26) | 1. tur → yalnız yönerge | 0 | 8 | 0.0078 |
| GPT-6.3 Astra | Reentrancy (26) | 1. tur → döngü | 0 | 6 | 0.0312 |
| GPT-6.3 Astra | Reentrancy (26) | yalnız yönerge → döngü | 2 | 0 | 0.5000 |
| GPT-6.3 Astra | Yeni 65 | 1. tur → yalnız yönerge | 0 | 20 | 0.0000 |
| GPT-6.3 Astra | Yeni 65 | 1. tur → döngü | 0 | 14 | 0.0001 |
| GPT-6.3 Astra | Yeni 65 | yalnız yönerge → döngü | 13 | 6 | 0.1671 |
| GPT-6.3 Astra | Tümü (91) | 1. tur → yalnız yönerge | 0 | 28 | 0.0000 |
| GPT-6.3 Astra | Tümü (91) | 1. tur → döngü | 0 | 20 | 0.0000 |
| GPT-6.3 Astra | Tümü (91) | yalnız yönerge → döngü | 15 | 6 | 0.0784 |
| Claude Opus 5.5 | Reentrancy (26) | 1. tur → yalnız yönerge | 0 | 19 | 0.0000 |
| Claude Opus 5.5 | Reentrancy (26) | 1. tur → döngü | 0 | 18 | 0.0000 |
| Claude Opus 5.5 | Reentrancy (26) | yalnız yönerge → döngü | 1 | 0 | 1.0000 |
| Claude Opus 5.5 | Yeni 65 | 1. tur → yalnız yönerge | 0 | 28 | 0.0000 |
| Claude Opus 5.5 | Yeni 65 | 1. tur → döngü | 0 | 26 | 0.0000 |
| Claude Opus 5.5 | Yeni 65 | yalnız yönerge → döngü | 6 | 4 | 0.7539 |
| Claude Opus 5.5 | Tümü (91) | 1. tur → yalnız yönerge | 0 | 47 | 0.0000 |
| Claude Opus 5.5 | Tümü (91) | 1. tur → döngü | 0 | 44 | 0.0000 |
| Claude Opus 5.5 | Tümü (91) | yalnız yönerge → döngü | 7 | 4 | 0.5488 |
| Gemini 4 Neon* | Reentrancy (26) | 1. tur → yalnız yönerge | 0 | 6 | 0.0312 |
| Gemini 4 Neon* | Reentrancy (26) | 1. tur → döngü | 0 | 5 | 0.0625 |
| Gemini 4 Neon* | Reentrancy (26) | yalnız yönerge → döngü | 1 | 0 | 1.0000 |
| Gemini 4 Neon* | Yeni 65 | 1. tur → yalnız yönerge | 4 | 15 | 0.0192 |
| Gemini 4 Neon* | Yeni 65 | 1. tur → döngü | 1 | 11 | 0.0063 |
| Gemini 4 Neon* | Yeni 65 | yalnız yönerge → döngü | 8 | 7 | 1.0000 |
| Gemini 4 Neon* | Tümü (91) | 1. tur → yalnız yönerge | 4 | 21 | 0.0009 |
| Gemini 4 Neon* | Tümü (91) | 1. tur → döngü | 1 | 16 | 0.0003 |
| Gemini 4 Neon* | Tümü (91) | yalnız yönerge → döngü | 9 | 7 | 0.8036 |

## Döngü tanılamaları

| Model | Küme | geçerli test yok | 0. turda LLM testini geçti | onarım turu gerekti | LLM testi geçti ama hakem: functional_fail | LLM testi geçti ama hakem: not_mitigated |
|---|---|---|---|---|---|---|
| GPT-6.3 Astra | Reentrancy (26) | 2 | 16 | 8 | 2 | 0 |
| GPT-6.3 Astra | Yeni 65 | 29 | 6 | 30 | 3 | 1 |
| Claude Opus 5.5 | Reentrancy (26) | 0 | 8 | 18 | 1 | 0 |
| Claude Opus 5.5 | Yeni 65 | 0 | 27 | 37 | 7 | 3 |
| Gemini 4 Neon* | Reentrancy (26) | 0 | 20 | 6 | 1 | 0 |
| Gemini 4 Neon* | Yeni 65 | 1 | 45 | 19 | 8 | 3 |
