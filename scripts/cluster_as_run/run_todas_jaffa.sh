#!/bin/bash
# JAFFA sobre las 9 muestras, una tras otra; si una falla, sigue. Las que tienen .done se saltan.
# Espera a que no haya STAR ni Arriba en marcha (ESPERAR=0 para no esperar).
ESPERAR="${ESPERAR:-1}"
MUESTRAS="SRR8616091 SRR8615687 SRR8616218 SRR8615343 SRR8615361 SRR8615585 SRR8615512 SRR8615754 SRR8616133"
cd ~/TFM_scripts; mkdir -p logs
if [ "$ESPERAR" = "1" ]; then
  while pgrep -u "$USER" -x STAR >/dev/null || pgrep -u "$USER" -x arriba >/dev/null; do
    echo "[$(date '+%F %T')] STAR/Arriba aún en marcha; reintento en 5 min"; sleep 300
  done
fi
for s in $MUESTRAS; do
  echo "[$(date '+%F %T')] Empieza $s"
  if bash ~/TFM_scripts/run_jaffa.sh "$s" > "logs/${s}_jaffa.log" 2>&1; then
    echo "[$(date '+%F %T')] OK     $s"
  else
    echo "[$(date '+%F %T')] FALLO  $s (ver logs/${s}_jaffa.log)"
  fi
done
echo "[$(date '+%F %T')] Lote JAFFA terminado"
