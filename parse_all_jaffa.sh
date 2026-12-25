#!/bin/bash
# Parsea las 9 muestras de JAFFA y las consolida. Ejecutar desde la raíz del repositorio,
# tras recoger las tablas con scripts/recoger_tablas.sh (results/tablas_crudas/jaffa/).
set -uo pipefail
mkdir -p results/jaffa_parsed
for srr in SRR8616091 SRR8615687 SRR8616218 SRR8615343 SRR8615361 SRR8615585 SRR8615512 SRR8615754 SRR8616133; do
  in="results/tablas_crudas/jaffa/${srr}/jaffa_results.csv"
  out="results/jaffa_parsed/${srr}_jaffa.tsv"
  if [ -f "$in" ]; then
    echo "Parseando $srr..."; Rscript scripts/parse_jaffa.R "$in" "$out" "$srr"
  else
    echo "⚠️ No se encontró $in"
  fi
done
echo "Uniendo resultados..."
first=$(ls results/jaffa_parsed/*_jaffa.tsv | head -1)
head -1 "$first" > results/jaffa_global.tsv
for f in results/jaffa_parsed/*_jaffa.tsv; do tail -n +2 "$f" >> results/jaffa_global.tsv; done
echo "✅ results/jaffa_global.tsv"; wc -l results/jaffa_global.tsv
