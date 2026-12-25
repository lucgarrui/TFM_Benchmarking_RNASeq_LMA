cd ~/TFM_scripts
cat > starfusion_THP1.sh << 'EOF'
#!/bin/bash
#$ -S /bin/bash
#$ -N starfusion_THP1
#$ -cwd
#$ -l h_vmem=32G
#$ -l h_rt=24:00:00
#$ -pe smp 8
#$ -o starfusion_THP1.log
#$ -e starfusion_THP1.err

# 1. Activar entorno
source ~/miniforge3/bin/activate
mamba activate starfusion

# 2. Rutas
FASTQ_DIR=~/TFM_scripts/fastq_data
CTAT_LIB=~/TFM_scripts/GRCh38_gencode_v44_CTAT_lib_Oct292023.plug-n-play/ctat_genome_lib_build_dir
OUT_DIR=~/TFM_scripts/results/THP1_starfusion

mkdir -p $OUT_DIR

# 3. Ejecutar STAR-Fusion
STAR-Fusion \
  --genome_lib_dir $CTAT_LIB \
  --left_fq $FASTQ_DIR/SRR8616091_1.fastq.gz \
  --right_fq $FASTQ_DIR/SRR8616091_2.fastq.gz \
  --output_dir $OUT_DIR \
  --CPU 8

echo "STAR-Fusion completado."
EOF

chmod +x starfusion_THP1.sh
