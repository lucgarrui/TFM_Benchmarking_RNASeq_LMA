#!/bin/bash
cd ~/TFM_scripts || exit 1
printf "%-8s %-11s %-4s %-5s %-5s %-28s %-9s %-6s %-8s %-8s %-7s %s\n" MUESTRA SRR DONE FUS HIGH DRIVER TIEMPO CPU USER_h RSS_GB DISCO_GB FALTA
while read -r name srr g1 g2; do
  d=results/jaffa/${srr}_jaffa; csv=$d/jaffa_results.csv; t=$d/jaffa.time.txt; falta=""
  for f in "$csv" "$t" "$d/jaffa.log"; do [ -s "$f" ] || falta="$falta $(basename "$f")"; done
  done_=$([ -f "$d/.done" ] && echo si || echo NO)
  nf=$([ -s "$csv" ] && echo $(( $(wc -l < "$csv") - 1 )) || echo -)
  nh=$([ -s "$csv" ] && awk -F',' 'NR>1 && $17=="HighConfidence"' "$csv" | wc -l || echo -)
  if [ "$g1" = "-" ]; then drv="control"
  elif [ -s "$csv" ]; then
    drv=$(awk -F',' -v a="$g1" -v b="$g2" 'NR>1 && ($2==a"::"b || $2==b"::"a){print $2"("$17")"; exit}' "$csv"); drv=${drv:-NO}
  else drv="-"; fi
  tiempo=$(awk -F': ' '/Elapsed \(wall/{print $2}' "$t" 2>/dev/null)
  cpu=$(awk -F': ' '/Percent of CPU/{print $2}' "$t" 2>/dev/null)
  user=$(awk -F': ' '/User time/{u=$2} /System time/{s=$2} END{if(u!="") printf "%.1f",(u+s)/3600}' "$t" 2>/dev/null)
  rss=$(awk -F': ' '/Maximum resident/{printf "%.1f",$2/1048576}' "$t" 2>/dev/null)
  disco=$([ -f "$d/disco_pico_kb.txt" ] && awk '{printf "%.1f",$1/1048576}' "$d/disco_pico_kb.txt" || echo -)
  printf "%-8s %-11s %-4s %-5s %-5s %-28s %-9s %-6s %-8s %-8s %-7s %s\n" "$name" "$srr" "$done_" "$nf" "$nh" "$drv" "${tiempo:--}" "${cpu:--}" "${user:--}" "${rss:--}" "$disco" "${falta:-}"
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
echo; echo "Lecturas omitidas por el wrapper de blastn: $(grep -c 'lectura omitida' logs/blastn_wrapper.log 2>/dev/null || echo 0)"
du -sh results/jaffa; df -h ~ | awk 'NR==2{print "Libre: "$4}'
