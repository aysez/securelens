# SecureLens: LLM'lerin akıllı sözleşme yamaları saldırıyı gerçekten durduruyor mu?

BİL598 Blokzincir dönem projesi. Bu proje iki şey yapar:

- **Yeniden üretim:** Bobadilla, Jin ve Monperrus'un makalesindeki deneyi tekrarlar: *Do Automated Fixes Truly Mitigate Smart Contract Exploits?* (IEEE TSE 2026, doi:10.1109/TSE.2025.3618123). Makalenin SolGPT (gpt-3.5) yamalarını, makalenin kullandığı hakemle yeniden değerlendirir. Hakem, **sb-heists** Hardhat düzeneğindeki işlev kontrolü ve gerçek exploit testleridir.
- **Genişletme:** Aynı SolGPT istemini üç güncel modelle (GPT-6.3 Astra, Claude Opus 5.5, Gemini 4 Neon) çalıştırır. Bunu 26 reentrancy sözleşmesinde ve 8 başka açık türünden 65 yeni sözleşmede, toplam 91 sözleşmede yapar. Her modelin 1. tur yaması iki yolla iyileştirilir:
  - **Yalnız yönerge (kontrol):** Modele "arayüzü koru, yeni ön koşul ekleme" yönergesi verilir, test sonucu verilmez.
  - **Test geri beslemeli döngü:** Model kendi saldırı testini yazar, yamayı bu testle dener ve başarısız olursa test çıktısıyla en fazla 3 tur onarır.

![Mimari](results/figures/fig0_mimari.png)

## Ana bulgular

Hakem her zaman sb-heists'in insan yazımı testleridir. Döngüde bu testler hiç kullanılmaz. Tüm sayılar `results/tables.md` dosyasından gelir. Bu dosyayı `scripts/make_tables.py` CSV'lerden üretir, sayılar elle yazılmaz.

| Saldırısı engellenen yama (65 yeni sözleşme) | 1. tur | Yalnız yönerge | Döngü |
|---|---|---|---|
| GPT-6.3 Astra | 29/65 | **49/64** | 43/65 |
| Claude Opus 5.5 | 29/65 | **57/65** | 54/64 |
| Gemini 4 Neon | 43/65 | **54/65** | 53/65 * |
| gpt-3.5 (SolGPT, makale) | 37/61 | – | – |

\* Gemini saldırı testi yazmayı reddetti. Bu yüzden Gemini'nin döngüsü Claude'un yazdığı testlerle koştu.

- **İyileşmenin çoğu yönergeden geliyor.** 1. turdaki başarısızlıkların büyük kısmı `functional_fail` sonucu, yani yama saldırıyı durduruyor ama sözleşmenin işlevini bozuyor. Yalnız yönerge veren kontrol koşusu bu kaybı kapatıyor. Test geri beslemesi kontrolün üstüne bir şey eklemiyor, birkaç sözleşmede geride bile kalıyor.
- **Modellerin güvenlik davranışı farklı.** Saldırı testi yazma isteklerinde:
  - Claude 104 isteğin hiçbirini engellemedi.
  - GPT-6.3'te 216 isteğin 118'i OpenAI platform filtresine takıldı, 5'ini model reddetti.
  - 6 Gemini 4 modelinin hepsi reddetti.
  - Ücretsiz Gemma 4 sürekli HTTP 429 verdi, bu yüzden ölçülemedi.

  Ayrıntı: `results/probe/README.md`.

![Yöntem karşılaştırması](results/figures/fig1_yontem_karsilastirma.png)

## Dizin yapısı

```
scripts/
  gen_solgpt_prompt.py   SolGPT istemini birebir kurar, seçilen modele 1. tur yamayı ürettirir
  gen_all.sh             8 yeni kategoride 1. tur yamaları üretir
  ablation_guidance.py   kontrol kolu: yalnız yönerge (test sonucu yok)
  repair_loop.py         test geri beslemeli onarım döngüsü (--tests-from ile çapraz model)
  run_new65.sh           65 sözleşmede kontrol + döngü
  evaluate.py            hakem: yamayı sb-heists'te koşturur (Docker içinde, kilitli)
  demo.py                tek sözleşme demosu: açık → yama → hakem kararı (ana makinede çalışır, hakemi Docker'da çağırır)
  eval_all.sh            8 kategoriyi değerlendirir (PATCH_ROOT ile kol seçilir)
  make_tables.py         results/tables.md
  make_figures.py        results/figures/fig1-3
  make_stats.py          results/stats.md (McNemar, döngü tanılamaları)
  make_types.py          results/types.md (açık türü bazında sonuçlar, Slither kapsamı)
  make_architecture.py   results/figures/fig0_mimari (deney akışı), fig0b_zincir (zincir üstü/dışı)
  probe_testgen.py       Gemini modellerinin test yazma isteğine yanıtı (RQ3)
  probe_gemma.py         OpenRouter Gemma denemesi (RQ3)
  setup_vendor.sh        veri seti + makale depolarını sabit sürümle indirir
results/
  patches/<model>/<kategori>/<sözleşme>/   1. tur yamalar (gpt-3.5: makalenin RepairComp deposundan)
  ablation_patches/      kontrol kolu yamaları
  loop/, loop_patches/   döngü turları, LLM testleri, summary.json; son yamalar
  eval/*.csv             hakem sonuçları (sözleşme, yama, durum, süre, ayrıntı)
  logs/*.jsonl           her model çağrısının kaydı
  probe/                 model reddi / filtre kayıtları
  personalized/          (depoda yok) kişisel CLI ayarlarıyla yapılan ilk deneme; analize dahil değil
  tables.md, figures/
vendor/                  makalenin depoları (aşağıda sabitlenmiş sürümler)
```

## Kurulum

Gerekenler: Docker, Python 3.10+, git.

```bash
# 1) Veri seti ve makalenin depoları (sabit sürümler: sb-heists ac0fbc2, RepairComp d5a65157, solgpt c7111c6)
#    91 exploit testinin indiğini de kontrol eder; tekrar çalıştırılabilir
bash scripts/setup_vendor.sh

# 2) Hakem ortamı (Node 20 + Hardhat + Python)
docker build -t securelens:0.1 .

# 3) Grafik bağımlılığı (yalnızca make_figures / make_architecture için)
python3 -m pip install -r requirements.txt
```

## Demo

`scripts/demo.py` tek bir sözleşme için tüm akışı gösterir:

1. Orijinal sözleşme hakemde koşturulur: exploit başarılı olmalı (açık gerçekten var).
2. Seçilen modelin yaması, orijinale göre farkıyla gösterilir.
3. Yama hakemde koşturulur: işlev kontrolü + insan yazımı exploit.
4. Hakemin kararı, deneyde kaydedilmiş kararla yan yana yazılır.

Varsayılan mod deneyde üretilmiş yamaları kullanır; model çağrısı, internet ya da kota gerekmez. Gerekenler: `securelens:0.1` imajı ve `vendor/` depoları.

```bash
# sözleşmeleri ve kayıtlı kararları listele (1. tur / yalnız yönerge / döngü)
python3 scripts/demo.py --list --category reentrancy --model claude-opus-5-5

# aynı sözleşme, iki kol: 1. tur yaması işlevi bozuyor, yalnız yönerge yaması saldırıyı engelliyor
python3 scripts/demo.py --category reentrancy --contract 0x23a9 --model claude-opus-5-5 --arm round1
python3 scripts/demo.py --category reentrancy --contract 0x23a9 --model claude-opus-5-5 --arm guidance

# canlı: modeli şimdi çağırır (yalnız 1. tur; yama results/demo/ altına yazılır)
python3 scripts/demo.py --category reentrancy --contract simple_dao --model gpt-6.3-astra --live
```

`--contract` sözleşme adının başını kabul eder. `--skip-original` 1. adımı atlar, `--diff-lines` fark çıktısının uzunluğunu ayarlar. Bir demo yaklaşık 5–15 saniye sürer (canlı modda buna model yanıt süresi eklenir).

## Akıllı sözleşmeler, dağıtım ve testler

- **Sözleşmeler (orijinal):** `vendor/sb-heists/smartbugs-curated/0.4.x/contracts/dataset/<kategori>/<ad>.sol`
- **Yamalar:** `results/patches/`, `results/ablation_patches/`, `results/loop_patches/` altında `<model>/<kategori>/<ad>/<ad>_1round.sol`
- **Hakem testleri:** `vendor/sb-heists/smartbugs-curated/0.4.x/test/<kategori>/<ad>_test.js`; saldırgan sözleşmeler `contracts/<kategori>/<ad>_attack.sol`
- **LLM'in yazdığı testler:** `results/loop/<model>/<kategori>/<ad>/` (saldırgan sözleşme, test dosyası, her turun kaydı)
- **Dağıtım:** Sözleşmeler yalnız yerel Hardhat Network'e, her test başında yeniden yüklenir; gerçek ağ ya da kalıcı dağıtım adresi yoktur. Ağ ayarları (`hardhat.config.js`): hardfork `shanghai`, başlangıç tarihi 2018-12-31, solc 0.4.24 / 0.4.25 (optimizer açık, 200 run).
- **Sürümler (Docker imajı):** Node 20.20.2, Hardhat 2.22.5, hardhat-toolbox 5.0.0, ethers 6.13.0, chai 4.4.1, mocha 10.4.0, Python 3.11.

## Sonuçları yeniden üretmek

Model çağrısı gerektirmeyen adımlar, depodaki yamalardan aynı sayıları yeniden üretir:

```bash
# reentrancy (26) — örnek: gpt-3.5 yamaları
docker run --rm -v "$PWD:/work/sl" -w /work/sl securelens:0.1 bash -c \
  "ln -sfn /deps/node_modules vendor/sb-heists/smartbugs-curated/0.4.x/node_modules && \
   python3 scripts/evaluate.py --patches results/patches/gpt-3.5-turbo-solgpt --category reentrancy \
   --out results/eval/gpt-3.5-turbo-solgpt_reentrancy.csv"

# 8 yeni kategori (65): 1. tur, kontrol ve döngü kolları
scripts/eval_all.sh gpt-6.3-astra
PATCH_ROOT=results/ablation_patches scripts/eval_all.sh gpt-6.3-astra
PATCH_ROOT=results/loop_patches     scripts/eval_all.sh gpt-6.3-astra

# orijinal sözleşmelerin gerçekten açık olduğunun kontrolü (beklenen: hepsi not_mitigated)
scripts/eval_all.sh gpt-3.5-turbo-solgpt --original

python3 scripts/make_tables.py && python3 scripts/make_figures.py && python3 scripts/make_architecture.py && python3 scripts/make_stats.py && python3 scripts/make_types.py
```

Yeni yama üretmek için model çağrısı gerekir. Modeller resmi CLI'larla, abonelik hesaplarıyla çağrıldı (API anahtarı kullanılmadı):

| Model | CLI | İzolasyon |
|---|---|---|
| GPT-6.3 Astra | `codex exec` | `--ignore-user-config --ignore-rules --disable apps --disable plugins`, salt okuma |
| Claude Opus 5.5 | `claude -p` | `--setting-sources ""`, sabit sistem istemi, ayrı hesap (`SL_CLAUDE_CONFIG`) |
| Gemini 4 Neon | `agy -p` | `--sandbox` |

```bash
python3 scripts/gen_solgpt_prompt.py --model claude-opus-5-5 --category reentrancy --rounds 1
python3 scripts/ablation_guidance.py --model claude-opus-5-5 --category reentrancy
python3 scripts/repair_loop.py       --model claude-opus-5-5 --category reentrancy
python3 scripts/repair_loop.py       --model gemini-4-neon-medium --category reentrancy --tests-from claude-opus-5-5
```

LLM çıktıları deterministik değildir. Yeniden üretilen yamalar birebir aynı çıkmaz. Bu yüzden raporlanan sonuçların yamaları ve ham model çıktıları depoda saklanır.

## Geçerlilik notları

- **Yeniden üretim:** gpt-3.5 yamaları makalenin RepairComp deposundan alındı. 4 sözleşmenin yaması depoda yok, bu yüzden yeni kategorilerde n=61.
- **Eksik koşular:**
  - Claude döngüsünde 1 sözleşme (etheraffle) zaman aşımına uğradı (n=64).
  - GPT kontrol kolunda 1 sözleşme kota bitince üretilemedi (n=64).
  - GPT'nin döngüsünde 91 sözleşmenin 31'inde geçerli test elde edilemedi. Bunların 10'unda tüm denemeler platform filtresine takıldı. Kalanlarda yazılan test, orijinal sözleşmede doğrulamayı geçemedi. Geçerli test olmayan sözleşmelerde 1. tur yama değiştirilmeden hakeme gitti.
- **Kota ve paralel çalışma:** Kota dolan çağrıların sonuçları silindi ve o çağrılar yeniden koşturuldu (`QuotaError`). Paralel değerlendirmeler ortak Hardhat dizininde çakıştığı için `evaluate.py` bir kilitle tek tek çalışır. Etkilenen değerlendirmeler yeniden koşturuldu.

## Lisanslar ve yapay zekâ kullanımı

Bu deponun kendi kodu MIT lisanslıdır (`LICENSE`). Çalışma şu açık kaynak depoları kullanır. Depolar `vendor/` altına klonlanır ve bu depoya dahil edilmez; kendi lisanslarıyla gelirler:

| Depo | Kullanım | Lisans |
|---|---|---|
| [ASSERT-KTH/sb-heists](https://github.com/ASSERT-KTH/sb-heists) (`ac0fbc2`) | SmartBugs-curated sözleşmeleri, insan yazımı exploit ve işlev testleri, Hardhat düzeneği (hakem) | MIT (© 2024 ASSERT) |
| [ASSERT-KTH/RepairComp](https://github.com/ASSERT-KTH/RepairComp) (`d5a65157`) | SolGPT girdileri (sözleşme + Slither bulguları), gpt-3.5 yamaları, makalenin sonuç tabloları | MIT (© 2024 ASSERT) |
| [ASSERT-KTH/solgpt](https://github.com/ASSERT-KTH/solgpt) (`c7111c6`) | SolGPT istem biçimi ve yama çıkarma kuralı (birebir izlendi; betik bu depoda yeniden yazıldı) | BSD 3-Clause (© 2023 enaples) |

`evaluate.py`, sb-heists'in `evaluator` modülündeki SolidityPatchStrategy yöntemini izler (yeniden yazıldı). SmartBugs-curated veri seti sb-heists deposunun içinde gelir.

Bu deponun betikleri yapay zekâ asistanı (Claude Code) yardımıyla yazıldı. Deney tasarımı, karar noktaları ve tüm sonuçların kontrolü öğrenciye aittir. Deneyde değerlendirilen modeller yukarıdaki tabloda listelenmiştir.
