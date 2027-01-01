#!/bin/bash
# Reanuda STAR-Fusion en THP1 desde sus checkpoints y mide la segunda parte
set -eo pipefail
s=SRR8616091
L=$HOME/TFM_scripts/refs/ctat_genome_lib_build_dir
O=$HOME/TFM_scripts/results/medicion/starfusion/${s}_starfusion
FQ=$HOME/TFM_scripts/fastq_data
source $HOME/medicion/lib_medicion.sh
source $HOME/miniforge3/etc/profile.d/conda.sh; conda activate starfusion
[ -f $O/_starF_checkpoints/run_star_aligner.ok ] || { echo "No hay checkpoint de STAR"; exit 1; }
for f in starfusion.time.txt starfusion.log disco_pico_kb.txt; do
  [ -f $O/parte1_$f ] || cp -p $O/$f $O/parte1_$f
done
trap 'kill ${MON_PID:-} 2>/dev/null || true' EXIT
iniciar_monitor_disco $O
echo "=== Reanudando $(date '+%F %T') ==="
/usr/bin/time -v -o $O/parte2_starfusion.time.txt \
  STAR-Fusion --genome_lib_dir $L --left_fq $FQ/${s}_1.fastq.gz --right_fq $FQ/${s}_2.fastq.gz \
  --output_dir $O --CPU 4 > $O/parte2_starfusion.log 2>&1
[ -s $O/star-fusion.fusion_predictions.tsv ] || { echo "Sin tabla de fusiones"; exit 1; }
parar_monitor_disco $O
touch $O/.done
echo "=== Terminado $(date '+%F %T') ==="
