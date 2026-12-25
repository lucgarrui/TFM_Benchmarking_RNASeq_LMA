#!/bin/bash
# Flujo STAR -> Arriba por tubería: el BAM no se escribe en disco.
# Uso: bash run_flujo_completo.sh SRR8616091 [hilos]   (KEEP_BAM=1 para guardar el BAM)
set -euo pipefail

sample="${1:-}"
THREADS="${2:-8}"
KEEP_BAM="${KEEP_BAM:-0}"
if [ -z "$sample" ]; then
  echo "Error: debes pasar el código SRR. Ejemplo: bash run_flujo_completo.sh SRR8616091 [hilos]" >&2
  exit 1
fi

STAR_BIN=~/miniforge3/envs/starfusion/bin/STAR
ARRIBA_ENV=~/miniforge3/envs/env_arriba
ARRIBA_BIN="$ARRIBA_ENV/bin/arriba"
FASTQ_DIR=~/TFM_scripts/fastq_data
CTAT_LIB=~/TFM_scripts/refs/ctat_genome_lib_build_dir
STAR_INDEX="$CTAT_LIB/ref_genome.fa.star.idx"
GENOME_FA="$CTAT_LIB/ref_genome.fa"
ANNOT_GTF="$CTAT_LIB/ref_annot.gtf"
STAR_OUT_DIR=~/TFM_scripts/results/star_bams/${sample}_star
ARRIBA_OUT_DIR=~/TFM_scripts/results/${sample}_arriba
DONE_FLAG="$ARRIBA_OUT_DIR/.done"
R1="$FASTQ_DIR/${sample}_1.fastq.gz"
R2="$FASTQ_DIR/${sample}_2.fastq.gz"

ARRIBA_DB="${ARRIBA_DB:-}"
if [ -z "$ARRIBA_DB" ]; then
  ARRIBA_DB=$(dirname "$(find "$ARRIBA_ENV" -name 'blacklist_hg38_GRCh38_*.tsv.gz' 2>/dev/null | sort -V | tail -1)")
fi
BLACKLIST=$(ls "$ARRIBA_DB"/blacklist_hg38_GRCh38_*.tsv.gz 2>/dev/null | sort -V | tail -1 || true)
KNOWN_FUSIONS=$(ls "$ARRIBA_DB"/known_fusions_hg38_GRCh38_*.tsv.gz 2>/dev/null | sort -V | tail -1 || true)
PROTEIN_DOMAINS=$(ls "$ARRIBA_DB"/protein_domains_hg38_GRCh38_*.gff3 2>/dev/null | sort -V | tail -1 || true)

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
rm -rf "$STAR_OUT_DIR/_STARtmp" "$STAR_OUT_DIR/Aligned.out.bam" "$ARRIBA_OUT_DIR"/fusions*.tsv
echo "Espacio libre en results: $(df -h ~/TFM_scripts/results | awk 'NR==2{print $4}')"

TIME_STAR=(); TIME_ARRIBA=()
if [ -x /usr/bin/time ]; then
  TIME_STAR=(/usr/bin/time -v -o "$STAR_OUT_DIR/star.time.txt")
  TIME_ARRIBA=(/usr/bin/time -v -o "$ARRIBA_OUT_DIR/arriba.time.txt")
else
  echo "⚠️  /usr/bin/time no disponible: no se registrarán CPU/RAM."
fi
if [ "$KEEP_BAM" = "1" ]; then KEEP_CMD=(tee "$STAR_OUT_DIR/Aligned.out.bam"); else KEEP_CMD=(cat); fi

echo "=== [1/2] STAR | Arriba para $sample ($THREADS hilos) ==="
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

if ! grep -q "Uniquely mapped reads %" "$STAR_OUT_DIR/Log.final.out" 2>/dev/null; then
  echo "❌ STAR no terminó correctamente para $sample (revisa $STAR_OUT_DIR/Log.out)" >&2
  exit 1
fi
if [ ! -s "$ARRIBA_OUT_DIR/fusions.tsv" ]; then
  echo "❌ Arriba no ha generado fusions.tsv para $sample (revisa arriba.log)" >&2
  exit 1
fi

echo "=== [2/2] Resumen de $sample ==="
grep -E "Number of input reads|Uniquely mapped reads %|% of reads mapped to multiple loci|% of chimeric reads" \
  "$STAR_OUT_DIR/Log.final.out" | sed 's/^ *//'
echo "Fusiones (sin cabecera): $(( $(wc -l < "$ARRIBA_OUT_DIR/fusions.tsv") - 1 ))"
for t in "$STAR_OUT_DIR/star.time.txt" "$ARRIBA_OUT_DIR/arriba.time.txt"; do
  [ -f "$t" ] && echo "$(basename "$t"): $(grep -E 'Elapsed \(wall|Maximum resident' "$t" | sed 's/^\t//' | paste -sd ';')"
done
head -6 "$ARRIBA_OUT_DIR/fusions.tsv" | cut -f1-6,15
rm -rf "$STAR_OUT_DIR/_STARtmp"
touch "$DONE_FLAG"
echo "=== ✅ Flujo completado para $sample ==="
