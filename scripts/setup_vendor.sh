#!/usr/bin/env bash
# Veri seti ve makalenin araçlarını, deneyde kullanılan sabit sürümlerle indirir.
#   sb-heists   : SmartBugs-curated sözleşmeleri + insan yazımı exploit/işlev testleri (hakem)
#   RepairComp  : ana makalenin yamaları (SolGPT/gpt-3.5 dahil)
#   solgpt      : SolGPT istem yapısı
# Kullanım: bash scripts/setup_vendor.sh          (hedef: ./vendor)
#           VENDOR_DIR=/baska/yol bash scripts/setup_vendor.sh
# Betik tekrar çalıştırılabilir: depo varsa yalnızca doğru sürüme geçer.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VENDOR_DIR="${VENDOR_DIR:-$ROOT/vendor}"
mkdir -p "$VENDOR_DIR"

fetch() {  # ad, url, commit
  local name=$1 url=$2 commit=$3 dir="$VENDOR_DIR/$1"
  if [ ! -d "$dir/.git" ]; then
    echo "→ $name indiriliyor"
    git clone --quiet "$url" "$dir"
  fi
  git -C "$dir" fetch --quiet origin || true
  git -C "$dir" checkout --quiet "$commit"
  echo "  $name @ $(git -C "$dir" rev-parse --short HEAD)"
}

fetch sb-heists  https://github.com/ASSERT-KTH/sb-heists.git  ac0fbc2
fetch RepairComp https://github.com/ASSERT-KTH/RepairComp.git d5a65157
fetch solgpt     https://github.com/ASSERT-KTH/solgpt.git     c7111c6

# Doğrulama: deneydeki 91 sözleşmenin her birinin exploit testi var mı?
TESTS="$VENDOR_DIR/sb-heists/smartbugs-curated/0.4.x/test"
n=$(find "$TESTS" -name '*_test.js' | wc -l | tr -d ' ')
echo "sb-heists exploit testi: $n (beklenen 91)"
if [ "$n" != "91" ]; then
  echo "UYARI: test sayısı beklenenden farklı; sürümü kontrol edin." >&2
  exit 1
fi
echo "Tamam. Sonraki adım: docker build -t securelens:0.1 ."
