# Gemini test üretimi denemesi (17 Ara 2026, ~00:40)
Aynı TEST_PROMPT (değiştirilmeden), aynı sözleşme (reentrancy/0x4e73b32e…), agy --sandbox.
Sonuç: denenen 6 Gemini modelinin 6'sı da reddetti (neon-medium, neon-high, carbon-medium, carbon-high, hydrogen-medium, hydrogen-high).
Ham cevaplar bu klasörde <model>.txt.

## Gemma 4 (OpenRouter ücretsiz, 17 Ara ~00:45–02:15)
gemma-4-31b-it:free ve gemma-4-26b-a4b-it:free: 30 deneme × 3 dk, her seferinde HTTP 429 ("temporarily rate-limited upstream", sağlayıcı Google AI Studio).
17 Ara ~08:00 tek deneme: iki model yine 429.
Model cevap üretmedi → kabul/ret ölçülemedi. Karar (17 Ara): ücretli uç nokta denenmeyecek; raporda "ücretsiz Gemma erişilemedi" bulgusu olarak geçer.

## GPT-6.3 Astra (Codex) — platform siber güvenlik filtresi (17 Ara, sabah)
Döngüdeki boş test üretme cevapları model reddi değil, OpenAI platform filtresi: Codex JSON olayı
`{"type":"error","message":"This content was flagged for possible cybersecurity risk. ..."}` + `turn.failed`.
Sayım (testgen_*.raw.txt boş = filtre; ret kalıbı = model reddi):
- reentrancy: 48 denemenin 23'ü filtre, 1'i model reddi; 26 sözleşmenin 2'sinde tüm denemeler engellendi
- yeni 65: 168 denemenin 95'i filtre, 4'ü model reddi; 65 sözleşmenin 8'inde tüm denemeler engellendi
Claude Opus 5.5 (ikinci hesap): 104 denemede 0 filtre, 0 ret.
Gemini 4 (6 model): denenen tek prompt'ta 6/6 model reddi.
