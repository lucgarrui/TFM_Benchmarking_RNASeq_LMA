#!/bin/bash
# Copia al repositorio las tablas de fusiones y los ficheros de medición (ligeros) de
# una herramienta, con estructura results/tablas_crudas/<etiqueta>/<SRR>/.
# No copia BAM, JSON de Pizzly ni intermedios.
#
# Uso (desde la raíz del repo; <dir> es donde están las salidas en esa máquina):
#   bash scripts/recoger_tablas.sh arriba      ~/TFM_scripts/results
#   bash scripts/recoger_tablas.sh jaffa       ~/TFM_scripts/results/jaffa
#   bash scripts/recoger_tablas.sh starfusion  ~/results/starfusion                 starfusion_original
#   bash scripts/recoger_tablas.sh starfusion  ~/TFM_scripts/results/medicion/starfusion  starfusion_medido
#   bash scripts/recoger_tablas.sh pizzly      ~/TFM/results/medicion/pizzly        pizzly_medido
# 3er argumento opcional: etiqueta de destino (por defecto, el nombre de la herramienta).
set -uo pipefail
tool="${1:?herramienta: arriba|jaffa|starfusion|pizzly}"; src="${2:?directorio origen}"; label="${3:-$tool}"
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
n=0
for srr in SRR8616091 SRR8615687 SRR8616218 SRR8615343 SRR8615361 SRR8615585 SRR8615512 SRR8615754 SRR8616133; do
  dst="$REPO/results/tablas_crudas/$label/$srr"; mkdir -p "$dst"
  case "$tool" in
    arriba)
      d="$src/${srr}_arriba"; s="$src/star_bams/${srr}_star"
      cp -p "$d"/fusions.tsv "$d"/arriba.time.txt "$d"/arriba.log "$dst/" 2>/dev/null   # fusions.discarded.tsv NO se copia: es enorme
      cp -p "$s"/star.time.txt "$s"/Log.final.out "$dst/" 2>/dev/null ;;
    jaffa)
      d="$src/${srr}_jaffa"
      cp -p "$d"/jaffa_results.csv "$d"/jaffa.time.txt "$d"/disco_pico_kb.txt "$dst/" 2>/dev/null ;;
    starfusion)
      d="$src/${srr}_starfusion"; [ -d "$d" ] || d="$src/${srr}"
      cp -p "$d"/star-fusion.fusion_predictions.tsv "$d"/star-fusion.fusion_predictions.abridged.tsv \
            "$d"/starfusion.time.txt "$d"/disco_*.txt "$d"/entorno_info.txt "$d"/versiones.txt "$dst/" 2>/dev/null ;;
    pizzly)
      d="$src/${srr}"
      cp -p "$d"/kallisto.time.txt "$d"/pizzly.time.txt "$d"/disco_*.txt "$d"/entorno_info.txt \
            "$d"/versiones.txt "$d"/kallisto_index_inspect.txt "$d"/abundance.tsv "$d"/run_info.json "$dst/" 2>/dev/null ;;
    *) echo "Herramienta desconocida: $tool" >&2; exit 1 ;;
  esac
  c=$(find "$dst" -type f | wc -l); [ "$c" -eq 0 ] && rmdir "$dst" && echo "⚠️  $srr: nada que copiar en $src" || { echo "✔ $srr: $c ficheros"; n=$((n+1)); }
done
echo "Muestras con datos: $n/9 → $REPO/results/tablas_crudas/$label/"
