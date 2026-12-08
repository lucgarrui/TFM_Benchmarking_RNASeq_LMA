# Estado del proyecto — Pausa (19-oct-2026)

## Resumen
TFM pausado a la espera de decisión del tutor sobre el alcance del panel de líneas celulares.
Toda la fase de descarga y QC (T1.1) está completada y verificada.

## Lo que está terminado
- **T1.1 (descarga + QC)**: 7 muestras descargadas, comprimidas y con FastQC.
  - Panel principal (Fusions4U, WGS): THP1, MV411, MONOMAC1, EOL1, HEL9217.
  - Panel exploratorio: NB-4, Kasumi-1.
  - Informe consolidado: `multiqc_report.html` (14 informes FastQC).
- **T1.2 (parcial)**: `data/fusions4u_complete.tsv` descargado y verificado.
  - Confirmado: Fusions4U solo contiene 5 líneas de LMA con WGS validado.
  - Pendiente: ejecutar `run_true_set.R` (bloqueado por instalación de org.Hs.eg.db).
- **Entornos reproducibles**: `environment.yml` (QC), `environment_R.yml` (R).

## Lo que está pendiente
1. **Decisión del tutor** sobre el alcance del panel:
   - Opción A: mantener LMA con 5 líneas WGS + 2 exploratorias (recomendada).
   - Opción B: reenfocar a "reordenamientos de KMT2A en LMA".
   - Opción C: ampliar a "neoplasias hematológicas".
   - Opción D: true set híbrido (WGS + literatura).
2. **Resolver instalación de org.Hs.eg.db** en el entorno `tarea_R`:
   - Error actual: `there is no package called 'org.Hs.eg.db'` pese a que conda list lo muestra.
   - Plan: `sudo apt-get install -y libcurl4-openssl-dev libssl-dev libxml2-dev libpng-dev` y reinstalar con `BiocManager`.
3. **Ejecutar `run_true_set.R`** una vez resuelto el punto 2.
4. **Rellenar la tabla de FastQC** (`docs/qc_resumen.md`) con las observaciones por muestra.
5. **Fase 2**: instalación de herramientas de fusión (Arriba, STAR-Fusion, JAFFA, Pizzly, Genomon) y descarga de índices (GRCh38, GENCODE v44, CTAT).

## Ficheros clave del proyecto
- Scripts: `run_downloads.sh`, `run_QC.sh`, `script_download_one.sh`, `run_true_set.R`
- Datos: `data/fusions4u_complete.tsv`, `fastq_data/*.fastq.gz` (7 muestras × 2 archivos)
- Informes: `multiqc_report.html`, `qc_reports/`
- Configuración: `environment.yml`, `environment_R.yml`, `mis_muestras_LMA.txt`, `.gitignore`
- Documentación: `README.md`, `docs/notes.md`, `docs/ESTADO_PROYECTO.md`

## Cómo reanudar
1. Abrir Ubuntu y `conda activate tarea_QC`.
2. Leer este archivo y `docs/notes.md`.
3. Revisar las preguntas al tutor (sección siguiente).
4. Continuar según la decisión tomada.

## Preguntas para el tutor
1. ¿Acepta mantener el alcance en LMA con solo 5 líneas WGS, documentando la limitación?
2. ¿Prefiere reenfocar el título a "reordenamientos de KMT2A en LMA"?
3. ¿Autoriza ampliar el alcance a "neoplasias hematológicas" (implica reescribir PEC 1)?
4. ¿Considera aceptable un true set híbrido (WGS + literatura)?
