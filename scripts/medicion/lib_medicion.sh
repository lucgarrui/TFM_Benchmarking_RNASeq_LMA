#!/bin/bash
# Funciones comunes de medición (se cargan con: source lib_medicion.sh)
# Registra CPU/RAM/tiempo con /usr/bin/time -v y el pico de disco del directorio de salida.

MUESTRAS_PANEL="SRR8616091 SRR8615687 SRR8616218 SRR8615343 SRR8615361 SRR8615585 SRR8615512 SRR8615754 SRR8616133"

# Guarda el contexto de la ejecución (reproducibilidad de la medición)
entorno_info() {  # $1 = directorio de salida
  {
    echo "fecha: $(date '+%F %T')"
    echo "host: $(hostname)"
    echo "cpus: $(nproc)"
    echo "ram_total_gb: $(awk '/MemTotal/{printf "%.1f",$2/1048576}' /proc/meminfo)"
    echo "kernel: $(uname -r)"
    echo "hilos_solicitados: ${THREADS:-NA}"
    echo "carga_inicial: $(cut -d' ' -f1-3 /proc/loadavg)"
  } > "$1/entorno_info.txt"
}

# Monitor del pico de disco (KB) del directorio; escribe $1/disco_pico_kb.txt
iniciar_monitor_disco() {  # $1 = directorio
  ( pico=0; while sleep 30; do
      u=$(du -sk "$1" 2>/dev/null | cut -f1)
      [ "${u:-0}" -gt "$pico" ] && { pico=$u; echo "$pico" > "$1/disco_pico_kb.txt"; }
    done ) &
  MON_PID=$!
}
parar_monitor_disco() {  # $1 = directorio; registra también el tamaño final
  kill "${MON_PID:-}" 2>/dev/null || true
  du -sk "$1" 2>/dev/null | cut -f1 > "$1/disco_final_kb.txt"
  [ -f "$1/disco_pico_kb.txt" ] || cp "$1/disco_final_kb.txt" "$1/disco_pico_kb.txt"
}

comprobar_time() {
  [ -x /usr/bin/time ] || { echo "❌ Falta /usr/bin/time (paquete 'time'); sin él no hay medición" >&2; exit 1; }
}
