#!/bin/bash
# Lanza un script "run_*_medido.sh" sobre las 9 muestras del panel, una tras otra
# (si una falla, sigue). Las ya completadas (.done) se saltan solas.
#
# Uso (dentro de tmux):
#   bash lote_panel.sh run_starfusion_medido.sh      # clúster
#   bash lote_panel.sh run_pizzly_medido.sh          # local
# ESPERAR_JAFFA=1 (por defecto) espera a que termine el lote de JAFFA para no
# contaminar las medidas; ponlo a 0 en local (otra máquina).
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "$HERE/lib_medicion.sh"
script="${1:?Uso: bash lote_panel.sh run_<herramienta>_medido.sh}"
ESPERAR_JAFFA="${ESPERAR_JAFFA:-1}"
SAMPLES="${SAMPLES:-$MUESTRAS_PANEL}"
LOGDIR="${LOGDIR:-$HOME/logs_medicion}"; mkdir -p "$LOGDIR"

if [ "$ESPERAR_JAFFA" = "1" ]; then
  while pgrep -u "$USER" -f "run_todas_jaffa|run_jaffa.sh|jaffa-direct" >/dev/null; do
    echo "[$(date '+%F %T')] JAFFA aún en marcha; reintento en 10 min"; sleep 600
  done
fi
for s in $SAMPLES; do
  echo "[$(date '+%F %T')] Empieza $s"
  if bash "$HERE/$script" "$s" > "$LOGDIR/${script%.sh}_${s}.log" 2>&1; then
    echo "[$(date '+%F %T')] OK     $s"
  else
    echo "[$(date '+%F %T')] FALLO  $s (ver $LOGDIR/${script%.sh}_${s}.log)"
  fi
done
echo "[$(date '+%F %T')] Lote terminado ($script)"
