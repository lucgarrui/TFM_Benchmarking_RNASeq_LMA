#!/bin/bash
# run_downloads.sh - Descarga + QC + compresión de muestras de RNA-Seq
# Uso: ./run_downloads.sh mis_muestras_LMA.txt
set -uo pipefail  # NO -e: queremos que continúe si una muestra falla

INPUT_LIST="${1:?Uso: ./run_downloads.sh mis_muestras_LMA.txt}"
OUTDIR="fastq_data"
QC_DIR="qc_reports"
LOG="download_all.log"

mkdir -p "$OUTDIR" "$QC_DIR"

echo "[$(date)] ===== INICIO DEL PIPELINE =====" | tee -a "$LOG"
echo "[$(date)] Lista de muestras: $INPUT_LIST" | tee -a "$LOG"

# Comprobar espacio inicial
df -h ~ | tee -a "$LOG"

while IFS= read -r LINE; do
    # Ignorar líneas vacías y comentarios
    [[ -z "$LINE" || "$LINE" =~ ^# ]] && continue
    # Extraer el primer campo (el SRR)
    SRR_ID=$(echo "$LINE" | awk '{print $1}')
    [[ -z "$SRR_ID" ]] && continue

    echo "" | tee -a "$LOG"
    echo "[$(date)] ========================================" | tee -a "$LOG"
    echo "[$(date)] Procesando: $SRR_ID" | tee -a "$LOG"
    echo "[$(date)] ========================================" | tee -a "$LOG"

    # CHECKPOINT: si ya existe el FASTQ comprimido, saltar
    if [[ -f "$OUTDIR/${SRR_ID}_1.fastq.gz" && -f "$OUTDIR/${SRR_ID}_2.fastq.gz" ]]; then
        echo "[$(date)] ⏭  $SRR_ID ya está descargado y comprimido. Saltando." | tee -a "$LOG"
        continue
    fi

    # Comprobar espacio libre (mínimo 50 GB antes de cada muestra)
    AVAIL_GB=$(df --output=avail -BG ~ | tail -1 | tr -dc '0-9')
    if [[ "$AVAIL_GB" -lt 50 ]]; then
        echo "[$(date)] ❌ Espacio insuficiente (${AVAIL_GB}GB libres). Abortando." | tee -a "$LOG"
        break
    fi

    # 1. Descargar .sra
    if [[ ! -d "$SRR_ID" ]]; then
        echo "[$(date)] [1/5] prefetch $SRR_ID" | tee -a "$LOG"
        if ! prefetch "$SRR_ID" 2>&1 | tee -a "$LOG"; then
            echo "[$(date)] ❌ Falló prefetch de $SRR_ID. Continuando." | tee -a "$LOG"
            continue
        fi
    else
        echo "[$(date)] [1/5] $SRR_ID ya tiene .sra. Saltando prefetch." | tee -a "$LOG"
    fi

    # 2. Convertir a FASTQ
    echo "[$(date)] [2/5] fasterq-dump $SRR_ID" | tee -a "$LOG"
    if ! fasterq-dump "$SRR_ID" --split-files --outdir "$OUTDIR" 2>&1 | tee -a "$LOG"; then
        echo "[$(date)] ❌ Falló fasterq-dump de $SRR_ID. Continuando." | tee -a "$LOG"
        continue
    fi

    # 3. Borrar .sra temporal
    echo "[$(date)] [3/5] Borrando .sra de $SRR_ID" | tee -a "$LOG"
    rm -rf "$SRR_ID"

    # 4. FastQC
    echo "[$(date)] [4/5] FastQC $SRR_ID" | tee -a "$LOG"
    fastqc "$OUTDIR/${SRR_ID}_1.fastq" "$OUTDIR/${SRR_ID}_2.fastq" \
        --outdir "$QC_DIR" 2>&1 | tee -a "$LOG" || true

    # 5. Comprimir
    echo "[$(date)] [5/5] Comprimiendo $SRR_ID" | tee -a "$LOG"
    gzip "$OUTDIR/${SRR_ID}_1.fastq" "$OUTDIR/${SRR_ID}_2.fastq"

    echo "[$(date)] ✅ $SRR_ID completado." | tee -a "$LOG"
    df -h ~ | tail -1 | tee -a "$LOG"

done < "$INPUT_LIST"

echo "" | tee -a "$LOG"
echo "[$(date)] ===== MULTIQC FINAL =====" | tee -a "$LOG"
multiqc "$QC_DIR" -o . -n multiqc_report.html 2>&1 | tee -a "$LOG" || true

echo "[$(date)] ===== PIPELINE COMPLETADO =====" | tee -a "$LOG"
df -h ~ | tee -a "$LOG"
