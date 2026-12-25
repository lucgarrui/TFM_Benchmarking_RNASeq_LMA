#!/bin/bash
# Exporta los entornos conda de la máquina donde se ejecute, a environments/<maquina>/.
# Clúster:  bash scripts/exportar_entornos.sh cluster env_jaffa starfusion env_arriba
# Local:    bash scripts/exportar_entornos.sh local   pizzly_env tarea_R tarea_QC arriba_env jaffa_env starfusion_env
set -euo pipefail
maq="${1:?Uso: bash $0 <cluster|local> env1 env2 ...}"; shift
CONDA="${CONDA_EXE:-$HOME/miniforge3/bin/conda}"
out="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/environments/$maq"; mkdir -p "$out"
for e in "$@"; do
  "$CONDA" env export -n "$e" --no-builds | grep -v '^prefix:' > "$out/$e.yml"
  echo "✔ $out/$e.yml"
done
{ echo "fecha: $(date '+%F')"; echo "host: $(hostname)"; "$CONDA" --version; } > "$out/LEEME_exportacion.txt"
