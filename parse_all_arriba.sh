#!/bin/bash
# Parsea las 9 muestras de Arriba y las consolida. Ejecutar desde la raíz del repositorio,
# tras recoger las tablas con scripts/recoger_tablas.sh (results/tablas_crudas/arriba/).
set -uo pipefail
mkdir -p results/arriba_parsed
for srr in SRR8616091 SRR8615687 SRR8616218 SRR8615343 SRR8615361 SRR8615585 SRR8615512 SRR8615754 SRR8616133; do
  in="results/tablas_crudas/arriba/${srr}/fusions.tsv"
  out="results/arriba_parsed/${srr}_arriba.tsv"
  if [ -f "$in" ]; then
    echo "Parseando $srr..."; Rscript scripts/parse_arriba.R "$in" "$out" "$srr"
  else
    echo "⚠️ No existe $in"
  fi
done
echo "Uniendo..."
first=$(ls results/arriba_parsed/*_arriba.tsv | head -1)
head -1 "$first" > results/arriba_global.tsv
for f in results/arriba_parsed/*_arriba.tsv; do tail -n +2 "$f" >> results/arriba_global.tsv; done
echo "✅ results/arriba_global.tsv"; wc -l results/arriba_global.tsv
