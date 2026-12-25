#!/bin/bash
# =====================================================================
# JAFFA 2.5 (modo direct) para una muestra SRR, con medición de CPU/RAM
# (/usr/bin/time -v) y de disco (pico de ocupación del directorio).
#
# v3 (22-dic-2026):
#  - Limpieza agresiva tras éxito: borra SRRxxxx/ y .bpipe/ (conservando
#    jaffa_results.csv, jaffa_results.fasta, jaffa.time.txt,
#    disco_pico_kb.txt, jaffa.log, commandlog.txt).
#  - Mantiene parche de disco, wrapper de blastn con ulimit -v 20GB,
#    blast_batch_size=100000, _JAVA_OPTIONS="-Xms1g -Xmx8g".
#
# Uso:  bash run_jaffa.sh SRR8616091
#       FASTQ_DIR=~/TFM_scripts/jaffa_test bash run_jaffa.sh TEST
# =====================================================================
set -euo pipefail

sample="${1:-}"
[ -n "$sample" ] || { echo "Uso: bash run_jaffa.sh SRR8616091" >&2; exit 1; }

# ---------------- Rutas ----------------
JAFFA_ENV=~/miniforge3/envs/env_jaffa
FALLBACK_BIN=~/miniforge3/envs/starfusion/bin     # solo para blastn (env_jaffa no lo trae)
export JAFFA_REF_BASE="${JAFFA_REF_BASE:-$HOME/TFM_scripts/jaffa_ref}"
FASTQ_DIR="${FASTQ_DIR:-$HOME/TFM_scripts/fastq_data}"
OUT_DIR=~/TFM_scripts/results/jaffa/${sample}_jaffa
DONE_FLAG="$OUT_DIR/.done"
R1="$FASTQ_DIR/${sample}_1.fastq.gz"
R2="$FASTQ_DIR/${sample}_2.fastq.gz"
export TMPDIR=~/TFM_scripts/tmp_jaffa              # temporales del wrapper y de java
mkdir -p "$TMPDIR"
export _JAVA_OPTIONS="${_JAVA_OPTIONS:--Xms1g -Xmx20g}"   # bioconda pone -Xmx1g por defecto

export CONDA_PREFIX="$JAFFA_ENV"
export PATH="$HOME/bin:$JAFFA_ENV/bin:$FALLBACK_BIN:$PATH"

# ---------------- Comprobaciones previas ----------------
for t in jaffa-direct bpipe bowtie2 blat blastn samtools trimmomatic dedupe.sh java gzip; do
  command -v "$t" >/dev/null || { echo "❌ Falta la herramienta '$t' en el PATH" >&2; exit 1; }
done
case "$(command -v samtools)" in
  "$JAFFA_ENV"/*) ;;
  *) echo "❌ samtools no está en env_jaffa (JAFFA necesita samtools 1.1)" >&2; exit 1 ;;
esac
grep -q PARCHE_DISCO_TFM "$JAFFA_ENV"/share/jaffa-2.5-*/JAFFA_stages.groovy || {
  echo "❌ Falta el parche de disco. Ejecuta antes: bash ~/TFM_scripts/parche_jaffa_disco.sh" >&2; exit 1; }
for f in "$R1" "$R2" "$JAFFA_REF_BASE/hg38.fa" \
         "$JAFFA_REF_BASE/hg38_gencode49.fa" "$JAFFA_REF_BASE/hg38_gencode49.tab" \
         "$JAFFA_REF_BASE/hg38_gencode49.1.bt2" "$JAFFA_REF_BASE/Masked_hg38.1.bt2" \
         "$JAFFA_REF_BASE/Masked_hg38.rev.2.bt2" "$JAFFA_REF_BASE/hg38_gencode49_blast.nsq"; do
  [ -s "$f" ] || { echo "❌ Falta el fichero: $f" >&2; exit 1; }
done

if [ -f "$DONE_FLAG" ]; then echo "⏭  $sample ya está completado. Borra $DONE_FLAG para repetir."; exit 0; fi

# Restos de una ejecución interrumpida: se empieza de cero
rm -rf "$OUT_DIR"; mkdir -p "$OUT_DIR"; cd "$OUT_DIR"

# Espacio: 3 x tamaño de los FASTQ.gz + 10 GB de margen
in_kb=$(( ( $(stat -c %s "$R1") + $(stat -c %s "$R2") ) / 1024 ))
need_kb=$(( 3 * in_kb + 10 * 1024 * 1024 ))
free_kb=$(df -Pk "$OUT_DIR" | awk 'NR==2{print $4}')
echo "FASTQ: $((in_kb/1048576)) GB | libre: $((free_kb/1048576)) GB | necesario: $((need_kb/1048576)) GB | CPU: $(nproc)"
[ "$free_kb" -ge "$need_kb" ] || { echo "❌ Espacio insuficiente para $sample" >&2; exit 1; }

# Limpieza de intermedios pesados si algo falla (se conservan logs y .bpipe)
limpiar_intermedios() {
  find "$OUT_DIR" \( -name "*.fastq*" -o -name "*.fq*" -o -name "temp_for_blastn*" \
       -o \( -name "*.fasta" -size +200M \) -o \( -name "*.bam" -size +200M \) \) -delete 2>/dev/null || true
}
trap 'rc=$?; [ $rc -ne 0 ] && { echo "Limpiando intermedios de $sample tras el fallo"; limpiar_intermedios; }; kill ${MON:-} 2>/dev/null || true' EXIT

# Monitor de disco: pico de ocupación del directorio de la muestra (cada 60 s)
( pico=0; while sleep 60; do u=$(du -sk "$OUT_DIR" 2>/dev/null | cut -f1); [ "${u:-0}" -gt "$pico" ] && pico=$u && echo "$pico" > "$OUT_DIR/disco_pico_kb.txt"; done ) &
MON=$!

echo "=== [1/2] JAFFA direct para $sample ($(date '+%F %T')) ==="
/usr/bin/time -v -o "$OUT_DIR/jaffa.time.txt" \
  jaffa-direct "$R1" "$R2" > "$OUT_DIR/jaffa.log" 2>&1 || {
    echo "❌ JAFFA falló para $sample. Últimas líneas de jaffa.log:" >&2
    tail -30 "$OUT_DIR/jaffa.log" >&2; exit 1; }
[ -s "$OUT_DIR/jaffa_results.csv" ] || { echo "❌ JAFFA no generó jaffa_results.csv para $sample" >&2; exit 1; }

echo "=== [2/2] Resumen de $sample ==="
echo "Fusiones (sin cabecera): $(( $(wc -l < jaffa_results.csv) - 1 ))"
grep -E 'Elapsed \(wall|Maximum resident|User time|System time|Percent of CPU' jaffa.time.txt | sed 's/^\t/  /'
[ -f disco_pico_kb.txt ] && echo "  Pico de disco: $(( $(cat disco_pico_kb.txt) / 1048576 )) GB"
echo "Primeras fusiones:"; head -6 jaffa_results.csv | cut -d',' -f2,3,6,10,11,17
limpiar_intermedios
# Limpieza agresiva tras éxito: borrar intermedios pesados y .bpipe (conservando resultados finales y métricas)
rm -rf "$OUT_DIR/${sample}" 2>/dev/null || true
rm -rf "$OUT_DIR/.bpipe" 2>/dev/null || true
du -sh "$OUT_DIR"
touch "$DONE_FLAG"
echo "=== ✅ JAFFA completado para $sample ($(date '+%F %T')) ==="
