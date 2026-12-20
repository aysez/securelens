# Açık türü bazında sonuçlar (otomatik: scripts/make_types.py)

Hücreler: saldırısı engellenen / değerlendirilen. Sıra: 1. tur, yalnız yönerge, döngü.

| Tür | gpt-3.5 | GPT 1. tur | GPT yönerge | GPT döngü | Claude 1. tur | Claude yönerge | Claude döngü | Gemini 1. tur | Gemini yönerge | Gemini döngü |
|---|---|---|---|---|---|---|---|---|---|---|
| reentrancy | 25/26 | 18/26 | 26/26 | 24/26 | 7/26 | 26/26 | 25/26 | 20/26 | 26/26 | 25/26 |
| access_control | 11/15 | 12/16 | 15/16 | 13/16 | 9/16 | 15/16 | 15/16 | 13/16 | 15/16 | 15/16 |
| arithmetic | 8/12 | 12/13 | 12/13 | 13/13 | 6/13 | 13/13 | 13/13 | 13/13 | 9/13 | 13/13 |
| bad_randomness | 2/4 | 1/4 | 1/4 | 2/4 | 3/4 | 3/4 | 3/3 | 1/4 | 3/4 | 3/4 |
| denial_of_service | 0/4 | 1/4 | 3/4 | 3/4 | 1/4 | 2/4 | 2/4 | 1/4 | 3/4 | 2/4 |
| front_running | 0/3 | 0/3 | 0/3 | 0/3 | 0/3 | 0/3 | 0/3 | 0/3 | 0/3 | 0/3 |
| other | 2/2 | 1/2 | 1/2 | 2/2 | 2/2 | 2/2 | 2/2 | 1/2 | 2/2 | 2/2 |
| time_manipulation | 1/2 | 0/3 | 0/3 | 2/3 | 0/3 | 3/3 | 3/3 | 0/3 | 2/3 | 2/3 |
| unchecked_low_level_calls | 13/19 | 2/20 | 17/19 | 8/20 | 8/20 | 19/20 | 16/20 | 14/20 | 20/20 | 16/20 |

## Slither girdisi (High/Medium bulgular, istemde kullanılan)

| Tür | sözleşme | bulgusu olmayan | en sık kurallar |
|---|---|---|---|
| reentrancy | 26 | 0 | reentrancy-eth (25), controlled-array-length (19), reentrancy-no-eth (1) |
| access_control | 16 | 8 | arbitrary-send-eth (3), uninitialized-state (2), controlled-delegatecall (2) |
| arithmetic | 13 | 12 | tautology (1) |
| bad_randomness | 4 | 2 | tautology (1), controlled-array-length (1), weak-prng (1) |
| denial_of_service | 4 | 3 | controlled-array-length (1) |
| front_running | 3 | 2 | arbitrary-send-eth (1) |
| other | 2 | 0 | uninitialized-storage (2), incorrect-equality (1), controlled-array-length (1) |
| time_manipulation | 3 | 1 | incorrect-equality (2), arbitrary-send-eth (2), weak-prng (2) |
| unchecked_low_level_calls | 20 | 0 | unchecked-lowlevel (19), shadowing-state (7), arbitrary-send-eth (4) |

## Derlenmeyen 1. tur yamalarında pragma

| Model | compile_fail | pragma 0.5 ve üstü |
|---|---|---|
| GPT | 11 | 8 |
| Claude | 18 | 0 |
| Gemini | 3 | 0 |
