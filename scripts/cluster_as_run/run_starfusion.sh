#!/bin/bash

# El nombre de la muestra se pasa como primer argumento
sample=$1

if [ -z "$sample" ]; then
  echo "Error: debes pasar el nombre de la muestra. Ejemplo: bash run_starfusion.sh SRR8615687"
  exit 1
fi

source ~/miniforge3/bin/activate
mamba activate starfusion

FASTQ_DIR=~/TFM_scripts/fastq_data
CTAT_LIB=~/TFM_scripts/GRCh38_gencode_v44_CTAT_lib_Oct292023.plug-n-play/ctat_genome_lib_build_dir
OUT_DIR=~/TFM_scripts/results/${sample}_starfusion

mkdir -p $OUT_DIR

STAR-Fusion \
  --genome_lib_dir $CTAT_LIB \
  --left_fq $FASTQ_DIR/${sample}_1.fastq.gz \
  --right_fq $FASTQ_DIR/${sample}_2.fastq.gz \
  --output_dir $OUT_DIR \
  --CPU 8

echo "STAR-Fusion completado para $sample."
