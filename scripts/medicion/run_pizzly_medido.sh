#!/bin/bash
# =====================================================================
# Pizzly 0.37.3 + kallisto 0.46.1 (entorno 'pizzly_env', local WSL2) sobre UNA
# muestra, midiendo CPU/RAM/tiempo (kallisto y pizzly por separado) y disco.
# Reproduce los comandos de la ejecución original (kallisto quant --fusion;
# pizzly -k 31) con el índice Ensembl 87. La salida va a una carpeta NUEVA.
#
# Uso:  bash run_pizzly_medido.sh SRR8616091
# Variables: THREADS(4) FASTQ_DIR REFS OUT_BASE
# Nota: la ejecución original no pasó -t a kallisto (1 hilo por defecto). Aquí se
#       usan 4 hilos para igualar los CPU del clúster; el resultado no cambia.
# =====================================================================
set -euo pipefail
sample="${1:-}"; [ -n "$sample" ] || { echo "Uso: bash $0 SRR8616091" >&2; exit 1; }
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "$HERE/lib_medicion.sh"

THREADS="${THREADS:-4}"
FASTQ_DIR="${FASTQ_DIR:-$HOME/TFM/fastq_data}"
REFS="${REFS:-$HOME/TFM/refs}"
OUT_BASE="${OUT_BASE:-$HOME/TFM/results/medicion/pizzly}"
OUT_DIR="$OUT_BASE/${sample}"
R1="$FASTQ_DIR/${sample}_1.fastq.gz"; R2="$FASTQ_DIR/${sample}_2.fastq.gz"
IDX="$REFS/kallisto_ensembl87.idx"
GTF="$REFS/Homo_sapiens.GRCh38.87.gtf"
CDNA="$REFS/Homo_sapiens.GRCh38.cdna.all.fa"

set +u; source ~/miniforge3/etc/profile.d/conda.sh; conda activate pizzly_env; set -u
comprobar_time
for f in "$R1" "$R2" "$IDX" "$GTF" "$CDNA"; do [ -s "$f" ] || { echo "❌ Falta: $f" >&2; exit 1; }; done
[ -f "$OUT_DIR/.done" ] && { echo "⏭  $sample ya completado."; exit 0; }

rm -rf "$OUT_DIR"; mkdir -p "$OUT_DIR"
entorno_info "$OUT_DIR"
{ kallisto version; pizzly --version 2>&1 | head -1; } > "$OUT_DIR/versiones.txt" 2>&1 || true
kallisto inspect "$IDX" > "$OUT_DIR/kallisto_index_inspect.txt" 2>&1 || true   # documenta el k del índice
trap 'kill ${MON_PID:-} 2>/dev/null || true' EXIT
iniciar_monitor_disco "$OUT_DIR"

echo "=== [1/2] kallisto quant --fusion $sample ($THREADS hilos) $(date '+%F %T') ==="
/usr/bin/time -v -o "$OUT_DIR/kallisto.time.txt" \
  kallisto quant -i "$IDX" -o "$OUT_DIR" --fusion -t "$THREADS" "$R1" "$R2" > "$OUT_DIR/kallisto.log" 2>&1

echo "=== [2/2] pizzly -k 31 $sample $(date '+%F %T') ==="
/usr/bin/time -v -o "$OUT_DIR/pizzly.time.txt" \
  pizzly -k 31 --gtf "$GTF" --fasta "$CDNA" --output "$OUT_DIR/pizzly_output" "$OUT_DIR/fusion.txt" \
  > "$OUT_DIR/pizzly.log" 2>&1

[ -s "$OUT_DIR/pizzly_output.json" ] || { echo "❌ Sin pizzly_output.json" >&2; exit 1; }
parar_monitor_disco "$OUT_DIR"
for t in kallisto pizzly; do
  echo "$t: $(grep -E 'Elapsed \(wall|Maximum resident|Percent of CPU' "$OUT_DIR/$t.time.txt" | sed 's/^\t//' | paste -sd';')"
done
touch "$OUT_DIR/.done"
