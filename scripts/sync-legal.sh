#!/usr/bin/env bash
# Copia os textos legais de docs/legal/ para o app e para as páginas públicas
# (docs/legal/README.md, "Cópias e teste"). Rodar depois de cada mudança nos
# textos, no mesmo commit. O teste do app recusa cópias diferentes da fonte.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
for doc in terms_of_use privacy_policy; do
  for dest in app/assets/legal web/legal; do
    mkdir -p "$root/$dest"
    cp "$root/docs/legal/$doc.md" "$root/$dest/$doc.md"
  done
done
echo "Textos legais copiados para app/assets/legal/ e web/legal/."
