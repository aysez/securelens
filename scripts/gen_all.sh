#!/bin/bash
# Kullanım: scripts/gen_all.sh <model> — reentrancy dışı 8 kategoride 1'er yama (pass@1) üretir.
M=$1
for c in access_control arithmetic bad_randomness denial_of_service front_running other time_manipulation unchecked_low_level_calls; do
  python3 scripts/gen_solgpt_prompt.py --model "$M" --category $c --rounds 1 2>&1 | tail -2
done
