#!/bin/bash
# T1.1: Descarga y QC de RNA-Seq de una muestra (CCLE, PRJNA523380)
# Requiere el entorno tarea_QC (ver environment.yml)
# Uso: ./run_QC.sh SRR8616091
set -euo pipefail

SAMPLE="${1:?Uso: ./run_QC.sh SRR8616091}"
OUTDIR="fastq_data"
QC_DIR="qc_reports"
mkdir -p "$OUTDIR" "$QC_DIR"

echo "[1/5] Descargando $SAMPLE..."
prefetch "$SAMPLE"

echo "[2/5] Convirtiendo a FASTQ paired-end..."
fasterq-dump "$SAMPLE" --split-files --outdir "$OUTDIR"

echo "[3/5] Borrando .sra temporal..."
rm -rf "$SAMPLE"

echo "[4/5] FastQC..."
fastqc "$OUTDIR/${SAMPLE}_1.fastq" "$OUTDIR/${SAMPLE}_2.fastq" --outdir "$QC_DIR"

echo "[5/5] Comprimiendo FASTQ..."
gzip "$OUTDIR/${SAMPLE}_1.fastq" "$OUTDIR/${SAMPLE}_2.fastq"

echo "Listo. Revisa $QC_DIR/${SAMPLE}_*_fastqc.html"
