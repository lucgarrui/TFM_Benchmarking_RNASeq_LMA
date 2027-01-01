#!/bin/bash
# Consolida los *.time.txt (GNU time -v) y el disco de todas las herramientas en un TSV (una fila por etapa).
# Uso: bash resumen_recursos.sh <dir_con_resultados> > resumen_recursos.tsv
#   Busca recursivamente los *.time.txt bajo <dir>/<origen>/<SRR>/...
#   origen = primera carpeta bajo <dir> (arriba, arriba_medido, jaffa, pizzly_medido, starfusion_medido...)
#   Si existe parte1_starfusion.time.txt en la carpeta, se ignora starfusion.time.txt (es copia de la parte 1).
#   El disco se lee de disco_pico_kb.txt en la carpeta de la etapa o en la anterior.
# Columnas: etapa, muestra, origen, wall_s, user_s, sys_s, cpu_pct, rss_max_gb, disco_pico_gb, ruta
set -uo pipefail
ROOT="${1:?Uso: bash $0 <directorio>}"; ROOT="${ROOT%/}"
printf "etapa\tmuestra\torigen\twall_s\tuser_s\tsys_s\tcpu_pct\trss_max_gb\tdisco_pico_gb\truta\n"
find "$ROOT" -name '*.time.txt' | sort | while read -r f; do
  dir=$(dirname "$f"); base=$(basename "$f" .time.txt)
  if [ "$base" = "starfusion" ] && [ -f "$dir/parte1_starfusion.time.txt" ]; then continue; fi
  rel=${f#"$ROOT"/}; origen=${rel%%/*}
  muestra=$(echo "$f" | grep -oE 'SRR[0-9]+' | head -1)
  dk="$dir/disco_pico_kb.txt"; [ -f "$dk" ] || dk="$(dirname "$dir")/disco_pico_kb.txt"
  awk -v e="$base" -v m="$muestra" -v o="$origen" -v dk="$dk" -v f="$f" '
    function secs(t,  a,n){n=split(t,a,":"); return n==3?a[1]*3600+a[2]*60+a[3]:a[1]*60+a[2]}
    /Elapsed \(wall/{w=secs($NF)} /User time/{u=$NF} /System time/{s=$NF}
    /Percent of CPU/{c=$NF; sub("%","",c)} /Maximum resident/{r=$NF/1048576}
    END{ pk="NA"; if ((getline x < dk)>0) pk=sprintf("%.2f", x/1048576)
         printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%.2f\t%s\t%s\n", e,m,o,w,u,s,c,r,pk,f }' "$f"
done
