#!/bin/bash
# Consolida los *.time.txt (GNU time -v) y el disco de todas las herramientas en un TSV.
# Uso: bash resumen_recursos.sh <dir_con_resultados> > resumen_recursos.tsv
#   Busca recursivamente: starfusion.time.txt kallisto.time.txt pizzly.time.txt
#                         star.time.txt arriba.time.txt jaffa.time.txt
# Columnas: herramienta/etapa, muestra, wall_s, user_s, sys_s, cpu_pct, rss_max_gb, disco_pico_gb, ruta
set -uo pipefail
ROOT="${1:?Uso: bash $0 <directorio>}"
printf "etapa\tmuestra\twall_s\tuser_s\tsys_s\tcpu_pct\trss_max_gb\tdisco_pico_gb\truta\n"
find "$ROOT" -name '*.time.txt' | sort | while read -r f; do
  etapa=$(basename "$f" .time.txt); dir=$(dirname "$f")
  muestra=$(echo "$f" | grep -oE 'SRR[0-9]+' | head -1)
  awk -v e="$etapa" -v m="$muestra" -v d="$dir" -v f="$f" '
    function secs(t,  a,n){n=split(t,a,":"); return n==3?a[1]*3600+a[2]*60+a[3]:a[1]*60+a[2]}
    /Elapsed \(wall/{w=secs($NF)} /User time/{u=$NF} /System time/{s=$NF}
    /Percent of CPU/{c=$NF; sub("%","",c)} /Maximum resident/{r=$NF/1048576}
    END{ pk="NA"; if ((getline x < (d "/disco_pico_kb.txt"))>0) pk=sprintf("%.2f", x/1048576)
         printf "%s\t%s\t%s\t%s\t%s\t%s\t%.2f\t%s\t%s\n", e,m,w,u,s,c,r,pk,f }' "$f"
done
