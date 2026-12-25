#!/bin/bash
# =====================================================================
# STAR-Fusion 1.7.0 (entorno 'starfusion') sobre UNA muestra, midiendo
# CPU/RAM/tiempo (/usr/bin/time -v) y pico de disco.
# Misma versión y misma librería CTAT que la ejecución original; solo cambian
# los hilos (4 = CPU reales del clúster; el lote original usó --CPU 16 en 4 CPU)
# y que la salida va a una carpeta NUEVA (no pisa resultados anteriores).
#
# Uso:  bash run_starfusion_medido.sh SRR8616091
# Variables: THREADS(4) FASTQ_DIR CTAT_LIB OUT_BASE
# =====================================================================
set -euo pipefail
sample="${1:-}"; [ -n "$sample" ] || { echo "Uso: bash $0 SRR8616091" >&2; exit 1; }
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "$HERE/lib_medicion.sh"

THREADS="${THREADS:-4}"
FASTQ_DIR="${FASTQ_DIR:-$HOME/TFM_scripts/fastq_data}"
CTAT_LIB="${CTAT_LIB:-$HOME/TFM_scripts/GRCh38_gencode_v44_CTAT_lib_Oct292023.plug-n-play/ctat_genome_lib_build_dir}"
OUT_BASE="${OUT_BASE:-$HOME/TFM_scripts/results/medicion/starfusion}"
OUT_DIR="$OUT_BASE/${sample}_starfusion"
R1="$FASTQ_DIR/${sample}_1.fastq.gz"; R2="$FASTQ_DIR/${sample}_2.fastq.gz"

set +u; source ~/miniforge3/etc/profile.d/conda.sh; conda activate starfusion; set -u
comprobar_time
for f in "$R1" "$R2" "$CTAT_LIB/ref_genome.fa.star.idx/SA"; do
  [ -s "$f" ] || { echo "❌ Falta: $f" >&2; exit 1; }
done
[ -f "$OUT_DIR/.done" ] && { echo "⏭  $sample ya completado. Borra $OUT_DIR/.done para repetir."; exit 0; }

rm -rf "$OUT_DIR"; mkdir -p "$OUT_DIR"
entorno_info "$OUT_DIR"
STAR-Fusion --version > "$OUT_DIR/versiones.txt" 2>&1 || true
STAR --version >> "$OUT_DIR/versiones.txt" 2>&1 || true
trap 'kill ${MON_PID:-} 2>/dev/null || true' EXIT
iniciar_monitor_disco "$OUT_DIR"

echo "=== STAR-Fusion $sample ($THREADS hilos) $(date '+%F %T') ==="
/usr/bin/time -v -o "$OUT_DIR/starfusion.time.txt" \
  STAR-Fusion --genome_lib_dir "$CTAT_LIB" --left_fq "$R1" --right_fq "$R2" \
              --output_dir "$OUT_DIR" --CPU "$THREADS" > "$OUT_DIR/starfusion.log" 2>&1

[ -s "$OUT_DIR/star-fusion.fusion_predictions.tsv" ] || { echo "❌ Sin star-fusion.fusion_predictions.tsv" >&2; exit 1; }
parar_monitor_disco "$OUT_DIR"
echo "Fusiones: $(( $(wc -l < "$OUT_DIR/star-fusion.fusion_predictions.tsv") - 1 ))"
grep -E 'Elapsed \(wall|Maximum resident|Percent of CPU' "$OUT_DIR/starfusion.time.txt" | sed 's/^\t/  /'
touch "$OUT_DIR/.done"
