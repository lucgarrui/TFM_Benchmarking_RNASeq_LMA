#!/bin/bash
# Descarga la referencia OFICIAL de JAFFA 2.5 (hg38 + GENCODE49, figshare 31247149),
# comprueba md5, descomprime en ~/TFM_scripts/jaffa_ref y verifica los ficheros.
set -euo pipefail
ARTICLE=31247149
REF=~/TFM_scripts/jaffa_ref
cd ~/TFM_scripts
if [ -d "$REF" ] && [ ! -s "$REF/hg38_gencode49.fa" ]; then
  mv "$REF" "jaffa_ref_roto_$(date +%Y%m%d_%H%M)"
fi
mkdir -p "$REF"; cd "$REF"
curl -sSfL "https://api.figshare.com/v2/articles/$ARTICLE/files" -o figshare_files.json
python3 - <<'PY' > figshare_files.tsv
import json
for f in json.load(open("figshare_files.json")):
    print(f["name"], f["size"], f.get("computed_md5",""), f["download_url"], sep="\t")
PY
echo "Ficheros en figshare:"; awk -F'\t' '{printf "  %s  %.1f GB\n",$1,$2/1e9}' figshare_files.tsv
while IFS=$'\t' read -r name size md5 url; do
  echo "[$(date '+%F %T')] Descargando $name"
  curl -fL --retry 5 -C - -o "$name" "$url"
  if [ -n "$md5" ]; then
    echo "$md5  $name" | md5sum -c - || { echo "❌ md5 incorrecto en $name" >&2; exit 1; }
  fi
done < figshare_files.tsv
for t in *.tar.gz *.tgz *.tar; do
  [ -e "$t" ] || continue
  echo "[$(date '+%F %T')] Descomprimiendo $t"
  tar -xf "$t"
done
fa=$(find . -name hg38_gencode49.fa -type f | head -1)
d=$(dirname "$fa")
if [ -n "$fa" ] && [ "$d" != "." ]; then mv "$d"/* . && rmdir "$d" 2>/dev/null || true; fi
echo "== Ficheros necesarios para JAFFA direct =="
ok=1
for f in hg38.fa hg38_gencode49.fa hg38_gencode49.tab hg38_gencode49.1.bt2 hg38_gencode49.rev.2.bt2 \
         Masked_hg38.1.bt2 Masked_hg38.rev.2.bt2 hg38_gencode49_blast.nsq; do
  if [ -s "$f" ] && [ ! -L "$f" ]; then echo "OK    $f ($(du -h "$f" | cut -f1))"; else echo "FALTA $f"; ok=0; fi
done
echo "Secuencias en hg38.fa: $(grep -c '>' hg38.fa)"
echo "Transcritos en hg38_gencode49.fa: $(grep -c '>' hg38_gencode49.fa)"
df -h ~ | awk 'NR==2{print "Libre: "$4}'
[ "$ok" = 1 ] && echo "=== ✅ Referencia GENCODE49 lista ===" || echo "=== ❌ Falta algún fichero ==="
