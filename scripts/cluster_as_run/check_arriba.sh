#!/bin/bash
cd ~/TFM_scripts || exit 1
echo "===== Resumen del lote ====="
grep -E "OK|FALLO|terminado" logs/lote.log | tail -20
echo
echo "===== Errores en los logs ====="
grep -l -E "❌|ERROR|Error|EXITING|Segmentation|Killed" logs/SRR*.log 2>/dev/null || echo "Ninguno"
echo
printf "%-8s %-11s %-5s %-6s %-8s %-8s %-6s %-26s %-10s %-10s %s\n" MUESTRA SRR DONE INPUT_M UNIQ% CHIM% FUS DRIVER STAR_RAM ARR_RAM STAR_TIEMPO
while read -r name srr g1 g2; do
  sd=results/star_bams/${srr}_star; ad=results/${srr}_arriba
  done_=$([ -f "$ad/.done" ] && echo si || echo NO)
  inp=$(awk -F'|' '/Number of input reads/{gsub(/[ \t]/,"",$2); printf "%.1f",$2/1e6}' "$sd/Log.final.out" 2>/dev/null)
  uniq=$(awk -F'|' '/Uniquely mapped reads %/{gsub(/[ \t]/,"",$2); print $2}' "$sd/Log.final.out" 2>/dev/null)
  chim=$(awk -F'|' '/% of chimeric reads/{gsub(/[ \t]/,"",$2); print $2}' "$sd/Log.final.out" 2>/dev/null)
  nf=$([ -f "$ad/fusions.tsv" ] && echo $(( $(wc -l < "$ad/fusions.tsv") - 1 )) || echo "-")
  if [ "$g1" = "-" ]; then drv="control"
  elif awk -F'\t' -v a="$g1" -v b="$g2" 'NR>1 && (($1~"(^|,)"a"(\\(|,|$)" && $2~"(^|,)"b"(\\(|,|$)") || ($1~"(^|,)"b"(\\(|,|$)" && $2~"(^|,)"a"(\\(|,|$)")){f=1; c=$15} END{if(f) print c; exit !f}' "$ad/fusions.tsv" > /tmp/conf_$$ 2>/dev/null
  then drv="SI($(cat /tmp/conf_$$))"; else drv="NO"; fi
  sram=$(awk -F': ' '/Maximum resident/{printf "%.1fGB",$2/1048576}' "$sd/star.time.txt" 2>/dev/null)
  aram=$(awk -F': ' '/Maximum resident/{printf "%.1fGB",$2/1048576}' "$ad/arriba.time.txt" 2>/dev/null)
  stime=$(awk -F': ' '/Elapsed \(wall/{print $2}' "$sd/star.time.txt" 2>/dev/null)
  printf "%-8s %-11s %-5s %-6s %-8s %-8s %-6s %-26s %-10s %-10s %s\n" "$name" "$srr" "$done_" "${inp:--}" "${uniq:--}" "${chim:--}" "$nf" "$g1::$g2 $drv" "${sram:--}" "${aram:--}" "${stime:--}"
done << 'TABLA'
THP1 SRR8616091 KMT2A MLLT3
MV411 SRR8615687 KMT2A AFF1
EOL1 SRR8616218 FIP1L1 PDGFRA
NB4 SRR8615343 PML RARA
KASUMI1 SRR8615361 RUNX1 RUNX1T1
ME1 SRR8615585 CBFB MYH11
OCIAML2 SRR8615512 KMT2A AFDN
U937 SRR8615754 PICALM MLLT10
HL60 SRR8616133 - -
TABLA
rm -f /tmp/conf_$$
echo
echo "===== Restos que ocupan disco (no deberían existir) ====="
ls -lh results/star_bams/*/Aligned.out.bam 2>/dev/null || echo "Ningún BAM"
ls -d results/star_bams/*/_STARtmp 2>/dev/null || echo "Ningún _STARtmp"
echo
echo "===== Espacio ====="
du -sh results/star_bams results/*_arriba 2>/dev/null | tail -12
df -h ~/TFM_scripts | awk 'NR==2{print "Libre: "$4}'
