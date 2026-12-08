# Bitácora de Trabajo - TFM: Benchmarking de Herramientas de Fusión con RNA-Seq en LMA
**Estudiante:** Lucía García Ruiz  
**Fecha de última actualización:** 3 de diciembre de 2026  
**Proyecto:** Evaluación comparativa de Arriba, STAR-Fusion, Pizzly y JAFFA en Leucemia Mieloide Aguda.

---

## 1. Resumen Ejecutivo del Estado del Proyecto
* **Fase Actual:** Ejecución de benchmarking masivo en Clúster HPC y evaluación de métricas.
* **Entorno de Computación:** Migración de carga pesada al Clúster HPC UOC (`tfmbioinf@213.73.43.146`) manteniendo el entorno de RStudio y análisis final en local.
* **Hito Clave Reciente:** Procesamiento completo y validación exitosa de la muestra control **THP-1 (`SRR8616091`)** con STAR-Fusion tras resolver la incompatibilidad de CPU con binarios estáticos.

---

## 2. Registro de Hitos Técnicos e Infraestructura

### A. Curado del True Set Driver (R)
* Estandarización de las 11 fusiones oncogénicas *driver* y controles negativos procedentes de Tamura et al. (2026).
* Mapeo estricto a la nomenclatura HGNC oficial (`org.Hs.eg.db`) para evitar discrepancias por sinónimos obsoletos (ej. `KMT2A` vs `MLL`).
* Archivo generado: `data/true_set_LMA_hgnc.tsv`.

### B. Resolución de Incidencias en Clúster HPC
* **Incidencia 1 (Memoria RAM Local / Galaxy):** Desbordamiento de memoria (OOM) en local (16 GB RAM) e interrupción por HTCondor en UseGalaxy.eu al cargar la librería CTAT.
* **Incidencia 2 (`Illegal instruction` en Clúster):** Fallo de compilación AVX2 del ejecutable dinámico de STAR en el entorno Conda `starfusion`.
* **Solución:** Descarga e integración del ejecutable estático oficial de STAR v2.7.11b (`~/fix_star/STAR`), sustituyendo el ejecutable en `/home/tfmbioinf/miniforge3/envs/starfusion/bin/STAR`.

### C. Persistencia y Automatización (`tmux`)
* Implementación de sesiones persistentes en segundo plano mediante `tmux` (`tmux new -s batch_starfusion`).
* Creación del script máster en Bash (`run_starfusion_all.sh`) para el lanzamiento en lote desatendido de las 10 muestras del panel.

---

## 3. Matriz de Muestras del Panel de LMA

| Muestra SRA | Línea Celular | Fusión Driver Esperada (HGNC) | Estado de Procesamiento |
| :--- | :--- | :--- | :--- |
| `SRR8616091` | THP-1 | *KMT2A::MLLT3* | **Completado (Validado)** |
| `SRR8615687` | MV4-11 | *KMT2A::AFF1* | En lote / Pendiente |
| `SRR8615695` | MONOMAC-1 | *KMT2A::MLLT3* | En lote / Pendiente |
| `SRR8616218` | EOL-1 | *FIP1L1::PDGFRA* | En lote / Pendiente |
| `SRR8615343` | NB4 | *PML::RARA* | En lote / Pendiente |
| `SRR8615361` | Kasumi-1 | *RUNX1::RUNX1T1* | En lote / Pendiente |
| `SRR8615585` | ME-1 | *CBFB::MYH11* | En lote / Pendiente |
| `SRR8615512` | OCI-AML2 | *KMT2A::AFDN* | En lote / Pendiente |
| `SRR8615754` | U-937 | *PICALM::MLLT10* | En lote / Pendiente |
| `SRR8616133` | HL-60 | Control Negativo | En lote / Pendiente |

---

## 4. Estructura de Directorios Validada

/home/shedonttcare/TFM/       (Local - Análisis R, Docs y Presentación) ├── data/                    (true_set_LMA_hgnc.tsv) ├── docs/                    (notes.md, Memoria .docx) └── tests/                   (verify_true_set.R)
/home/tfmbioinf/             (Clúster HPC - Cómputo Pesado) ├── TFM_scripts/             (fastq_data/, referencias CTAT, scripts .sh) ├── fix_star/                (Ejecutable estático STAR v2.7.11b) └── results/                 (starfusion/, arriba/, pizzly/)

---

## 5. Próximos Pasos Prioritarios
1. Finalizar la ejecución en lote de STAR-Fusion, Arriba y Pizzly en el clúster.
2. Transferir únicamente los archivos reducidos `.tsv` / `.abridged.tsv` desde el clúster a local.
3. Ejecutar el script `evaluate_global_benchmark.R` en RStudio para generar las curvas de Sensibilidad (TPR), Precisión (PPV) y F1-Score.
4. Redactar el capítulo de Resultados y Discusión en la memoria oficial de la UOC.

## Actualización del panel definitivo a 9 muestras (08-dic-2026)
- **Decisión metodológica**: Debido a las limitaciones de tiempo y recursos computacionales, el panel final se redujo de 13 a **9 líneas celulares de LMA** (8 con fusión *driver* + 1 control negativo).
- **Justificación**: Se eliminaron `MONOMAC1` (`SRR8615695`) y `MOLM13` (`SRR8616069`) porque su fusión (`KMT2A::MLLT3`) ya estaba representada por `THP1`, que es la línea de referencia del panel. Esta decisión mantiene la diversidad de fusiones definitorias (`PML::RARA`, `RUNX1::RUNX1T1`, `CBFB::MYH11`) y de reordenamientos `KMT2A` (`MLLT3`, `AFF1`, `AFDN`), optimizando los recursos sin comprometer la validez del benchmark (también quedan fuera `HNT34` y `HEL9217`).
- **Panel definitivo (`mis_muestras_LMA.txt`)**:
  - `SRR8616091` (THP1 — `KMT2A::MLLT3`)
  - `SRR8615687` (MV411 — `KMT2A::AFF1`)
  - `SRR8616218` (EOL1 — `FIP1L1::PDGFRA`)
  - `SRR8615343` (NB4 — `PML::RARA`)
  - `SRR8615361` (KASUMI1 — `RUNX1::RUNX1T1`)
  - `SRR8615585` (ME1 — `CBFB::MYH11`)
  - `SRR8615512` (OCIAML2 — `KMT2A::AFDN`)
  - `SRR8615754` (U937 — `PICALM::MLLT10`)
  - `SRR8616133` (HL60 — Control negativo)
## Estado actual del TFM (08-dic-2026)

### 1. Alcance y Panel Definitivo
- **Herramientas evaluadas (4):** `STAR-Fusion`, `Arriba`, `Pizzly` y `JAFFA` (descartado `Genomon` por falta de contenedor oficial estable y limitaciones de mantenimiento).
- **Panel actualizado (9 muestras LMA):** Reducido de 13 a 9 líneas celulares para optimizar tiempo y recursos de cómputo sin perder diversidad biológica:
  - **8 verdaderos positivos:** `THP1` (`SRR8616091`, *KMT2A::MLLT3*), `MV411` (`SRR8615687`, *KMT2A::AFF1*), `EOL1` (`SRR8616218`, *FIP1L1::PDGFRA*), `NB4` (`SRR8615343`, *PML::RARA*), `KASUMI1` (`SRR8615361`, *RUNX1::RUNX1T1*), `ME1` (`SRR8615585`, *CBFB::MYH11*), `OCIAML2` (`SRR8615512`, *KMT2A::AFDN*) y `U937` (`SRR8615754`, *PICALM::MLLT10*).
  - **1 control negativo:** `HL60` (`SRR8616133`, sin fusión *driver*).
  - **Muestras excluidas:** `MONOMAC1` (`SRR8615695`) y `MOLM13` (`SRR8616069`) por redundancia de *KMT2A::MLLT3* con `THP1`, además de `HNT34` y `HEL9217`.

### 2. Infraestructura y Progreso por Herramienta
- **Validación en muestra control (`THP1` / `SRR8616091`):** Completada en Arriba (100% sensibilidad, 1.06% precisión), Pizzly (100% sensibilidad, 0.08% precisión) y JAFFA (0% sensibilidad en modo directo; 25 llamadas de baja confianza).
- **Clúster HPC UOC (credenciales recibidas el 01-dic-2026):**
  - **STAR-Fusion:** 6/9 muestras definitivas completadas (`THP1`, `MV411`, `EOL1`, `NB4`, `KASUMI1`, `ME1`). Pendientes: `OCIAML2`, `U937` y `HL60`.
  - **Arriba:** 1/9 completada (`THP1`). Las siguientes muestras crearon carpeta sin generar `fusions.tsv` (pendiente de revisar el log de `tmux` y relanzar sobre las 8 restantes).
- **Entorno Local (WSL2 / Ubuntu):**
  - **Pizzly:** Configurado en `tmux` con anotación Ensembl 87/94.
  - **JAFFA:** La instalación vía Conda falló por bloqueo de Figshare al descargar referencias (`hg38`). Se retoma la ejecución mediante el contenedor oficial Docker (`davidsongroup/jaffa:latest`), ya validado en `THP1`.

### 3. Próximos Hitos (Hacia PEC 4 y PEC 5)
1. **Completar ejecuciones pendientes:** Desbloquear `Arriba` y finalizar las 3 muestras restantes de `STAR-Fusion` en el clúster; ejecutar `Pizzly` y `JAFFA` (Docker) sobre las 9 muestras definitivas en local.
2. **Consolidación y análisis en R:** Unificar las salidas en una matriz global (`global_benchmark_summary.tsv`), calcular Sensibilidad, Precisión y F1-Score frente al *True Set* y generar figuras (`UpSet` plots, matrices de confusión y curvas ROC/PR).
3. **Cierre y entregas:** Redacción final de Resultados, Discusión y Conclusiones en la Memoria (**entrega PEC 4: 07-ene-2027**) y preparación de la presentación (**entrega PEC 5: 13-ene-2027**).
