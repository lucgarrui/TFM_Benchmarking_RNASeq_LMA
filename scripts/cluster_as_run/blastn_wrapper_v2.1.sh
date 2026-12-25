#!/bin/bash
# =====================================================================
# Wrapper de blastn para JAFFA (v2.1, 24-dic-2026). Se instala como ~/bin/blastn.
#
# JAFFA lo llama una vez por bloque (temp_for_blastn*.fa) y añade su salida
# estándar al .paf. Cambios respecto a v1:
#  - Sin "ulimit -v" (el límite de 20 GB podía hacer que blastn abortase con
#    segfault al no poder reservar memoria).
#  - Fuerza -num_threads 4 (las CPU reales del servidor), como en v1.
#  - Limpia la consulta: une las líneas de cada secuencia y quita registros
#    vacíos o solo con N y las líneas sueltas sin cabecera que deja "split"
#    al cortar un registro entre bloques. blastn ya ignoraba esos registros
#    ("Sequence contains no data"): no cambian los criterios de alineamiento.
#  - Solo si blastn muere por una SEÑAL (segfault 139, abort 134...) reintenta
#    el bloque partido en 4, recursivamente. Un error normal de blastn
#    (código 1-127: base de datos ilegible, argumentos...) se devuelve tal cual.
#  - Topes por bloque: como mucho MAX_OMIT lecturas omitidas y MAX_CALLS
#    llamadas a blastn. Si se superan, el bloque FALLA (JAFFA se para) en vez
#    de terminar "bien" perdiendo lecturas en silencio.
#  - La salida solo se emite cuando el bloque entero ha terminado bien, y
#    cualquier error de escritura devuelve error (no se duplican ni pierden
#    líneas en el .paf).
#  - Guarda cada bloque que falle en ~/TFM_scripts/blast_fallos/ y lo anota
#    todo en ~/TFM_scripts/logs/blastn_wrapper.log.
# =====================================================================
REAL=/home/tfmbioinf/miniforge3/envs/starfusion/bin/blastn
THREADS=4
MAX_OMIT="${BLASTW_MAX_OMIT:-20}"     # lecturas omitidas permitidas por bloque
MAX_CALLS="${BLASTW_MAX_CALLS:-200}"  # llamadas a blastn permitidas por bloque
LOG=~/TFM_scripts/logs/blastn_wrapper.log
FALLOS=~/TFM_scripts/blast_fallos
mkdir -p "$(dirname "$LOG")" "$FALLOS"
log() { echo "[$(date '+%F %T')] [$$] $*" >> "$LOG"; }

# --- Argumentos: se quitan -num_threads y -query (se vuelven a poner luego) ---
args=(); query=""; skip=false; want_query=false
for a in "$@"; do
  if $skip; then skip=false; continue; fi
  if $want_query; then query="$a"; want_query=false; continue; fi
  case "$a" in
    -num_threads) skip=true ;;
    -query) want_query=true ;;
    *) args+=("$a") ;;
  esac
done
# Llamadas sin -query (p. ej. -version): blastn tal cual
[ -n "$query" ] || exec "$REAL" "${args[@]}"
qname=$(basename "$query")

tmp=$(mktemp -d "${TMPDIR:-/tmp}/blastw.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT
fail() { local c="${2:-1}"; [ "$c" -gt 0 ] 2>/dev/null || c=1; log "ERROR en $qname: $1"; echo "blastn_wrapper: ERROR en $qname: $1" >&2; exit "$c"; }

# --- Limpieza de la consulta ---
read -r n_tot n_vac n_sue < <(python3 -I - "$query" "$tmp/q.fa" <<'PY'
import sys
inp, out = sys.argv[1], sys.argv[2]
tot = vac = sue = 0
h, seq = None, []
with open(inp) as f, open(out, "w") as o:
    def flush():
        global tot, vac
        if h is None:
            return
        tot += 1
        s = "".join(seq)
        if not s or not s.upper().strip("N"):
            vac += 1
            return
        o.write(h + "\n" + s + "\n")
    for line in f:
        line = line.strip()
        if line.startswith(">"):
            flush(); h, seq = line, []
        elif line:
            if h is None:
                sue += 1          # trozo final de un registro cortado por split
            else:
                seq.append(line)
    flush()
print(tot, vac, sue)
PY
)
[ -n "$n_tot" ] || fail "no se pudo leer o limpiar la consulta"
if [ "$n_vac" -gt 0 ] || [ "$n_sue" -gt 0 ]; then
  log "$qname: $n_tot registros, $n_vac vacíos quitados, $n_sue líneas sueltas quitadas"
fi

n_calls=0; n_omit=0; ABORT=0
: > "$tmp/omitidas" || fail "no se puede escribir en $tmp"
: > "$tmp/salida"   || fail "no se puede escribir en $tmp"

# Ejecuta blastn sobre un fichero; añade su salida a $2 solo si termina bien.
# Devuelve 0 si bien, 1 si hay que abortar el bloque (fija ABORT con el código).
run_part() {
  local f=$1 out=$2 rc n
  n_calls=$((n_calls + 1))
  if [ "$n_calls" -gt "$MAX_CALLS" ]; then
    ABORT=1; log "$qname: superado el tope de $MAX_CALLS llamadas a blastn"; return 1
  fi
  "$REAL" "${args[@]}" -query "$f" -num_threads "$THREADS" > "$tmp/part" 2> "$tmp/err"
  rc=$?
  grep -v "Sequence contains no data" "$tmp/err" >&2
  if [ $rc -eq 0 ]; then
    cat "$tmp/part" >> "$out" || { ABORT=1; log "$qname: error al escribir la salida temporal"; return 1; }
    return 0
  fi
  if [ $rc -le 128 ]; then          # error normal de blastn: no se reintenta
    ABORT=$rc; log "$qname: blastn terminó con error $rc (no es una señal); no se reintenta"; return 1
  fi
  n=$(grep -c '^>' "$f")
  log "$qname: blastn rc=$rc (señal $((rc - 128))) en un trozo de $n lecturas"
  if [ "$n" -le 1 ]; then
    n_omit=$((n_omit + 1))
    cat "$f" >> "$tmp/omitidas"
    log "$qname: lectura omitida ($n_omit/$MAX_OMIT): $(head -1 "$f")"
    if [ "$n_omit" -gt "$MAX_OMIT" ]; then
      ABORT=1; log "$qname: superado el tope de $MAX_OMIT lecturas omitidas"; return 1
    fi
    return 0
  fi
  split_and_run "$f" "$out" "$n"
}

# Parte un trozo en 4 (por registros) y lanza blastn sobre cada uno
split_and_run() {
  local f=$1 out=$2 n=$3 i
  awk -v pre="$f.p" -v per=$(( (n + 3) / 4 )) '/^>/{i++; k=int((i-1)/per)+1} {print > (pre k)}' "$f" \
    || { ABORT=1; log "$qname: error al partir el trozo"; return 1; }
  for i in 1 2 3 4; do
    [ -s "$f.p$i" ] || continue
    run_part "$f.p$i" "$out" || return 1
    rm -f "$f.p$i"
  done
  return 0
}

if [ -s "$tmp/q.fa" ]; then
  n_calls=1
  "$REAL" "${args[@]}" -query "$tmp/q.fa" -num_threads "$THREADS" > "$tmp/salida" 2> "$tmp/err0"
  rc=$?
  grep -v "Sequence contains no data" "$tmp/err0" >&2
  if [ $rc -ne 0 ]; then
    dest="$FALLOS/$(basename "$(dirname "$(readlink -f "$query")")")_$qname"
    cp "$query" "$dest" && log "$qname: copia del bloque guardada en $dest"
    [ $rc -le 128 ] && fail "blastn terminó con error $rc (no es una señal); no se reintenta" "$rc"
    log "$qname: blastn rc=$rc (señal $((rc - 128))) en el bloque completo; se reintenta por trozos"
    : > "$tmp/salida" || fail "no se puede escribir en $tmp"
    split_and_run "$tmp/q.fa" "$tmp/salida" "$(grep -c '^>' "$tmp/q.fa")" \
      || fail "el bloque no se pudo completar por trozos ($n_calls llamadas, $n_omit omitidas)" "$ABORT"
  fi
fi
if [ "$n_omit" -gt 0 ]; then
  cp "$tmp/omitidas" "$FALLOS/omitidas_${qname}_$$.fa"
  log "$qname: bloque completado con $n_omit lecturas omitidas ($n_calls llamadas)"
fi
cat "$tmp/salida" || fail "error al escribir la salida final"
exit 0
