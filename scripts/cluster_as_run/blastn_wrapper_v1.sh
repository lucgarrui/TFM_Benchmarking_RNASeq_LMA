#!/bin/bash
# Wrapper de blastn: fuerza 4 hilos y limita memoria virtual a 20 GB
# VERSIÓN v1 (instalada como ~/bin/blastn hasta el 24-dic-2026 16:06). Usada para JAFFA en THP1 (SRR8616091).
# Transcrita del `cat ~/bin/blastn` del clúster (el fichero original se sobrescribió con la v2.1).
ulimit -v 20971520  # 20 GB en KB
args=()
skip_next=false
for arg in "$@"; do
    if $skip_next; then
        skip_next=false
        continue
    fi
    if [ "$arg" = "-num_threads" ]; then
        skip_next=true
        continue
    fi
    args+=("$arg")
done
exec /home/tfmbioinf/miniforge3/envs/starfusion/bin/blastn "${args[@]}" -num_threads 4
