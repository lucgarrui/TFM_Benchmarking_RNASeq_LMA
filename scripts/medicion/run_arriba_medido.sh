#!/bin/bash
# =====================================================================
# Flujo STAR -> Arriba (misma tubería y parámetros que la ejecución original) CON medición
# de CPU/RAM/tiempo de cada etapa (/usr/bin/time -v) y del pico de disco. Escribe en una
# carpeta NUEVA (results/medicion/arriba/) y no pisa los resultados anteriores.
#
# STAR escribe el BAM por la salida estándar y Arriba lo lee por la
# entrada estándar (flujo oficial de Arriba, run_arriba.sh). El BAM no
# llega a escribirse en disco, así que no hace falta borrarlo después.
#
# Uso:  bash run_arriba_medido.sh SRR8616091 [hilos]   (hilos por defecto: 8, como en la ejecución original)
# =====================================================================
set -euo pipefail

sample="${1:-}"
THREADS="${2:-8}"   # 8 = valor por defecto de run_todas.sh en la ejecución original
KEEP_BAM=0
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "$HERE/lib_medicion.sh"

if [ -z "$sample" ]; then
  echo "Error: debes pasar el código SRR. Ejemplo: bash run_arriba_medido.sh SRR8616091 [hilos]" >&2
  exit 1
fi

# ---------------- Rutas ----------------
STAR_BIN=~/miniforge3/envs/starfusion/bin/STAR
ARRIBA_ENV=~/miniforge3/envs/env_arriba
ARRIBA_BIN="$ARRIBA_ENV/bin/arriba"

FASTQ_DIR=~/TFM_scripts/fastq_data
CTAT_LIB=~/TFM_scripts/refs/ctat_genome_lib_build_dir
STAR_INDEX="$CTAT_LIB/ref_genome.fa.star.idx"
GENOME_FA="$CTAT_LIB/ref_genome.fa"
ANNOT_GTF="$CTAT_LIB/ref_annot.gtf"

OUT_BASE="${OUT_BASE:-$HOME/TFM_scripts/results/medicion/arriba}"
STAR_OUT_DIR="$OUT_BASE/${sample}/star"
ARRIBA_OUT_DIR="$OUT_BASE/${sample}/arriba"
MED_DIR="$OUT_BASE/${sample}"
DONE_FLAG="$ARRIBA_OUT_DIR/.done"

R1="$FASTQ_DIR/${sample}_1.fastq.gz"
R2="$FASTQ_DIR/${sample}_2.fastq.gz"

# Base de datos de Arriba (GRCh38). El paquete de bioconda la instala
# dentro del entorno; si la tienes en otro sitio, define ARRIBA_DB.
ARRIBA_DB="${ARRIBA_DB:-}"
if [ -z "$ARRIBA_DB" ]; then
  ARRIBA_DB=$(dirname "$(find "$ARRIBA_ENV" -name 'blacklist_hg38_GRCh38_*.tsv.gz' 2>/dev/null | sort -V | tail -1)")
fi
BLACKLIST=$(ls "$ARRIBA_DB"/blacklist_hg38_GRCh38_*.tsv.gz 2>/dev/null | sort -V | tail -1 || true)
KNOWN_FUSIONS=$(ls "$ARRIBA_DB"/known_fusions_hg38_GRCh38_*.tsv.gz 2>/dev/null | sort -V | tail -1 || true)
PROTEIN_DOMAINS=$(ls "$ARRIBA_DB"/protein_domains_hg38_GRCh38_*.gff3 2>/dev/null | sort -V | tail -1 || true)

# ---------------- Comprobaciones previas ----------------
for f in "$STAR_BIN" "$ARRIBA_BIN"; do
  [ -x "$f" ] || { echo "❌ No encuentro el ejecutable $f" >&2; exit 1; }
done
for f in "$R1" "$R2" "$GENOME_FA" "$ANNOT_GTF" "$STAR_INDEX/SA" "$BLACKLIST" "$KNOWN_FUSIONS" "$PROTEIN_DOMAINS"; do
  [ -s "$f" ] || { echo "❌ Falta el fichero: '$f' (si es de la base de Arriba, define ARRIBA_DB)" >&2; exit 1; }
done

if [ -f "$DONE_FLAG" ]; then
  echo "⏭  $sample ya está completado ($DONE_FLAG). Bórralo para repetir."
  exit 0
fi

mkdir -p "$STAR_OUT_DIR" "$ARRIBA_OUT_DIR"
entorno_info "$MED_DIR"
{ "$STAR_BIN" --version; "$ARRIBA_BIN" -h 2>&1 | head -1; } > "$MED_DIR/versiones.txt" 2>&1 || true
trap 'kill ${MON_PID:-} 2>/dev/null || true' EXIT
iniciar_monitor_disco "$MED_DIR"
# Restos de una ejecución interrumpida (STAR se niega a usar un _STARtmp existente)
rm -rf "$STAR_OUT_DIR/_STARtmp" "$STAR_OUT_DIR/Aligned.out.bam" "$ARRIBA_OUT_DIR"/fusions*.tsv

echo "Espacio libre en results: $(df -h ~/TFM_scripts | awk 'NR==2{print $4}')"

# Medición de CPU/RAM por herramienta con /usr/bin/time -v (para el benchmarking)
TIME_STAR=(); TIME_ARRIBA=()
if [ -x /usr/bin/time ]; then
  TIME_STAR=(/usr/bin/time -v -o "$STAR_OUT_DIR/star.time.txt")
  TIME_ARRIBA=(/usr/bin/time -v -o "$ARRIBA_OUT_DIR/arriba.time.txt")
else
  echo "⚠️  /usr/bin/time no disponible: no se registrarán CPU/RAM."
fi

if [ "$KEEP_BAM" = "1" ]; then
  KEEP_CMD=(tee "$STAR_OUT_DIR/Aligned.out.bam")
else
  KEEP_CMD=(cat)
fi

echo "========================================="
echo "=== [1/2] STAR | Arriba para $sample ($THREADS hilos) ==="
echo "========================================="

# Parámetros de STAR recomendados por Arriba (STAR >= 2.7.10a)
${TIME_STAR[@]+"${TIME_STAR[@]}"} "$STAR_BIN" \
    --runThreadN "$THREADS" \
    --genomeDir "$STAR_INDEX" --genomeLoad NoSharedMemory \
    --readFilesIn "$R1" "$R2" --readFilesCommand zcat \
    --outFileNamePrefix "$STAR_OUT_DIR/" \
    --outStd BAM_Unsorted --outSAMtype BAM Unsorted --outSAMunmapped Within --outBAMcompression 0 \
    --outFilterMultimapNmax 50 --peOverlapNbasesMin 10 --alignSplicedMateMapLminOverLmate 0.5 \
    --alignSJstitchMismatchNmax 5 -1 5 5 \
    --chimSegmentMin 10 --chimOutType WithinBAM HardClip --chimJunctionOverhangMin 10 \
    --chimScoreDropMax 30 --chimScoreJunctionNonGTAG 0 --chimScoreSeparation 1 \
    --chimSegmentReadGapMax 3 --chimMultimapNmax 50 \
  | "${KEEP_CMD[@]}" \
  | ${TIME_ARRIBA[@]+"${TIME_ARRIBA[@]}"} "$ARRIBA_BIN" \
    -x /dev/stdin \
    -a "$GENOME_FA" -g "$ANNOT_GTF" \
    -b "$BLACKLIST" -k "$KNOWN_FUSIONS" -t "$KNOWN_FUSIONS" -p "$PROTEIN_DOMAINS" \
    -o "$ARRIBA_OUT_DIR/fusions.tsv" \
    -O "$ARRIBA_OUT_DIR/fusions.discarded.tsv" \
    2> "$ARRIBA_OUT_DIR/arriba.log"
# Con set -e y pipefail, si STAR o Arriba fallan el script se detiene aquí.

# STAR solo escribe "Uniquely mapped reads %" en Log.final.out al terminar bien
if ! grep -q "Uniquely mapped reads %" "$STAR_OUT_DIR/Log.final.out" 2>/dev/null; then
  echo "❌ STAR no terminó correctamente para $sample (revisa $STAR_OUT_DIR/Log.out)" >&2
  exit 1
fi
if [ ! -s "$ARRIBA_OUT_DIR/fusions.tsv" ]; then
  echo "❌ Arriba no ha generado fusions.tsv para $sample (revisa arriba.log)" >&2
  exit 1
fi

echo "========================================="
echo "=== [2/2] Resumen de $sample ==="
echo "========================================="
grep -E "Number of input reads|Uniquely mapped reads %|% of reads mapped to multiple loci|% of chimeric reads" \
  "$STAR_OUT_DIR/Log.final.out" | sed 's/^ *//'
echo "Fusiones (sin cabecera): $(( $(wc -l < "$ARRIBA_OUT_DIR/fusions.tsv") - 1 ))"
for t in "$STAR_OUT_DIR/star.time.txt" "$ARRIBA_OUT_DIR/arriba.time.txt"; do
  [ -f "$t" ] && echo "$(basename "$t"): $(grep -E 'Elapsed \(wall|Maximum resident' "$t" | sed 's/^\t//' | paste -sd ';')"
done
echo ""
echo "Primeras 5 fusiones:"
head -6 "$ARRIBA_OUT_DIR/fusions.tsv" | cut -f1-6,15

# Limpieza (el BAM solo existe si KEEP_BAM=1)
rm -rf "$STAR_OUT_DIR/_STARtmp"
parar_monitor_disco "$MED_DIR"
touch "$DONE_FLAG"
echo ""
echo "=== ✅ Flujo completado para $sample ==="
