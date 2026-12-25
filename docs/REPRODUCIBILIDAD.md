# Guía de reproducibilidad

Cómo repetir el benchmarking de herramientas de fusión génica en RNA-Seq de LMA (9 líneas celulares) a partir de este repositorio.

## 0. Dos niveles de reproducción

| Nivel | Qué necesitas | Qué obtienes | Tiempo |
| :--- | :--- | :--- | :--- |
| **Rápido** | Solo este repositorio + R | Parseo, consolidado y métricas (sensibilidad, precisión, F1) desde las tablas de fusiones guardadas en `results/` | minutos |
| **Completo** | Repositorio + acceso a SRA + clúster de 4 CPU / ~61 GB RAM (+ equipo local para Pizzly) | Todo desde los FASTQ, incluidas las mediciones de CPU/RAM/disco | días (JAFFA ≈ 12 h por muestra) |

## 1. Entornos

Versiones exactas en `environment_tools.yml` (resumen) y `environments/{cluster,local}/*.yml` (exportaciones completas). Se generan con `bash scripts/exportar_entornos.sh <cluster|local> <entornos...>`.

| Herramienta | Dónde | Versión | Entorno conda |
| :--- | :--- | :--- | :--- |
| STAR-Fusion | clúster | 1.7.0 + STAR 2.7.11b, CTAT `GRCh38_gencode_v44_CTAT_lib_Oct292023` | `starfusion` |
| Arriba | clúster | 2.5.1 + STAR 2.7.11b | `env_arriba` |
| JAFFA (modo *direct*) | clúster | 2.5, referencia hg38 + GENCODE 49, BLAST+ 2.17.0 | `env_jaffa` (+ `blastn` de `starfusion`) |
| Pizzly | local (WSL2) | 0.37.3 + kallisto 0.46.1, índice Ensembl 87 | `pizzly_env` |
| Análisis en R | local | R 4.3.3, dplyr 1.1.4, readr 2.1.5, jsonlite 2.0.0 | `tarea_R` |

Particularidades que hay que replicar:
- **STAR en el clúster**: binario estático oficial v2.7.11b (el dinámico falla con `Illegal instruction`).
- **JAFFA**: `blast_batch_size=100000`, *wrapper* de `blastn` y parche de E/S (`parche_jaffa_disco.sh`). Todo en `scripts/cluster_as_run/`. El *wrapper* tiene dos versiones: v1 (4 hilos, `ulimit -v 20 GB`) y v2.1 (24-dic-2026: sin `ulimit`, limpia la consulta y reintenta por trozos si blastn muere por una señal, con topes que paran JAFFA en lugar de perder lecturas en silencio). Qué muestras se procesaron con cada versión se registra en `docs/log_jaffa.md`.

## 2. Datos

1. Muestras: `mis_muestras_LMA.txt` (SRR y nombre; 9 líneas del panel).
2. Descarga y QC: `scripts/run_downloads.sh mis_muestras_LMA.txt` (usa `script_download_one.sh`, SRA Toolkit) y `scripts/run_QC.sh`.
3. *True set* (Tamura et al., 2026): `data/tamura_LMA.tsv` → `data/true_set_LMA_hgnc.tsv` (`scripts/run_true_set.R`; comprobación: `Rscript tests/verify_true_set.R`).
4. Referencias (no se versionan por tamaño): CTAT lib v44 (STAR-Fusion y Arriba), referencia oficial de JAFFA (`prep_jaffa_ref.sh`, figshare 31247149), Ensembl 87 (Pizzly).

## 3. Ejecución (completo)

| Herramienta | Script | Salida |
| :--- | :--- | :--- |
| Arriba (STAR → Arriba) | `scripts/cluster_as_run/run_todas.sh` → `run_flujo_completo.sh` | `fusions.tsv`, `star.time.txt`, `arriba.time.txt` |
| JAFFA | `scripts/cluster_as_run/run_todas_jaffa.sh` → `run_jaffa.sh` | `jaffa_results.csv`, `jaffa.time.txt`, `disco_pico_kb.txt` |
| STAR-Fusion (con medición) | `scripts/medicion/lote_panel.sh run_starfusion_medido.sh` | `star-fusion.fusion_predictions.tsv`, `starfusion.time.txt` |
| Pizzly (con medición) | `ESPERAR_JAFFA=0 scripts/medicion/lote_panel.sh run_pizzly_medido.sh` | `pizzly_output.json`, `kallisto.time.txt`, `pizzly.time.txt` |

Los scripts de `cluster_as_run/` son copia literal de lo ejecutado (con sus rutas `~/TFM_scripts/...`). Los de `medicion/` son los usados para las repeticiones con medición; cada ejecución guarda `entorno_info.txt` (CPU, RAM, fecha) y `versiones.txt`.

Ejecuta las herramientas de una en una: ejecuciones simultáneas contaminan las medidas de CPU y tiempo.

## 4. Parseo, consolidado y métricas (reproducción rápida)

Desde la raíz del repositorio, con el entorno `tarea_R`:
```bash
bash parse_all_pizzly.sh        # JSON → results/pizzly_parsed/ + results/pizzly_global.tsv
bash parse_all_starfusion.sh    # → results/starfusion_parsed/ + results/starfusion_global.tsv
bash parse_all_jaffa.sh         # → results/jaffa_parsed/ + results/jaffa_global.tsv
# Arriba, evaluación global (9 muestras) y tabla de recursos: ver «Pendiente»
bash scripts/medicion/resumen_recursos.sh results/tablas_crudas > results/recursos/resumen_recursos.tsv
```
Las tablas crudas por herramienta se guardan con `scripts/recoger_tablas.sh` en `results/tablas_crudas/<herramienta>/<SRR>/`, para poder rehacer el parseo sin volver a ejecutar nada.

**Tablas y figuras de la memoria:** `Rscript scripts/memoria/01_tablas.R` y `Rscript scripts/memoria/02_figuras.R` (salidas en `results/memoria/`), una vez recogidas las tablas crudas.

**Pendiente (a cerrar cuando termine JAFFA):** `parse_arriba.R` sigue siendo de una sola muestra; unificar la definición de métricas (TP/FP/FN) en un único script para que las tablas de la memoria y `evaluate_global_benchmark.R` no den números distintos.

## 5. Qué NO está en el repositorio
FASTQ, BAM, referencias e índices (cientos de GB), JSON de Pizzly (grandes) y logs. Se regeneran con los pasos anteriores.
