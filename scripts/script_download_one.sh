#!/bin/bash
# Descarga + conversión de una sola muestra (sin QC, sin gzip)
# Uso: ./script_download_one.sh SRR8616091
set -euo pipefail

SRR_ID="${1:?Uso: ./script_download_one.sh SRR8616091}"
OUTDIR="fastq_data"
mkdir -p "$OUTDIR"

echo "[$(date)] Inicio: $SRR_ID"
prefetch "$SRR_ID"
fasterq-dump "$SRR_ID" --split-files --outdir "$OUTDIR"
rm -rf "$SRR_ID"
echo "[$(date)] Fin: $SRR_ID"
