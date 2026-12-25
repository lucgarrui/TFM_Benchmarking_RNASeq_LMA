#!/bin/bash

# Uso: bash run_jaffa_fragmented.sh SRR8615687

SRR=$1
if [ -z "$SRR" ]; then
  echo "Error: debes pasar el código SRR. Ejemplo: bash run_jaffa_fragmented.sh SRR8615687"
  exit 1
fi

echo "========================================="
echo "Procesando JAFFA para $SRR con fragmentación de BLAST"
echo "========================================="

cd ~/TFM
mkdir -p results/jaffa/${SRR}

# 1. Ejecutar JAFFA (fase inicial: prepara el FASTA y fallará en BLAST)
echo "[1/3] Ejecutando JAFFA (fase inicial)..."
docker run --rm \
  -e _JAVA_OPTIONS="-Xmx8g" \
  -v $(pwd)/fastq_data:/input \
  -v $(pwd)/results/jaffa:/output \
  -v $(pwd)/jaffa_ref:/ref \
  -w /output \
  davidsongroup/jaffa:latest \
  -n 4 /JAFFA/JAFFA_direct.groovy /input/${SRR}_1.fastq.gz /input/${SRR}_2.fastq.gz

# 2. Fragmentar el FASTA y ejecutar BLAST manualmente
echo "[2/3] Ejecutando BLAST fragmentado para evitar OOM..."
docker run --rm \
  -v $(pwd)/jaffa_ref:/ref \
  -v $(pwd)/results/jaffa:/output \
  --entrypoint /bin/bash \
  davidsongroup/jaffa:latest -c "
    cd /output/$SRR
    if [ -f $SRR.fasta ]; then
      rm -f $SRR.paf
      split --lines 100000 --additional-suffix=.fa $SRR.fasta temp_small_blastn_
      for q in temp_small_blastn_*.fa; do
        echo 'Procesando bloque de BLAST...'
        /JAFFA/tools/bin/blastn -db /ref/hg38_gencode49_blast -query \$q -outfmt '6 qseqid qlen qstart qend sstrand sseqid slen sstart send nident length bitscore' -perc_identity 96 -num_threads 4 >> $SRR.paf
      done
      rm temp_small_blastn_*.fa
      echo 'BLAST manual completado.'
    else
      echo 'ERROR: No se encontró $SRR.fasta. JAFFA falló antes de generarlo.'
      exit 1
    fi
  "

echo "✅ Proceso completado para $SRR."
echo "Revisa los resultados en results/jaffa/$SRR/"
