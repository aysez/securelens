#!/bin/bash
# 65 yeni sözleşmede: önce kontrol (yalnız yönerge), sonra test geri beslemeli döngü. Kullanım: scripts/run_new65.sh <model>
M=$1
for c in access_control arithmetic bad_randomness denial_of_service front_running other time_manipulation unchecked_low_level_calls; do
  python3 scripts/ablation_guidance.py --model "$M" --category $c
done
for c in access_control arithmetic bad_randomness denial_of_service front_running other time_manipulation unchecked_low_level_calls; do
  python3 scripts/repair_loop.py --model "$M" --category $c
done
