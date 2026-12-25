#!/bin/bash
set -euo pipefail

THREADS="${1:-8}"
cd ~/TFM_scripts
mkdir -p logs

# Lista explícita de las 9 muestras del panel final
MUESTRAS=(
  SRR8616091
  SRR8615687
  SRR8616218
  SRR8615343
  SRR8615361
  SRR8615585
  SRR8615512
  SRR8615754
  SRR8616133
)

for s in "${MUESTRAS[@]}"; do
  echo "[$(date '+%F %T')] Empieza $s"
  if bash ~/TFM_scripts/run_flujo_completo.sh "$s" "$THREADS" > "logs/${s}.log" 2>&1; then
    echo "[$(date '+%F %T')] OK     $s"
  else
    echo "[$(date '+%F %T')] FALLO  $s (ver logs/${s}.log)"
  fi
done

echo "[$(date '+%F %T')] Lote terminado"
