#!/bin/bash

# Crear carpeta para los TSV parseados
mkdir -p ~/TFM/results/pizzly_parsed

# Bucle para las 9 muestras del panel
for srr in SRR8616091 SRR8615687 SRR8616218 SRR8615343 SRR8615361 SRR8615585 SRR8615512 SRR8615754 SRR8616133; do
  json_file="results/pizzly/${srr}/pizzly_output.json"
  tsv_file="results/pizzly_parsed/${srr}_pizzly.tsv"

  if [ -f "$json_file" ]; then
    echo "Parseando $srr..."
    Rscript scripts/parse_pizzly.R "$json_file" "$tsv_file"
  else
    echo "⚠️ No se encontró el JSON para $srr"
  fi
done

# Unir todos los TSV en un solo archivo global
echo "Uniendo todos los resultados..."
head -1 results/pizzly_parsed/SRR8616091_pizzly.tsv > results/pizzly_global.tsv
for f in results/pizzly_parsed/*_pizzly.tsv; do
  tail -n +2 "$f" >> results/pizzly_global.tsv
done

echo "✅ Resultados consolidados en results/pizzly_global.tsv"
wc -l results/pizzly_global.tsv
