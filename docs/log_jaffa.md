# Registro de la ejecución de JAFFA (clúster UOC)

JAFFA 2.5, modo *direct*, entorno `env_jaffa`, `blast_batch_size=100000`, BLAST+ 2.17.0 (entorno `starfusion`), parche de E/S `parche_jaffa_disco.sh`. 4 CPU, ≈ 61 GB de RAM. Scripts en `scripts/cluster_as_run/`.

## Versiones del *wrapper* de `blastn`
| Versión | Fichero | Instalada | Diferencias |
| :--- | :--- | :--- | :--- |
| v1 | `blastn_wrapper_v1.sh` | hasta 24-dic-2026 16:06 | 4 hilos y `ulimit -v 20 GB` |
| v2.1 | `blastn_wrapper_v2.1.sh` | 24-dic-2026 16:06 | Sin `ulimit`; limpia la consulta (registros vacíos o solo N); reintenta el bloque partido en 4 **solo** si blastn muere por una señal; topes de lecturas omitidas y de llamadas (si se superan, JAFFA falla en vez de perder lecturas). No cambia ningún criterio de alineamiento. |

## Cronología por muestra (hora del servidor, UTC)
| Muestra | SRR | Intento | Resultado | Wrapper en BLAST | Observaciones |
| :--- | :--- | :--- | :--- | :--- | :--- |
| THP1 | SRR8616091 | fin 21-dic 21:01 | OK, *KMT2A::MLLT3* alta confianza | v1 | 11 h 48 min 27 s; 269 % CPU; 17,7 GB RAM máx. (`jaffa.time.txt`) |
| MV4-11 | SRR8615687 | 22-dic 07:40 → 15:18 (lote v2) | FALLO | v1 | `blastn` Segmentation fault (exit 139) en `align_reads_to_annotation`, tras ≈ 7 h 38 min |
| EOL-1 | SRR8616218 | 22-dic 15:18 → (lote v2 interrumpido) | FALLO | — | OOM de `dedupe.sh` (Java `-Xmx8g`); se subió `_JAVA_OPTIONS` a `-Xms1g -Xmx20g` (`run_jaffa.sh` v3) y se relanzó el lote |
| MV4-11 | SRR8615687 | 23-dic 17:49 → 24-dic 01:21 (lote v3) | FALLO | v1 | Mismo segfault 139 de `blastn`, tras ≈ 7 h 32 min |
| EOL-1 | SRR8616218 | 24-dic 01:21 → 11:50 (lote v3) | FALLO | v1 | Segfault 139 de `blastn` tras ≈ 10 h 29 min |
| NB4 | SRR8615343 | 24-dic 11:50 → 25-dic 02:25 | OK | v2.1 (BLAST después de las 16:06) | ≈ 14 h 35 min según el log del lote |
| Kasumi-1 | SRR8615361 | 25-dic 02:25 → 15:34 (lote v3) | OK | v2.1 | 13 h 09 min |
| ME-1 | SRR8615585 | 25-dic 15:34 → 26-dic 00:09 (lote v3) | OK | v2.1 | 8 h 35 min |
| OCI-AML2 | SRR8615512 | 26-dic 00:09 → 13:11 (lote v3) | OK | v2.1 | 13 h 02 min |
| U-937 | SRR8615754 | 26-dic 13:11 → 27-dic 01:01 (lote v3) | OK | v2.1 | 11 h 50 min |
| HL-60 | SRR8616133 | 27-dic 01:01 → 10:54 (lote v3) | OK | v2.1 | 9 h 53 min |
| MV4-11 | SRR8615687 | 28-dic 07:32 → 20:48 (repetición) | OK | v2.1 | 13 h 16 min |
| EOL-1 | SRR8616218 | 28-dic 20:48 → 29-dic 21:20 (repetición) | OK | v2.1 | 24 h 32 min |

Lotes: `docs/logs_jaffa/lote_jaffa_v2.txt` (desde 22-dic 07:40) y `lote_jaffa_v3.txt` (relanzado el 23-dic 17:49 con `_JAVA_OPTIONS` de 20 GB).

Hipótesis sobre los segfaults de la v1 (sin confirmar): el límite de memoria virtual `ulimit -v 20 GB` del wrapper v1 impide a `blastn` reservar memoria (THP1 sí terminó con él; las muestras con FASTQ más grandes —MV4-11 11 GB, EOL-1 17 GB— fallaron). La v2.1 quita el límite y reintenta por trozos ante una señal. El `dmesg` no está accesible sin `sudo`.

Observación: al revisar el 24-dic había un proceso `dedupe.sh`/`jgi.Dedupe` huérfano de EOL-1 (PID 194725/194741, > 1 día) del lote v2 interrumpido; no consumía CPU pero retenía ≈ 9 GB de RAM.

## Registro del *wrapper* v2.1 (revisión del 25-dic)
`~/TFM_scripts/logs/blastn_wrapper.log`: 878 líneas; **0 lecturas omitidas, 0 reintentos por señal, 0 errores**, directorio `blast_fallos/` vacío. Es decir, en NB4 la v2.1 solo limpió registros vacíos de la consulta y no alteró los tiempos por reintentos.

## Resultado final (30-dic)
9/9 muestras completadas (`Exit status: 0`), 0 lecturas omitidas por el wrapper. Tabla de comprobación: `docs/logs_jaffa/jaffa_check_9de9.txt`.

Driver detectado en 7 de 8 muestras con fusión (comparando los genes sin orden). No se detecta *FIP1L1::PDGFRA* en EOL-1. HL-60 es el control sin fusión driver.

## Consecuencias para la comparación
- Los tiempos de THP1 (v1) y del resto (v2.1) no son estrictamente homogéneos; THP1 no se repitió con v2.1.
- Los intentos fallidos no entran en la tabla de recursos: solo cuentan las ejecuciones completas (`.done`).
- El mensaje "Sequence contains no data" aparece en los logs de THP1 (83) y EOL1 (8), no en el resto con v2.1 (la v2.1 limpia esos registros antes de llamar a blastn, que ya los ignoraba).
