#!/bin/bash
# =====================================================================
# Parche de E/S para JAFFA 2.5 (etapa prepare_reads, lecturas pareadas)
#
# Problema: JAFFA descomprime las lecturas recortadas y llega a tener a la
# vez 4 copias SIN COMPRIMIR del FASTQ (tempp1/2.fq + trim1/2.fastq), más
# temp_trans_unmap_reads.*.fastq. Con ~5 GB .gz por fichero eso son
# ~80-100 GB de pico por muestra -> "No space left on device".
#
# Cambio: los mismos pasos y parámetros, pero todos esos intermedios se
# escriben comprimidos (.gz). bowtie2 y Trimmomatic leen/escriben gzip de
# forma nativa. No cambia ningún parámetro ni el algoritmo: solo el formato
# de los ficheros temporales.
#
# Uso: bash parche_jaffa_disco.sh [ruta/a/JAFFA_stages.groovy]
# =====================================================================
set -euo pipefail
F="${1:-$(ls -d ~/miniforge3/envs/env_jaffa/share/jaffa-2.5-*/ | head -1)JAFFA_stages.groovy}"
[ -f "$F" ] || { echo "❌ No encuentro $F" >&2; exit 1; }
if grep -q "PARCHE_DISCO_TFM" "$F"; then echo "✔ El parche ya estaba aplicado en $F"; exit 0; fi
[ -f "$F.original" ] || cp "$F" "$F.original"

python3 - "$F" <<'PY'
import sys
f = sys.argv[1]
s = open(f).read()
reps = [
 # 0) Marca del parche (comentario Groovy fuera del exec)
 ("prepare_reads = {", "// PARCHE_DISCO_TFM: intermedios de prepare_reads comprimidos (TFM)\nprepare_reads = {"),
 # 1) Trimmomatic escribe directamente comprimido
 ("${output.dir}/tempp1.fq /dev/null\n                    ${output.dir}/tempp2.fq /dev/null",
  "${output.dir}/tempp1.fq.gz /dev/null\n                    ${output.dir}/tempp2.fq.gz /dev/null"),
 # 2) fix_ids lee .gz y escribe .gz (gzip -1: rápido)
 ("cat \\$1 |\n                    awk -v app=\\$2",
  "zcat \\$1 |\n                    awk -v app=\\$2"),
 ("                    2>/dev/null\n                ; } ;",
  "                    2>/dev/null | gzip -1\n                ; } ;"),
 ("fix_ids ${output.dir}/tempp1.fq 1 > ${output.dir}/${branch}_trim1.fastq ;\n                fix_ids ${output.dir}/tempp2.fq 2 > ${output.dir}/${branch}_trim2.fastq ;\n                rm ${output.dir}/tempp1.fq ${output.dir}/tempp2.fq ;",
  "fix_ids ${output.dir}/tempp1.fq.gz 1 > ${output.dir}/${branch}_trim1.fastq.gz ;\n                rm ${output.dir}/tempp1.fq.gz ;\n                fix_ids ${output.dir}/tempp2.fq.gz 2 > ${output.dir}/${branch}_trim2.fastq.gz ;\n                rm ${output.dir}/tempp2.fq.gz ;"),
 # 3) primer bowtie2: lecturas no alineadas al transcriptoma, comprimidas
 ("--un-conc ${output.dir}/temp_trans_unmap_reads.fastq",
  "--un-conc-gz ${output.dir}/temp_trans_unmap_reads.%.fastq.gz"),
 ("-1 ${output.dir}/${branch}_trim1.fastq\n                    -2 ${output.dir}/${branch}_trim2.fastq | cut",
  "-1 ${output.dir}/${branch}_trim1.fastq.gz\n                    -2 ${output.dir}/${branch}_trim2.fastq.gz | cut"),
 # 4) segundo bowtie2 (genoma enmascarado) lee los .gz
 ("-1 ${output.dir}/temp_trans_unmap_reads.1.fastq\n                    -2 ${output.dir}/temp_trans_unmap_reads.2.fastq\n                    -S /dev/null",
  "-1 ${output.dir}/temp_trans_unmap_reads.1.fastq.gz\n                    -2 ${output.dir}/temp_trans_unmap_reads.2.fastq.gz\n                    -S /dev/null"),
 # 5) borrado de temporales con los nuevos nombres
 ("rm  ${output.dir}/temp_trans_unmap_reads.1.fastq\n                    ${output.dir}/temp_trans_unmap_reads.2.fastq\n                    ${output.dir}/${branch}_trim1.fastq\n                    ${output.dir}/${branch}_trim2.fastq ;",
  "rm  ${output.dir}/temp_trans_unmap_reads.1.fastq.gz\n                    ${output.dir}/temp_trans_unmap_reads.2.fastq.gz\n                    ${output.dir}/${branch}_trim1.fastq.gz\n                    ${output.dir}/${branch}_trim2.fastq.gz ;"),
]
for i, (a, b) in enumerate(reps, 1):
    n = s.count(a)
    if n != 1:
        sys.exit(f"❌ Cambio {i}: el texto original aparece {n} veces; no se modifica nada.")
    s = s.replace(a, b)
open(f, "w").write(s)
print(f"✅ Parche aplicado ({len(reps)} cambios) en {f}")
PY
echo "Copia del original: $F.original"
diff "$F.original" "$F" | head -60 || true
