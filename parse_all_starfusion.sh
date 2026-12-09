#!/bin/bash

mkdir -p results/starfusion_parsed

for srr in SRR8616091 SRR8615687 SRR8616218 SRR8615343 SRR8615361 SRR8615585 SRR8615512 SRR8615754 SRR8616133; do
  input_file="results/starfusion/${srr}_starfusion/star-fusion.fusion_predictions.tsv"
  output_file="results/starfusion_parsed/${srr}_starfusion.tsv"

  if [ -f "$input_file" ]; then
    echo "Parseando $srr..."
    Rscript scripts/parse_starfusion.R "$input_file" "$output_file"
  else
    echo "⚠️ No se encontró el archivo para $srr"
  fi
done

echo "Uniendo todos los resultados..."
head -1 results/starfusion_parsed/SRR8616091_starfusion.tsv > results/starfusion_global.tsv
for f in results/starfusion_parsed/*_starfusion.tsv; do
  tail -n +2 "$f" >> results/starfusion_global.tsv
done

echo "✅ Resultados consolidados en results/starfusion_global.tsv"
wc -l results/starfusion_global.tsv
