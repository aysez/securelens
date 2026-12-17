#!/bin/bash
# Kullanım: scripts/eval_all.sh <ad> [--original]          -> results/patches/<ad>
#           PATCH_ROOT=results/ablation_patches scripts/eval_all.sh <ad>   -> çıktı adı <kök>_<ad>_<kat>.csv
# Reentrancy dışındaki 8 kategoriyi sırayla değerlendirir (Docker içinde, evaluate.py; evaluate.py kilitlidir).
T=$1; shift
R=${PATCH_ROOT:-results/patches}
P=""; [ "$R" != "results/patches" ] && P="$(basename $R | sed 's/_patches//')_"
for c in access_control arithmetic bad_randomness denial_of_service front_running other time_manipulation unchecked_low_level_calls; do
  [ -d "$R/$T/$c" ] || continue
  docker run --rm -v "$PWD:/work/sl" -w /work/sl securelens:0.1 bash -c "ln -sfn /deps/node_modules vendor/sb-heists/smartbugs-curated/0.4.x/node_modules && python3 scripts/evaluate.py --patches '$R/$T' --category $c --out 'results/eval/${P}${T}_${c}${1:+_original}.csv' $*" 2>&1 | tail -1
done
