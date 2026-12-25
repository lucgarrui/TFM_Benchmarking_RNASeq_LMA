#!/bin/bash
set -e

# Cargar entorno Conda
source ~/miniforge3/etc/profile.d/conda.sh
conda activate starfusion

# Rutas absolutas validadas en el clúster
FASTQ_DIR="/home/tfmbioinf/TFM_scripts/fastq_data"
CTAT_DIR="/home/tfmbioinf/TFM_scripts/GRCh38_gencode_v44_CTAT_lib_Oct292023.plug-n-play/ctat_genome_lib_build_dir"
OUT_BASE="/home/tfmbioinf/results/starfusion"

# Lista de las muestras restantes del panel
SAMPLES=(
  "SRR8615687" # MV4-11 (KMT2A::AFF1)
  "SRR8615695" # MONOMAC-1 (KMT2A::MLLT3)
  "SRR8616218" # EOL-1 (FIP1L1::PDGFRA)
  "SRR8615343" # NB4 (PML::RARA)
  "SRR8615361" # Kasumi-1 (RUNX1::RUNX1T1)
  "SRR8615585" # ME-1 (CBFB::MYH11)
  "SRR8615512" # OCI-AML2 (KMT2A::AFDN)
  "SRR8615754" # U-937 (PICALM::MLLT10)
  "SRR8616133" # HL-60 (Control Negativo)
)

echo "🚀 Iniciando procesamiento automático de STAR-Fusion en lote..."

for SAMPLE in "${SAMPLES[@]}"; do
  echo "=================================================="
  echo "📦 Procesando muestra: $SAMPLE"
  echo "=================================================="
  
  FASTQ1="${FASTQ_DIR}/${SAMPLE}_1.fastq.gz"
  FASTQ2="${FASTQ_DIR}/${SAMPLE}_2.fastq.gz"

  if [ ! -f "$FASTQ1" ]; then
    echo "⚠️ FASTQ no encontrado para $SAMPLE en $FASTQ_DIR. Saltando..."
    continue
  fi

  STAR-Fusion \
    --left_fq "$FASTQ1" \
    --right_fq "$FASTQ2" \
    --genome_lib_dir "$CTAT_DIR" \
    --output_dir "${OUT_BASE}/${SAMPLE}" \
    --CPU 16 || echo "⚠️ Falló $SAMPLE, continuando con la siguiente..."

  echo "✅ Muestra $SAMPLE completada."
done

echo "🎉 ¡Lote completo de STAR-Fusion finalizado!"
